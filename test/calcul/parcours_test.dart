// Tests du parcours « Premiers pas ».
// Repères d'index : f/4 = 9, f/8 = 15, f/11 = 18 ; 1/1000 = 6, 1/500 = 9,
// 1/125 = 15, 1/15 = 24, 8 s = 45 ; ISO 100 = 0.

import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/balance_blancs.dart' show ModeBalanceBlancs;
import 'package:phanelie/calcul/developpement.dart' show EtapeDeveloppement;
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/fiches.dart' show erreursPrereglage;
import 'package:phanelie/calcul/identifiants.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/calcul/parcours.dart';
import 'package:phanelie/calcul/prereglage.dart';

import '../commun/donnees_reelles.dart';

Exposition expo(int o, int v, int i, [int nd = 0]) => Exposition(o, v, i, nd);

/// Profondeur de champ totale en mètres (optique mince, plein format,
/// c = 0,030 mm, N exact = 2^((index + 3) / 6)). Recopie volontaire des
/// formules de l'outil 2, remplaçable par `zoneNettete` de `profondeur_champ.dart`.
double profondeurM(double focaleMm, int indexOuverture, double distanceM) {
  final n = pow(2, (indexOuverture + 3) / 6).toDouble();
  final h = focaleMm * focaleMm / (n * 0.030) + focaleMm;
  final s = distanceM * 1000;
  if (s >= h) return double.infinity;
  final proche = s * (h - focaleMm) / (h + s - 2 * focaleMm);
  final lointaine = s * (h - focaleMm) / (h - s);
  return (lointaine - proche) / 1000;
}

const reflex = ProfilAppareil.reflexOuHybride;
const telephone = ProfilAppareil.telephone;

/// Quiz de l'étape 1 (index dans l'ordre d'origine).
const quizEtape1 = [
  Question(
    enonce: 'Quel mode scène choisir pour photographier un coureur\u00A0?',
    choix: ['Portrait', 'Paysage', 'Sport', 'Gros-plan'],
    bonneReponse: 2,
    explication:
        'Le mode Sport privilégie une vitesse rapide, '
        "l'autofocus continu et la rafale.",
  ),
  Question(
    enonce: 'Que signifie le mode A (Av chez Canon)\u00A0?',
    choix: [
      'Tout automatique',
      'Priorité ouverture',
      'Priorité vitesse',
      'Manuel',
    ],
    bonneReponse: 1,
    explication: "Vous choisissez l'ouverture, l'appareil choisit la vitesse.",
    enonceTelephone:
        "Dans l'appli photo, quel mode permet de régler "
        "soi-même la vitesse et l'ISO\u00A0?",
    choixTelephone: ['Photo', 'Portrait', 'Pro / Manuel', 'Panorama'],
    bonneReponseTelephone: 2,
  ),
];

Map<String, dynamic> questionJson(Question q) => {
  'enonce': q.enonce,
  'choix': q.choix,
  'bonneReponse': q.bonneReponse,
  'explication': q.explication,
  if (q.enonceTelephone != null) 'enonceTelephone': q.enonceTelephone,
  if (q.choixTelephone != null) 'choixTelephone': q.choixTelephone,
  if (q.bonneReponseTelephone != null)
    'bonneReponseTelephone': q.bonneReponseTelephone,
};

/// Exemple minimal (2 étapes), sans préréglage pour ne pas dépendre du format
/// JSON de `Prereglage`. Donnée de test : la cible réelle de l'étape 1 est
/// dans `parcours.json`.
Map<String, dynamic> exemple() => {
  'version': 1,
  'etapes': [
    {
      'id': 'appareilEtModes',
      'niveau': 'comprendreLaLumiere',
      'titre': 'Mon appareil et ses modes',
      'decouvrir': [
        {'fiche': 'portrait', 'consigne': 'Associer icône et sujet'},
      ],
      'quiz': quizEtape1.map(questionJson).toList(),
      'mission': 'Repérer les modes Auto, scène, A/Av, S/Tv, M',
    },
    {
      'id': 'triangleExposition',
      'niveau': 1,
      'titre': "Le triangle de l'exposition",
      'dureeMinutes': 15,
      'decouvrir': [
        {
          'outil': 'exposition',
          'consigne': "Passer de f/8 à f/4 sans changer l'exposition",
          'conditionDeReussite': {'type': 'expositionEquivalente', 'seuil': 9},
        },
      ],
      'quiz': [questionJson(quizEtape1[0])],
      'mission': 'Deux couples ouverture/vitesse équivalents',
    },
  ],
};

/// 12 étapes de test ; l'étape 3 a deux découvertes (consigne en deux temps).
List<EtapeParcours> douzeEtapes() => [
  for (final id in EtapeParcoursId.values)
    EtapeParcours(
      id: id,
      niveau: niveauDe(id),
      titre: id.name,
      decouvrir: [
        const Decouverte(outil: OutilId.exposition, consigne: 'a'),
        if (id == EtapeParcoursId.ouvertureEtFlou)
          const Decouverte(outil: OutilId.profondeurChamp, consigne: 'b'),
      ],
      quiz: const [
        Question(
          enonce: 'q',
          choix: ['a', 'b', 'c'],
          bonneReponse: 0,
          explication: 'e',
        ),
      ],
      mission: 'm',
    ),
];

ProgressionParcours faire(ProgressionParcours p, EtapeParcours e) {
  for (var i = 0; i < e.decouvrir.length; i++) {
    p = p.avecDecouverte(e.id, i);
  }
  return p.avecQuiz(e.id);
}

void main() {
  group('Lecture JSON', () {
    test('exemple valide', () {
      final etapes = etapesDepuisJson(jsonEncode(exemple()), '{}');
      expect(etapes.map((e) => e.id), [
        EtapeParcoursId.appareilEtModes,
        EtapeParcoursId.triangleExposition,
      ]);
      expect(etapes[0].niveau, NiveauParcours.comprendreLaLumiere);
      expect(etapes[1].niveau, NiveauParcours.comprendreLaLumiere);
      expect(etapes[0].decouvrir.single.fiche, FicheSujetId.portrait);
      expect(etapes[0].decouvrir.single.outil, isNull);
      expect(etapes[0].decouvrir.single.conditionDeReussite, isNull);
      expect(etapes[0].dureeMinutes, isNull);
      expect(etapes[0].comprendre, isEmpty);
      expect(etapes[0].quiz, hasLength(2));
      final d = etapes[1].decouvrir.single;
      expect(d.outil, OutilId.exposition);
      expect(d.conditionDeReussite!.type, TypeCondition.expositionEquivalente);
      expect(d.conditionDeReussite!.seuil, 9);
      expect(etapes[1].dureeMinutes, 15);
    });

    test('JSON invalide → FormatException', () {
      Matcher erreur = throwsFormatException;
      String avec(void Function(Map<String, dynamic> etape1) modifier) {
        // Aller-retour JSON : toutes les tables deviennent des
        // Map<String, dynamic> (sinon TypeError en y écrivant une table).
        final j = jsonDecode(jsonEncode(exemple())) as Map<String, dynamic>;
        modifier((j['etapes'] as List)[0] as Map<String, dynamic>);
        return jsonEncode(j);
      }

      expect(() => etapesDepuisJson('{', '{}'), erreur);
      expect(() => etapesDepuisJson('[]', '{}'), erreur);
      expect(() => etapesDepuisJson('{"version":1}', '{}'), erreur);
      expect(
        () => etapesDepuisJson(avec((e) => e['id'] = 'inconnue'), '{}'),
        erreur,
      );
      expect(
        () => etapesDepuisJson(avec((e) => e.remove('titre')), '{}'),
        erreur,
      );
      // Outil et fiche à la fois, puis ni l'un ni l'autre.
      expect(
        () => etapesDepuisJson(
          avec((e) => (e['decouvrir'] as List)[0]['outil'] = 'exposition'),
          '{}',
        ),
        erreur,
      );
      expect(
        () => etapesDepuisJson(
          avec((e) => (e['decouvrir'] as List)[0].remove('fiche')),
          '{}',
        ),
        erreur,
      );
      expect(
        () => etapesDepuisJson(
          avec((e) => (e['quiz'] as List)[0]['bonneReponse'] = 4),
          '{}',
        ),
        erreur,
      );
      expect(
        () => etapesDepuisJson(
          avec((e) => (e['quiz'] as List)[1].remove('bonneReponseTelephone')),
          '{}',
        ),
        erreur,
      );
      expect(
        () => etapesDepuisJson(
          avec(
            (e) => (e['decouvrir'] as List)[0]['conditionDeReussite'] = {
              'type': 'profondeurInferieureA',
            },
          ),
          '{}',
        ),
        erreur,
      );
    });

    test('liens facultatifs', () {
      Map<String, dynamic> avecLiens(Object? liens) {
        final j = jsonDecode(jsonEncode(exemple())) as Map<String, dynamic>;
        ((j['etapes'] as List)[0] as Map<String, dynamic>)['liens'] = liens;
        return j;
      }

      final etapes = etapesDepuisJson(
        jsonEncode(
          avecLiens([
            {'outil': 'mesureLumiere', 'libelle': "D'où vient la mesure ?"},
            {
              'outil': 'collimateurs',
              'libelle': 'AF continu',
              'prereglage': {'modeCollimateurs': 'mouvement'},
            },
          ]),
        ),
        '{}',
      );
      final [mesure, collimateurs] = etapes[0].liens;
      expect(mesure.outil, OutilId.mesureLumiere);
      expect(mesure.libelle, "D'où vient la mesure ?");
      expect(mesure.prereglage, isNull);
      expect(collimateurs.outil, OutilId.collimateurs);
      expect(
        collimateurs.prereglage!.modeCollimateurs,
        ModeCollimateurs.mouvement,
      );
      // Sans `liens`, une étape se lit comme avant.
      expect(etapes[1].liens, isEmpty);

      for (final faux in [
        'collimateurs',
        ['collimateurs'],
        [
          {'outil': 'inconnu', 'libelle': 'a'},
        ],
        [
          {'outil': 'collimateurs'},
        ],
      ]) {
        expect(
          () => etapesDepuisJson(jsonEncode(avecLiens(faux)), '{}'),
          throwsFormatException,
          reason: '$faux',
        );
      }
    });

    test('conditions et niveau lus depuis le JSON', () {
      List<EtapeParcours> lire(
        void Function(Map<String, dynamic> etape2) modifier,
      ) {
        final j = jsonDecode(jsonEncode(exemple())) as Map<String, dynamic>;
        modifier((j['etapes'] as List)[1] as Map<String, dynamic>);
        return etapesDepuisJson(jsonEncode(j), '{}');
      }

      void condition(Map<String, dynamic> e, Map<String, dynamic> c) =>
          ((e['decouvrir'] as List)[0]
                  as Map<String, dynamic>)['conditionDeReussite'] =
              c;

      // Seuil facultatif pour jaugeAZero.
      expect(
        lire(
          (e) => condition(e, {'type': 'jaugeAZero'}),
        )[1].decouvrir.single.conditionDeReussite!.seuil,
        isNull,
      );
      // Seuil lu en double (9.0) : comparé à l'index 9 sans erreur.
      final c = lire(
        (e) => condition(e, {'type': 'expositionEquivalente', 'seuil': 9.0}),
      )[1].decouvrir.single.conditionDeReussite!;
      expect(
        conditionRemplie(
          c,
          EtatOutil(exposition: expo(9, 9, 0), reference: expo(15, 15, 0)),
        ),
        isTrue,
      );
      // Seuil non numérique, type inconnu, niveau hors de 1 à 3.
      expect(
        () => lire((e) => condition(e, {'type': 'jaugeAZero', 'seuil': '1'})),
        throwsFormatException,
      );
      expect(
        () => lire((e) => condition(e, {'type': 'inconnu', 'seuil': 1})),
        throwsFormatException,
      );
      expect(() => lire((e) => e['niveau'] = 4), throwsFormatException);
      expect(() => lire((e) => e['niveau'] = 0), throwsFormatException);
    });
  });

  group('Questions et quiz', () {
    test('cas 4 : variante téléphone (étape 1, question 2)', () {
      final q = quizEtape1[1];
      expect(q.bonneReponsePour(reflex), 1);
      expect(q.bonneReponsePour(telephone), 2);
      expect(q.choixPour(reflex), hasLength(4));
      expect(q.choixPour(telephone), hasLength(4));
      expect(q.choixPour(telephone)[2], 'Pro / Manuel');
      expect(q.enoncePour(telephone), q.enonceTelephone);
      expect(q.enoncePour(reflex), q.enonce);
      // Variante sans explication propre : rien à afficher.
      expect(q.explicationPour(telephone), '');
      expect(q.explicationPour(reflex), q.explication);
    });

    test('sans variante : valeurs communes pour les deux profils', () {
      final q = quizEtape1[0];
      expect(q.enoncePour(telephone), q.enonce);
      expect(q.choixPour(telephone), q.choix);
      expect(q.bonneReponsePour(telephone), 2);
      expect(q.explicationPour(telephone), q.explication);
    });

    test('cas 17 : quiz réussi', () {
      expect(quizReussi(quizEtape1, [2, 1], reflex), isTrue);
      expect(quizReussi(quizEtape1, [2, 2], telephone), isTrue);
      expect(quizReussi(quizEtape1, [2, 1], telephone), isFalse);
      expect(quizReussi(quizEtape1, [2, 2], reflex), isFalse);
      expect(() => quizReussi(quizEtape1, [2], reflex), throwsArgumentError);
    });

    test('cas 18 : mélange = permutation', () {
      final ordre = ordreMelange(4, Random(1));
      expect(ordre, hasLength(4));
      expect(ordre.toSet(), {0, 1, 2, 3});
      expect(ordreMelange(0, Random(1)), isEmpty);
    });
  });

  group('Conditions de réussite', () {
    final reference = expo(15, 15, 0); // f/8, 1/125, ISO 100
    bool remplie(ConditionReussite c, Exposition e, [Exposition? ref]) =>
        conditionRemplie(
          c,
          EtatOutil(exposition: e, reference: ref ?? reference),
        );

    test('cas 7 à 9 : étape 2, f/4 à exposition égale', () {
      const c = ConditionReussite(
        TypeCondition.expositionEquivalente,
        seuil: 9,
      );
      expect(remplie(c, expo(15, 15, 0)), isFalse); // départ : ouverture ≠ 9
      // (9, 9, 0) : −(9 − 15) + (9 − 15) = 0 → f/4, 1/500.
      expect(remplie(c, expo(9, 9, 0)), isTrue);
      expect(remplie(c, expo(9, 15, 0)), isFalse); // écart +6
      expect(remplie(c, expo(12, 12, 0)), isFalse); // écart 0 mais f/5.6
      // Compensation par l'ISO : −(−6) + 0 + (−6) impossible (ISO 100 = 0),
      // mais depuis ISO 800 (9) : (9, 15, 3) contre (15, 15, 9) → 6 − 6 = 0.
      expect(remplie(c, expo(9, 15, 3), expo(15, 15, 9)), isTrue);
    });

    test('cas 10 à 13 : étape 3, profondeur de champ', () {
      const moins = ConditionReussite(
        TypeCondition.profondeurInferieureA,
        seuil: 0.10,
      );
      const plus = ConditionReussite(
        TypeCondition.profondeurSuperieureA,
        seuil: 10,
      );
      bool pdc(ConditionReussite c, double m) =>
          conditionRemplie(c, EtatOutil(profondeurChampM: m));

      // Départ : 50 mm, f/8, 3 m. H = 2 500 / 0,24 + 50 = 10 466,7 mm ;
      // net de 2 337,9 à 4 185,3 mm → 1,847 m.
      final depart = profondeurM(50, 15, 3);
      expect(depart, closeTo(1.847, 0.005));
      expect(pdc(moins, depart), isFalse);
      expect(pdc(plus, depart), isFalse);

      // 85 mm, f/2.8 (N = 2,828), 2 m : H = 85 232,5 mm ;
      // 2 046,0 − 1 956,0 = 90,0 mm.
      final portrait = profondeurM(85, 6, 2);
      expect(portrait, closeTo(0.090, 0.001));
      expect(pdc(moins, portrait), isTrue);

      // 50 mm, f/22 (N = 22,63), 3 m : H = 3 732,9 mm ; 15 076 − 1 666.
      final ferme = profondeurM(50, 24, 3);
      expect(ferme, closeTo(13.4, 0.1));
      expect(pdc(plus, ferme), isTrue);
      expect(pdc(plus, double.infinity), isTrue);
      expect(pdc(moins, double.infinity), isFalse);
      // Mise au point au-delà de l'hyperfocale → infini.
      expect(profondeurM(50, 15, 10.5), double.infinity);

      // Bornes strictes.
      expect(pdc(moins, 0.10), isFalse);
      expect(pdc(plus, 10), isFalse);
      expect(pdc(plus, double.nan), isFalse);
    });

    test('cas 14 : étape 4, figer puis étirer', () {
      const fige = ConditionReussite(TypeCondition.vitesseAuPlus, seuil: 6);
      const etire = ConditionReussite(TypeCondition.vitesseAuMoins, seuil: 24);
      expect([15, 6, 7, 0].map((v) => remplie(fige, expo(15, v, 0))), [
        false,
        true,
        false,
        true,
      ]);
      expect([24, 23, 51].map((v) => remplie(etire, expo(15, v, 0))), [
        true,
        false,
        true,
      ]);
      // Départ (1/125) : aucun des deux sous-objectifs n'est déjà rempli.
      expect(remplie(etire, expo(15, 15, 0)), isFalse);
    });

    test('cas 15 : étape 10, jauge à 0 ± 1/3 IL', () {
      const c = ConditionReussite(TypeCondition.jaugeAZero, seuil: 1);
      // Vitesse 9, 14, 15, 16, 17 → écart −6, −1, 0, +1, +2.
      expect([9, 14, 15, 16, 17].map((v) => remplie(c, expo(15, v, 0))), [
        false,
        true,
        true,
        true,
        false,
      ]);
      // Sans seuil : tolérance de 1 tiers par défaut.
      const defaut = ConditionReussite(TypeCondition.jaugeAZero);
      expect(remplie(defaut, expo(15, 16, 0)), isTrue);
      expect(remplie(defaut, expo(15, 17, 0)), isFalse);
    });

    test('cas 15 bis : ND1000 compensé par la vitesse', () {
      // (18, 45, 0, ND 30) contre (18, 15, 0) : 0 + 30 + 0 − 30 = 0.
      final avecNd = expo(18, 45, 0, 30);
      final sansNd = expo(18, 15, 0);
      expect(avecNd.ecartEnTiers(sansNd), 0);
      const jauge = ConditionReussite(TypeCondition.jaugeAZero, seuil: 1);
      const equiv = ConditionReussite(
        TypeCondition.expositionEquivalente,
        seuil: 18,
      );
      expect(remplie(jauge, avecNd, sansNd), isTrue);
      expect(remplie(equiv, avecNd, sansNd), isTrue);
      // Filtre posé sans compenser : −30 tiers.
      expect(remplie(jauge, expo(18, 15, 0, 30), sansNd), isFalse);
    });

    test('cas 15 ter : état absent → false', () {
      const vide = EtatOutil();
      for (final type in TypeCondition.values) {
        expect(
          conditionRemplie(ConditionReussite(type, seuil: 1), vide),
          isFalse,
          reason: type.name,
        );
      }
      // Exposition sans référence.
      expect(
        conditionRemplie(
          const ConditionReussite(TypeCondition.jaugeAZero),
          EtatOutil(exposition: reference),
        ),
        isFalse,
      );
      // Seuil obligatoire absent.
      expect(
        conditionRemplie(
          const ConditionReussite(TypeCondition.profondeurInferieureA),
          const EtatOutil(profondeurChampM: 0.01),
        ),
        isFalse,
      );
    });
  });

  group('Progression', () {
    final etapes = douzeEtapes();
    const vide = ProgressionParcours();

    test('cas 19 : étape suivante conseillée', () {
      expect(vide.etapeSuivante(etapes), EtapeParcoursId.appareilEtModes);
      var p = faire(vide, etapes[2]);
      expect(p.estFaite(etapes[2]), isTrue);
      expect(p.etapeSuivante(etapes), EtapeParcoursId.appareilEtModes);
      p = faire(p, etapes[0]);
      expect(p.etapeSuivante(etapes), EtapeParcoursId.triangleExposition);
      expect(p.nombreFaites(etapes), 2);
    });

    test('cas 20 : étape faite', () {
      final e1 = etapes[0];
      final e3 = etapes[2]; // deux découvertes
      expect(vide.avecDecouverte(e1.id, 0).estFaite(e1), isFalse);
      expect(vide.avecQuiz(e1.id).estFaite(e1), isFalse);
      expect(
        vide.avecDecouverte(e3.id, 0).avecQuiz(e3.id).estFaite(e3),
        isFalse,
      );
      expect(vide.avecMission(e1.id).estFaite(e1), isFalse);
      final tout = etapes.fold(vide, faire);
      expect(tout.nombreFaites(etapes), 12);
      expect(tout.etapeSuivante(etapes), isNull);
    });

    test('immuabilité et acquis cumulés', () {
      final p = vide.avecDecouverte(EtapeParcoursId.ouvertureEtFlou, 1);
      final q = p.avecDecouverte(EtapeParcoursId.ouvertureEtFlou, 0);
      expect(vide.decouvertesReussies, isEmpty);
      expect(p.decouvertesReussies[EtapeParcoursId.ouvertureEtFlou], {1});
      expect(q.decouvertesReussies[EtapeParcoursId.ouvertureEtFlou], {0, 1});
      expect(q.avecDecouverte(EtapeParcoursId.ouvertureEtFlou, 0), q);
      expect(
        () => vide.avecDecouverte(EtapeParcoursId.ouvertureEtFlou, -1),
        throwsArgumentError,
      );
    });

    test('cas 21 : sérialisation aller-retour', () {
      final p = vide
          .avecProfil(telephone)
          .avecDecouverte(EtapeParcoursId.ouvertureEtFlou, 1)
          .avecDecouverte(EtapeParcoursId.ouvertureEtFlou, 0)
          .avecDecouverte(EtapeParcoursId.triangleExposition, 0)
          .avecQuiz(EtapeParcoursId.triangleExposition)
          .avecMission(EtapeParcoursId.modeManuel);
      final json = p.versJson();
      expect(json['version'], 1);
      expect(json['profil'], 'telephone');
      expect(json['decouvertesReussies']['ouvertureEtFlou'], [0, 1]);
      final relu = ProgressionParcours.depuisJson(
        jsonDecode(jsonEncode(json)) as Map<String, dynamic>,
      );
      expect(relu, p);
      expect(relu.hashCode, p.hashCode);
      expect(relu == vide, isFalse);
      // Progression vide : aller-retour aussi, sans clé « profil ».
      expect(vide.versJson().containsKey('profil'), isFalse);
      expect(
        ProgressionParcours.depuisJson(
          jsonDecode(jsonEncode(vide.versJson())) as Map<String, dynamic>,
        ),
        vide,
      );
    });

    test('cas 21 : identifiants inconnus ignorés', () {
      final p = ProgressionParcours.depuisJson({
        'version': 1,
        'profil': 'inconnu',
        'decouvertesReussies': {
          'inconnue': [0],
          'ouvertureEtFlou': [1, -2, 'x'],
          'isoEtBruit': 'pas une liste',
        },
        'quizReussis': ['inconnue', 'triangleExposition', 3],
        'missionsDeclarees': 'pas une liste',
      });
      expect(p.profil, isNull);
      expect(p.decouvertesReussies, {
        EtapeParcoursId.ouvertureEtFlou: {1},
      });
      expect(p.quizReussis, {EtapeParcoursId.triangleExposition});
      expect(p.missionsDeclarees, isEmpty);
      expect(ProgressionParcours.depuisJson(const {}), vide);
    });

    test('cas 21 : recommencer garde le profil', () {
      final p = faire(
        vide.avecProfil(reflex),
        etapes[0],
      ).avecMission(etapes[0].id).recommencer();
      expect(p.profil, reflex);
      expect(p.decouvertesReussies, isEmpty);
      expect(p.quizReussis, isEmpty);
      expect(p.missionsDeclarees, isEmpty);
      expect(p, vide.avecProfil(reflex));
    });
  });

  // Tests sur les données réelles.
  group('assets/donnees/parcours.json', () {
    late List<EtapeParcours> etapes;
    setUpAll(() {
      etapes = etapesReelles();
    });

    test('cas 1 : 12 étapes dans l\'ordre, 4 par niveau', () {
      expect(etapes.map((e) => e.id), EtapeParcoursId.values);
      for (final e in etapes) {
        expect(e.niveau, niveauDe(e.id), reason: e.id.name);
      }
    });

    test('textes typographiés : aucune apostrophe droite', () {
      for (final e in etapes) {
        final textes = [
          e.titre,
          e.objectif,
          ...e.comprendre,
          e.mission,
          ?e.missionTelephone,
          ?e.consigneTelephone,
          for (final d in e.decouvrir) d.consigne,
          for (final q in e.quiz) ...[
            q.enonce,
            ...q.choix,
            q.explication,
            ?q.enonceTelephone,
            ...?q.choixTelephone,
            ?q.explicationTelephone,
          ],
        ];
        for (final t in textes) {
          expect(t, isNot(contains("'")), reason: t);
          expect(t, isNot(contains('f/8 ')), reason: t);
          // Vitesses comme sur les boîtiers : « 1/1000 », pas « 1/1 000 ».
          expect(t, isNot(matches(RegExp(r'1/\d+\s\d{3}'))), reason: t);
        }
      }
    });

    test('étape 9 : Défi en 3 manches ; étape 12 : développement ouvert '
        'sur l’exposition', () {
      Prereglage? prereglage(EtapeParcoursId id, OutilId outil) => etapes
          .firstWhere((e) => e.id == id)
          .decouvrir
          .firstWhere((d) => d.outil == outil)
          .prereglage;
      final defi = prereglage(
        EtapeParcoursId.couleurLumiere,
        OutilId.balanceBlancs,
      );
      expect(defi?.modeBalanceBlancs, ModeBalanceBlancs.defi);
      expect(defi?.manches, 3);
      expect(
        prereglage(
          EtapeParcoursId.rawImageFinale,
          OutilId.developpement,
        )?.etapeDeveloppement,
        EtapeDeveloppement.exposition,
      );
    });

    test('consignes : aucun numéro d’outil, détection aux étapes 2, 3, 4, 5 '
        'et 10 seulement', () {
      final numero = RegExp(r'outil\s*\d', caseSensitive: false);
      var consignes = 0;
      for (final e in etapes) {
        for (final d in e.decouvrir) {
          consignes++;
          expect(d.consigne, isNot(matches(numero)), reason: d.consigne);
        }
      }
      expect(consignes, 18);
      final detectees = {
        for (final e in etapes)
          if (e.decouvrir.any((d) => d.conditionDeReussite != null)) e.id,
      };
      expect(detectees, {
        EtapeParcoursId.triangleExposition,
        EtapeParcoursId.ouvertureEtFlou,
        EtapeParcoursId.vitesseEtMouvement,
        EtapeParcoursId.isoEtBruit,
        EtapeParcoursId.modeManuel,
      });
    });

    test('phrases justes : filé, couple d’exposition, ISO, plein format, '
        'quiz précisé', () {
      EtapeParcours e(EtapeParcoursId id) =>
          etapes.firstWhere((x) => x.id == id);
      expect(
        e(EtapeParcoursId.vitesseEtMouvement).comprendre.join(' '),
        contains('on suit le sujet'),
      );
      expect(
        e(EtapeParcoursId.triangleExposition).comprendre.join(' '),
        contains('le fond est plus flou et le mouvement mieux figé'),
      );
      expect(
        e(EtapeParcoursId.ouvertureEtFlou).comprendre.join(' '),
        contains('En plein format'),
      );
      expect(
        e(EtapeParcoursId.isoEtBruit).quiz.first.explication,
        contains('amplifie le signal'),
      );
      expect(
        e(EtapeParcoursId.prioriteVitesse).consigneTelephone,
        contains('en rafale'),
      );
      expect(
        e(EtapeParcoursId.modeManuel).quiz[1].enonce,
        startsWith('L’indicateur affiche −1.'),
      );
      expect(
        e(EtapeParcoursId.capteursEtFocales).quiz[1].enonce,
        contains('À cadrage et ouverture égaux'),
      );
      expect(
        e(EtapeParcoursId.rawImageFinale).quiz[2].choix,
        isNot(contains('Assembler deux photos')),
      );
    });

    test('cas 2 : questions par étape (37)', () {
      final nombres = etapes.map((e) => e.quiz.length).toList();
      expect(nombres, [2, 4, 3, 3, 3, 3, 3, 3, 3, 4, 3, 3]);
      expect(nombres.reduce((a, b) => a + b), 37); // 12 + 12 + 13
    });

    test('cas 3 : chaque question est valide', () {
      for (final e in etapes) {
        for (final q in e.quiz) {
          for (final p in ProfilAppareil.values) {
            final choix = q.choixPour(p);
            expect(choix.length, inInclusiveRange(3, 4), reason: q.enonce);
            expect(choix.toSet(), hasLength(choix.length), reason: q.enonce);
            expect(
              q.bonneReponsePour(p),
              inInclusiveRange(0, choix.length - 1),
              reason: q.enonce,
            );
          }
          expect(q.explication, isNotEmpty, reason: q.enonce);
        }
      }
    });

    test('cas 4 : variante téléphone de l\'étape 1, question 2', () {
      final q = etapes[0].quiz[1];
      expect(q.bonneReponsePour(reflex), 1);
      expect(q.bonneReponsePour(telephone), 2);
      expect(q.choixPour(telephone), hasLength(4));
    });

    test('cas 5 : une découverte cible un outil ou une fiche', () {
      for (final e in etapes) {
        for (final d in e.decouvrir) {
          expect(
            (d.outil == null) != (d.fiche == null),
            isTrue,
            reason: e.id.name,
          );
        }
      }
    });

    test('cas 6 : préréglages dans les tables', () {
      bool dans(int? v, int borne) => v == null || (v >= 0 && v <= borne);
      for (final e in etapes) {
        for (final d in e.decouvrir) {
          final p = d.prereglage;
          if (p == null) continue;
          expect(dans(p.ouverture, 24), isTrue, reason: e.id.name);
          expect(dans(p.vitesse, 51), isTrue, reason: e.id.name);
          expect(dans(p.iso, 24), isTrue, reason: e.id.name);
          expect(dans(p.filtreNd, 45), isTrue, reason: e.id.name);
          // Distance ≥ max(8 × focale, 250 mm) : 400 mm pour un 50 mm.
          if (p.focaleEqMm != null && p.distanceM != null) {
            expect(
              p.distanceM! * 1000,
              greaterThanOrEqualTo(max(8 * p.focaleEqMm!, 250)),
              reason: e.id.name,
            );
          }
        }
      }
    });

    test('cas 16 : conditions atteignables et non déjà remplies', () {
      EtatOutil etatDeDepart(Prereglage p) {
        final e = p.ouverture != null && p.vitesse != null && p.iso != null
            ? expo(p.ouverture!, p.vitesse!, p.iso!, p.filtreNd ?? 0)
            : null;
        final pdc =
            p.focaleEqMm != null && p.ouverture != null && p.distanceM != null
            ? profondeurM(
                p.focaleEqMm!.toDouble(),
                p.ouverture!,
                p.distanceM!.toDouble(),
              )
            : null;
        return EtatOutil(
          exposition: e,
          reference: p.reference ?? e,
          profondeurChampM: pdc,
        );
      }

      EtatOutil etatReussi(ConditionReussite c, EtatOutil depart) {
        final ref = depart.reference;
        final seuil = c.seuil;
        switch (c.type) {
          case TypeCondition.expositionEquivalente:
            // Δvitesse = Δouverture garde l'écart nul.
            final o = (seuil ?? ref!.ouverture).toInt();
            return EtatOutil(
              exposition: expo(
                o,
                ref!.vitesse + o - ref.ouverture,
                ref.iso,
                ref.filtreNd,
              ),
              reference: ref,
            );
          case TypeCondition.vitesseAuPlus:
          case TypeCondition.vitesseAuMoins:
            return EtatOutil(
              exposition: expo(ref!.ouverture, seuil!.toInt(), ref.iso),
              reference: ref,
            );
          case TypeCondition.jaugeAZero:
            return EtatOutil(exposition: ref, reference: ref);
          case TypeCondition.profondeurInferieureA:
            return EtatOutil(
              profondeurChampM: profondeurM(85, 6, 2),
            ); // 0,090 m
          case TypeCondition.profondeurSuperieureA:
            return EtatOutil(
              profondeurChampM: profondeurM(50, 24, 3),
            ); // 13,4 m
        }
      }

      for (final e in etapes) {
        var depart = const EtatOutil();
        for (final d in e.decouvrir) {
          if (d.prereglage != null) depart = etatDeDepart(d.prereglage!);
          final c = d.conditionDeReussite;
          if (c == null) continue;
          expect(
            conditionRemplie(c, depart),
            isFalse,
            reason: '${e.id.name} : déjà remplie au départ',
          );
          expect(
            conditionRemplie(c, etatReussi(c, depart)),
            isTrue,
            reason: '${e.id.name} : inatteignable',
          );
        }
      }
    });

    test('cas 22 : aucun texte « À DÉCIDER »', () {
      for (final e in etapes) {
        final textes = [
          e.titre,
          e.objectif,
          ...e.comprendre,
          e.mission,
          e.missionTelephone ?? '',
          e.consigneTelephone ?? '',
          for (final d in e.decouvrir) d.consigne,
          for (final q in e.quiz) ...[
            q.enonce,
            ...q.choix,
            q.explication,
            q.enonceTelephone ?? '',
            ...?q.choixTelephone,
            q.explicationTelephone ?? '',
          ],
        ];
        for (final t in textes) {
          expect(t.contains('À DÉCIDER'), isFalse, reason: '${e.id.name} : $t');
        }
      }
    });

    test('découvertes des étapes à plusieurs cibles', () {
      List<Object?> cibles(EtapeParcoursId id) => [
        for (final d in etapes[id.index].decouvrir) d.outil ?? d.fiche,
      ];
      expect(cibles(EtapeParcoursId.couleurLumiere), [
        OutilId.balanceBlancs,
        OutilId.heureDoree,
      ]);
      expect(cibles(EtapeParcoursId.modeManuel), [
        OutilId.exposition,
        FicheSujetId.filePoseLongue,
      ]);
      expect(cibles(EtapeParcoursId.rawImageFinale), [
        OutilId.raw,
        OutilId.developpement,
        OutilId.retouche,
      ]);
    });

    test('préréglages des découvertes valides pour leur outil', () {
      for (final e in etapes) {
        for (final d in e.decouvrir) {
          final p = d.prereglage;
          if (p == null) continue;
          expect(erreursPrereglage(d.outil!, p), isEmpty, reason: e.id.name);
        }
      }
    });

    test('liens des étapes 6, 7 et 10', () {
      expect(
        {
          for (final e in etapes)
            if (e.liens.isNotEmpty) e.id: [for (final l in e.liens) l.outil],
        },
        {
          EtapeParcoursId.prioriteOuverture: [
            OutilId.collimateurs,
            OutilId.mesureLumiere,
          ],
          EtapeParcoursId.prioriteVitesse: [OutilId.collimateurs],
          EtapeParcoursId.modeManuel: [OutilId.mesureLumiere],
        },
      );
      final vitesse = etapes[EtapeParcoursId.prioriteVitesse.index];
      expect(
        vitesse.liens.single.prereglage!.modeCollimateurs,
        ModeCollimateurs.mouvement,
      );
    });

    test('parcours terminé avec la version 1.0.1 : tout reste fait', () {
      // Ce que cette version enregistrait sur le téléphone.
      final p = ProgressionParcours.depuisJson(
        jsonDecode('''
{"version": 1, "profil": "reflexOuHybride",
 "decouvertesReussies": {
   "appareilEtModes": [0], "triangleExposition": [0],
   "ouvertureEtFlou": [0, 1], "vitesseEtMouvement": [0, 1],
   "isoEtBruit": [0], "prioriteOuverture": [0], "prioriteVitesse": [0],
   "composerImage": [0], "couleurLumiere": [0, 1], "modeManuel": [0, 1],
   "capteursEtFocales": [0], "rawImageFinale": [0, 1, 2]},
 "quizReussis": [
   "appareilEtModes", "triangleExposition", "ouvertureEtFlou",
   "vitesseEtMouvement", "isoEtBruit", "prioriteOuverture",
   "prioriteVitesse", "composerImage", "couleurLumiere", "modeManuel",
   "capteursEtFocales", "rawImageFinale"],
 "missionsDeclarees": []}
''') as Map<String, dynamic>,
      );
      expect(p.nombreFaites(etapes), 12);
      expect(p.etapeSuivante(etapes), isNull);
    });
  });
}
