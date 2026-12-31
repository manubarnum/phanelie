// Tests de la rubrique « Par sujet » : lecture, validation, scénarios des
// essais, et données réelles de assets/donnees/fiches_sujets.json.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/fiches.dart';
import 'package:phanelie/calcul/identifiants.dart';
import 'package:phanelie/calcul/mesure_lumiere.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/calcul/prereglage.dart';
import 'package:phanelie/calcul/profondeur_champ.dart';
import 'package:phanelie/calcul/scenes_3d.dart';

import '../commun/donnees_reelles.dart';

/// Cercle de confusion du plein format, en mm.
const double _cercle = 0.030;

/// Exposition par index de tiers d'IL (ouverture, vitesse, ISO).
Exposition _expo(int o, int v, int i) => Exposition(o, v, i);

/// Zone de netteté en plein format ; N exact tiré de l'index d'ouverture.
ZoneNettete _zone(double focaleMm, int indexOuverture, double distanceMm) =>
    zoneNettete(
      focaleMm,
      nombreOuvertureExact(indexOuverture),
      _cercle,
      distanceMm,
    );

/// Hyperfocale en plein format, en mm.
double _h(double focaleMm, int indexOuverture) =>
    hyperfocaleMm(focaleMm, nombreOuvertureExact(indexOuverture), _cercle);

/// Fiche minimale valide, sous forme JSON.
Map<String, dynamic> _ficheMinimale() => {
  'id': 'portrait',
  'titre': 'Portrait',
  'objectif': 'Un visage net.',
  'modeScene': {
    'icone': 'tete',
    'nom': 'Portrait',
    'ceQuilFait': 'Il ouvre grand.',
    'prenezLaMain': 'Passez en A/Av.',
  },
  'reglages': [
    {
      'lignes': [
        {'type': 'mode', 'valeur': 'A / Av'},
        {'type': 'ouverture', 'valeur': 'f/2.8', 'ouverture': 6},
        {'type': 'focale', 'valeur': '85 mm éq.', 'focaleEqMm': 85},
        {'type': 'vitesse', 'valeur': '1/250', 'vitesse': 12},
        {'type': 'autre', 'libelle': 'Accessoires', 'valeur': 'trépied'},
      ],
    },
  ],
  'pourquoi': [
    {'titre': 'Grande ouverture', 'texte': 'Fond flou.', 'chiffre': '9 cm'},
  ],
  'pieges': [
    {'titre': 'Contre-jour'},
  ],
  'variantes': [
    {'titre': 'Extérieur', 'texte': 'Voir ailleurs.', 'ficheLiee': 'paysage'},
  ],
  'essais': [
    {
      'outil': 'exposition',
      'libelle': 'Fermer à f/5.6',
      'prereglage': {
        'ouverture': 6,
        'vitesse': 12,
        'iso': 0,
        'mode': 'equivalence',
        'verrouille': 'iso',
      },
    },
    {'outil': 'heureDoree', 'libelle': 'Préparer une séance'},
  ],
};

String _source(Map<String, dynamic> fiche) => jsonEncode({
  'version': 1,
  'fiches': [fiche],
});

FicheSujet _lire(Map<String, dynamic> fiche) =>
    fichesDepuisJson(_source(fiche), '{}').single;

void main() {
  group('fichesDepuisJson', () {
    test('lit une fiche minimale', () {
      final f = _lire(_ficheMinimale());
      expect(f.id, FicheSujetId.portrait);
      expect(f.titre, 'Portrait');
      expect(f.modeScene?.icone, IconeModeScene.tete);
      expect(f.reglages.single.titre, isNull);
      expect(f.reglages.single.lignes, hasLength(5));
      expect(f.reglages.single.lignes[1].ouverture, 6);
      expect(f.reglages.single.lignes[2].focaleEqMm, closeTo(85, 1e-9));
      expect(f.reglages.single.lignes[4].type, TypeReglage.autre);
      expect(f.reglages.single.lignes[4].libelle, 'Accessoires');
      expect(f.pourquoi.single.chiffre, '9 cm');
      expect(f.pieges.single.texte, isEmpty);
      expect(f.variantes.single.ficheLiee, FicheSujetId.paysage);
      expect(f.essais, hasLength(2));
      expect(f.essais[0].outil, OutilId.exposition);
      expect(f.essais[0].prereglage?.vitesse, 12);
      expect(f.essais[0].prereglage?.verrouille, Reglage.iso);
      expect(f.essais[1].prereglage, isNull);
      expect(erreursFiche(f), isEmpty);
    });

    test('modeScene absent → null', () {
      final f = _lire(_ficheMinimale()..remove('modeScene'));
      expect(f.modeScene, isNull);
    });

    test('défi photo : absent → null, scène inconnue → FormatException', () {
      expect(_lire(_ficheMinimale()).defi, isNull);
      expect(
        _lire(_ficheMinimale()..['defi'] = 'natureMorte').defi,
        SceneId.natureMorte,
      );
      final j = _ficheMinimale()..['defi'] = 'inconnu';
      expect(() => fichesDepuisJson(_source(j), '{}'), throwsFormatException);
    });

    test('identifiant de fiche inconnu → FormatException', () {
      final j = _ficheMinimale()..['id'] = 'inconnu';
      expect(() => fichesDepuisJson(_source(j), '{}'), throwsFormatException);
    });

    test('outil ou type inconnu → FormatException', () {
      final j = _ficheMinimale();
      ((j['essais'] as List)[0] as Map)['outil'] = 'inconnu';
      expect(() => fichesDepuisJson(_source(j), '{}'), throwsFormatException);
      final k = _ficheMinimale();
      ((((k['reglages'] as List)[0] as Map)['lignes'] as List)[0]
              as Map)['type'] =
          'inconnu';
      expect(() => fichesDepuisJson(_source(k), '{}'), throwsFormatException);
    });

    test('champ requis absent → FormatException', () {
      for (final cle in ['titre', 'objectif', 'reglages', 'essais']) {
        final j = _ficheMinimale()..remove(cle);
        expect(
          () => fichesDepuisJson(_source(j), '{}'),
          throwsFormatException,
          reason: cle,
        );
      }
    });

    test('point sans titre ni texte → FormatException', () {
      final j = _ficheMinimale()..['pieges'] = [<String, dynamic>{}];
      expect(() => fichesDepuisJson(_source(j), '{}'), throwsFormatException);
    });

    test('index non entier → FormatException', () {
      final j = _ficheMinimale();
      ((((j['reglages'] as List)[0] as Map)['lignes'] as List)[1]
              as Map)['ouverture'] =
          'f/2.8';
      expect(() => fichesDepuisJson(_source(j), '{}'), throwsFormatException);
    });

    test('racine sans « fiches » ou JSON mal formé → FormatException', () {
      expect(
        () => fichesDepuisJson('{"version": 1}', '{}'),
        throwsFormatException,
      );
      expect(() => fichesDepuisJson('[]', '{}'), throwsFormatException);
      expect(() => fichesDepuisJson('{', '{}'), throwsFormatException);
    });

    test('préréglage : enum inconnu → FormatException', () {
      final j = _ficheMinimale();
      (((j['essais'] as List)[0] as Map)['prereglage'] as Map)['verrouille'] =
          'inconnu';
      expect(() => fichesDepuisJson(_source(j), '{}'), throwsFormatException);
    });
  });

  group('erreursPrereglage', () {
    Prereglage p(Map<String, dynamic> j) => Prereglage.depuisJson(j);

    test('Défi : au moins une manche', () {
      expect(
        erreursPrereglage(OutilId.balanceBlancs, p({'manches': 3})),
        isEmpty,
      );
      expect(
        erreursPrereglage(OutilId.balanceBlancs, p({'manches': 0})),
        hasLength(1),
      );
    });

    test('bornes valides : aucune erreur', () {
      expect(
        erreursPrereglage(
          OutilId.exposition,
          p({'ouverture': 0, 'vitesse': 0, 'iso': 0, 'filtreNd': 0}),
        ),
        isEmpty,
      );
      expect(
        erreursPrereglage(
          OutilId.exposition,
          p({'ouverture': 24, 'vitesse': 51, 'iso': 24, 'filtreNd': 45}),
        ),
        isEmpty,
      );
    });

    test('index hors table : une erreur chacun', () {
      for (final j in <Map<String, dynamic>>[
        {'ouverture': 25},
        {'vitesse': 52},
        {'iso': -1},
        {'filtreNd': 46},
      ]) {
        expect(
          erreursPrereglage(OutilId.exposition, p(j)),
          hasLength(1),
          reason: '$j',
        );
      }
    });

    test('mode Équivalence sans verrou : une erreur', () {
      expect(
        erreursPrereglage(
          OutilId.exposition,
          p({'ouverture': 15, 'vitesse': 15, 'iso': 0, 'mode': 'equivalence'}),
        ),
        hasLength(1),
      );
    });

    test(
      'profondeur de champ : distance sous le minimum (8 × 85 = 680 mm)',
      () {
        expect(
          erreursPrereglage(
            OutilId.profondeurChamp,
            p({'ouverture': 6, 'focaleEqMm': 85, 'distanceM': 0.5}),
          ),
          hasLength(1),
        );
        expect(
          erreursPrereglage(
            OutilId.profondeurChamp,
            p({'ouverture': 6, 'focaleEqMm': 85, 'distanceM': 2}),
          ),
          isEmpty,
        );
      },
    );

    test('profondeur de champ : distance au-delà de 100 m', () {
      expect(
        erreursPrereglage(
          OutilId.profondeurChamp,
          p({'ouverture': 6, 'focaleEqMm': 85, 'distanceM': 150}),
        ),
        hasLength(1),
      );
    });

    test('profondeur de champ : exactement un réglage de mise au point', () {
      expect(
        erreursPrereglage(
          OutilId.profondeurChamp,
          p({'ouverture': 18, 'focaleEqMm': 24}),
        ),
        hasLength(1),
      );
      expect(
        erreursPrereglage(
          OutilId.profondeurChamp,
          p({
            'ouverture': 18,
            'focaleEqMm': 24,
            'distanceM': 3,
            'faireLePointHyperfocale': true,
          }),
        ),
        hasLength(1),
      );
      expect(
        erreursPrereglage(
          OutilId.profondeurChamp,
          p({
            'ouverture': 18,
            'focaleEqMm': 24,
            'faireLePointHyperfocale': true,
          }),
        ),
        isEmpty,
      );
    });

    test('profondeur de champ : ouverture exigée', () {
      // Sans ouverture, l'outil garderait la sienne : chiffres faux.
      expect(
        erreursPrereglage(
          OutilId.profondeurChamp,
          p({'focaleEqMm': 85, 'distanceM': 2}),
        ),
        ['ouverture absente'],
      );
      expect(
        erreursPrereglage(OutilId.profondeurChamp, p({'grossissement': 1})),
        ['ouverture absente'],
      );
    });

    test('profondeur de champ : focale absente ou hors liste', () {
      expect(
        erreursPrereglage(
          OutilId.profondeurChamp,
          p({'ouverture': 15, 'distanceM': 3}),
        ),
        hasLength(1),
      );
      expect(
        erreursPrereglage(
          OutilId.profondeurChamp,
          p({'ouverture': 15, 'focaleEqMm': 13.7, 'distanceM': 3}),
        ),
        hasLength(1),
      );
    });

    test('macro : grossissement de 0,1 à 1, focale facultative', () {
      expect(
        erreursPrereglage(
          OutilId.profondeurChamp,
          p({'ouverture': 15, 'grossissement': 1}),
        ),
        isEmpty,
      );
      expect(
        erreursPrereglage(
          OutilId.profondeurChamp,
          p({'ouverture': 15, 'grossissement': 0.1}),
        ),
        isEmpty,
      );
      expect(
        erreursPrereglage(
          OutilId.profondeurChamp,
          p({'ouverture': 15, 'grossissement': 2}),
        ),
        hasLength(1),
      );
    });

    test('balance des blancs : 1 900 à 10 000 K', () {
      expect(
        erreursPrereglage(OutilId.balanceBlancs, p({'reglageK': 4000})),
        isEmpty,
      );
      expect(
        erreursPrereglage(OutilId.balanceBlancs, p({'reglageK': 1000})),
        hasLength(1),
      );
    });
  });

  group('erreursFiche', () {
    test('index de ligne hors table', () {
      final j = _ficheMinimale();
      ((((j['reglages'] as List)[0] as Map)['lignes'] as List)[1]
              as Map)['ouverture'] =
          25;
      expect(erreursFiche(_lire(j)), hasLength(1));
    });

    test('ficheLiee égale à la fiche elle-même', () {
      final j = _ficheMinimale();
      ((j['variantes'] as List)[0] as Map)['ficheLiee'] = 'portrait';
      expect(erreursFiche(_lire(j)), hasLength(1));
    });

    test('préréglage d\'essai invalide', () {
      final j = _ficheMinimale();
      (((j['essais'] as List)[0] as Map)['prereglage'] as Map).remove(
        'verrouille',
      );
      expect(erreursFiche(_lire(j)), hasLength(1));
    });

    test('aucun jeu de réglages', () {
      final j = _ficheMinimale()..['reglages'] = <dynamic>[];
      expect(erreursFiche(_lire(j)), hasLength(1));
    });

    test('ligne « autre » sans libellé', () {
      final j = _ficheMinimale();
      ((((j['reglages'] as List)[0] as Map)['lignes'] as List)[4] as Map)
          .remove('libelle');
      expect(erreursFiche(_lire(j)), hasLength(1));
    });
  });

  group('reglagesCles', () {
    test('ouverture · focale · vitesse', () {
      expect(
        reglagesCles(_lire(_ficheMinimale())),
        'f/\u20602.8 · 85\u00A0mm · 1/250',
      );
    });

    test('valeurs sans index omises', () {
      final j = _ficheMinimale();
      (((j['reglages'] as List)[0] as Map)['lignes'] as List).removeAt(3);
      expect(reglagesCles(_lire(j)), 'f/\u20602.8 · 85\u00A0mm');
    });

    test('aucun jeu → chaîne vide', () {
      final j = _ficheMinimale()..['reglages'] = <dynamic>[];
      expect(reglagesCles(_lire(j)), '');
    });
  });

  group('données réelles (fiches_sujets.json)', () {
    late List<FicheSujet> fiches;
    FicheSujet fiche(FicheSujetId id) => fiches.firstWhere((f) => f.id == id);

    setUpAll(() {
      fiches = fichesReelles();
    });

    test('après le deux-points du titre, une minuscule, sauf un sigle '
        '(Macro : « minuscule : d’où f/8 »)', () {
      final premierMot = RegExp(r'^\s*:\s*(\S+)');
      final capitale = RegExp(r'^\p{Lu}', unicode: true);
      for (final f in fiches) {
        for (final p in [...f.pourquoi, ...f.pieges, ...f.variantes]) {
          final mot = premierMot.firstMatch(p.texte)?.group(1);
          if (mot == null || !capitale.hasMatch(mot)) continue;
          // « HDR automatique » : un sigle garde ses capitales.
          expect(mot, mot.toUpperCase(), reason: '${f.titre}, ${p.titre}');
        }
      }
      final macro = fiche(FicheSujetId.macro).pourquoi
          .firstWhere((p) => p.titre == 'Profondeur de champ minuscule');
      expect(macro.texte, startsWith(': d’où f/'));
    });

    test('textes typographiés : aucune apostrophe droite', () {
      for (final f in fiches) {
        final m = f.modeScene;
        final textes = [
          f.titre,
          f.objectif,
          if (m != null) ...[m.nom, m.ceQuilFait, m.prenezLaMain],
          for (final j in f.reglages) ...[
            ?j.titre,
            for (final l in j.lignes) ...[?l.libelle, l.valeur, ?l.plage],
          ],
          for (final p in [...f.pourquoi, ...f.pieges, ...f.variantes]) ...[
            p.titre,
            p.texte,
            ?p.chiffre,
          ],
          for (final e in f.essais) e.libelle,
        ];
        for (final t in textes) {
          expect(t, isNot(contains("'")), reason: t);
        }
      }
    });

    test('10 fiches dans l\'ordre de FicheSujetId', () {
      expect(fiches.map((f) => f.id).toList(), FicheSujetId.values);
      expect(fiches, hasLength(10));
    });

    test('« Sur votre boîtier » sur 5 fiches seulement', () {
      const avecMode = {
        FicheSujetId.portrait,
        FicheSujetId.paysage,
        FicheSujetId.sportAction,
        FicheSujetId.macro,
        FicheSujetId.nuitEtoiles,
      };
      for (final f in fiches) {
        expect(f.modeScene != null, avecMode.contains(f.id), reason: f.titre);
      }
    });

    test('défi photo : la nature morte seulement', () {
      expect(
        {for (final f in fiches) f.id: ?f.defi},
        {FicheSujetId.natureMorte: SceneId.natureMorte},
      );
    });

    test('2 jeux de réglages pour Filé et pose longue, 1 ailleurs', () {
      for (final f in fiches) {
        expect(
          f.reglages,
          hasLength(f.id == FicheSujetId.filePoseLongue ? 2 : 1),
          reason: f.titre,
        );
      }
    });

    test('49 essais (6 + 5 + 5 + 6 + 3 + 5 + 5 + 5 + 4 + 5)', () {
      expect(fiches.map((f) => f.essais.length).toList(), [
        6,
        5,
        5,
        6,
        3,
        5,
        5,
        5,
        4,
        5,
      ]);
      expect(fiches.fold<int>(0, (n, f) => n + f.essais.length), 49);
    });

    test('essais Collimateurs et Mesure de la lumière : mode et photo de la '
        'fiche', () {
      final attendus = {
        (FicheSujetId.portrait, OutilId.collimateurs): null,
        (FicheSujetId.portrait, OutilId.mesureLumiere): null,
        (FicheSujetId.paysage, OutilId.mesureLumiere): SceneMesureId.neige,
        (FicheSujetId.sportAction, OutilId.collimateurs):
            ModeCollimateurs.mouvement,
        (FicheSujetId.animaux, OutilId.collimateurs): null,
        (FicheSujetId.animaux, OutilId.mesureLumiere): SceneMesureId.animalNoir,
        (FicheSujetId.photoDeRue, OutilId.mesureLumiere): null,
        (FicheSujetId.natureMorte, OutilId.collimateurs): null,
      };
      final essais = {
        for (final f in fiches)
          for (final e in f.essais)
            if (e.outil == OutilId.collimateurs ||
                e.outil == OutilId.mesureLumiere)
              (f.id, e.outil): e.prereglage,
      };
      expect({
        for (final MapEntry(:key, value: p) in essais.entries)
          key: p?.modeCollimateurs ?? p?.sceneMesure,
      }, attendus);
      // Une photo du Défi n'a de sens que dans le mode Défi.
      for (final p in essais.values) {
        expect(
          p?.modeMesureLumiere,
          p?.sceneMesure == null ? isNull : ModeMesureLumiere.defi,
        );
      }
    });

    test('spot sur le visage, et zone de collimateurs', () {
      final contreJour = fiche(FicheSujetId.portrait).pieges
          .singleWhere((p) => p.titre == 'Contre-jour');
      expect(
        contreJour.texte,
        endsWith(
          'spot sur le visage, avec +2/3 à +1\u00A0IL pour une peau claire.',
        ),
      );
      final zone = fiche(FicheSujetId.photoDeRue).pourquoi
          .singleWhere((p) => p.titre == 'Mise au point de zone');
      expect(zone.texte, contains('zone de collimateurs'));
    });

    test('chaque fiche est valide', () {
      for (final f in fiches) {
        expect(erreursFiche(f), isEmpty, reason: f.titre);
      }
    });

    test('essais Exposition : index multiples de 3 (pas de 1 IL)', () {
      for (final f in fiches) {
        for (final e in f.essais.where((e) => e.outil == OutilId.exposition)) {
          final p = e.prereglage;
          expect(p, isNotNull, reason: f.titre);
          for (final index in [p!.ouverture, p.vitesse, p.iso, p.filtreNd]) {
            if (index != null) expect(index % 3, 0, reason: f.titre);
          }
        }
      }
    });

    test('essais Exposition : réglages de départ et verrou', () {
      // (ouverture, vitesse, ISO, réglage verrouillé), en index de tiers d'IL.
      const attendus = <FicheSujetId, (int, int, int, Reglage)>{
        FicheSujetId.portrait: (6, 12, 0, Reglage.iso),
        FicheSujetId.paysage: (18, 15, 0, Reglage.iso),
        FicheSujetId.sportAction: (15, 12, 0, Reglage.iso),
        FicheSujetId.animaux: (12, 9, 6, Reglage.ouverture),
        FicheSujetId.macro: (15, 12, 0, Reglage.iso),
        FicheSujetId.nuitEtoiles: (6, 51, 12, Reglage.ouverture),
        FicheSujetId.architecture: (15, 15, 15, Reglage.ouverture),
        FicheSujetId.photoDeRue: (15, 12, 6, Reglage.vitesse),
        FicheSujetId.filePoseLongue: (18, 15, 0, Reglage.iso),
        FicheSujetId.natureMorte: (6, 6, 0, Reglage.iso),
      };
      for (final f in fiches) {
        final p = f.essais
            .firstWhere((e) => e.outil == OutilId.exposition)
            .prereglage!;
        final (o, v, i, verrou) = attendus[f.id]!;
        expect([p.ouverture, p.vitesse, p.iso], [o, v, i], reason: f.titre);
        expect(p.verrouille, verrou, reason: f.titre);
      }
    });

    test('cartes : réglages clés', () {
      expect(
        reglagesCles(fiche(FicheSujetId.portrait)),
        'f/\u20602.8 · 85\u00A0mm · 1/250',
      );
      expect(
        reglagesCles(fiche(FicheSujetId.paysage)),
        'f/\u206011 · 24\u00A0mm',
      );
      // Fiche 9 : seul le jeu « Filé » compte, sans ouverture ni focale fixes.
      expect(reglagesCles(fiche(FicheSujetId.filePoseLongue)), '1/30');
    });

    test('essais Profondeur de champ : préréglages des fiches', () {
      // (focale mm, index d'ouverture, distance m). Paysage, Nuit et
      // Architecture s'ouvrent avec le point au loin : « Y faire le point »
      // reste à toucher.
      const attendus = <FicheSujetId, (double, int, double)>{
        FicheSujetId.portrait: (85, 6, 2),
        FicheSujetId.paysage: (24, 18, 100),
        FicheSujetId.sportAction: (200, 9, 20),
        FicheSujetId.animaux: (400, 12, 15),
        FicheSujetId.nuitEtoiles: (20, 6, 100),
        FicheSujetId.architecture: (24, 15, 100),
        FicheSujetId.photoDeRue: (35, 15, 3),
        FicheSujetId.natureMorte: (50, 6, 0.65),
      };
      for (final f in fiches) {
        final essais = f.essais
            .where((e) => e.outil == OutilId.profondeurChamp)
            .toList();
        if (f.id == FicheSujetId.filePoseLongue) {
          expect(essais, isEmpty, reason: f.titre);
          continue;
        }
        final p = essais.single.prereglage!;
        if (f.id == FicheSujetId.macro) {
          // Mode macro : f/8 (index 15), rapport 1:1.
          expect(p.ouverture, 15);
          expect(p.grossissement, closeTo(1, 1e-9));
          continue;
        }
        final (focale, ouverture, distance) = attendus[f.id]!;
        expect(p.focaleEqMm, closeTo(focale, 1e-9), reason: f.titre);
        expect(p.ouverture, ouverture, reason: f.titre);
        expect(p.distanceM, closeTo(distance, 1e-9), reason: f.titre);
        expect(p.faireLePointHyperfocale, isNull, reason: f.titre);
      }
    });

    test('Nuit : une seule mise au point conseillée, sur une étoile', () {
      final nuit = fiche(FicheSujetId.nuitEtoiles);
      final titres = nuit.pourquoi.map((p) => p.titre);
      expect(titres, isNot(contains('Hyperfocale pour le premier plan')));
      final premierPlan = nuit.pourquoi.singleWhere(
        (p) => p.titre == 'Premier plan net',
      );
      // Une étoile est à l'infini : net dès ≈ 4,7 m (hyperfocale moins la
      // focale), et non dès 4,5 m comme pour un point à 100 m.
      expect(_zone(20, 6, 1e12).procheMm, closeTo(4714, 1));
      expect(premierPlan.chiffre, contains('net dès ≈\u00A04,7\u00A0m'));
      expect(premierPlan.chiffre, contains('net dès ≈\u00A02,4\u00A0m'));
    });

    test('libellés d’essai : rien de promis pour une « version » à venir', () {
      for (final f in fiches) {
        for (final e in f.essais) {
          expect(e.libelle, isNot(contains('version')), reason: f.titre);
        }
      }
      // Filé : la rafale du viseur étire le mouvement dès 1/8 s.
      final file = fiche(FicheSujetId.filePoseLongue).essais
          .singleWhere((e) => e.outil == OutilId.priseDeVue);
      expect(file.prereglage!.vitesse, 27);
      expect(vitesses[27], '1/8');
    });

    test(
      'objectif du kit (18-55 mm) : Portrait et Nuit, en tête des variantes',
      () {
        const titre = 'Objectif du kit (18-55\u00A0mm)';
        for (final id in [FicheSujetId.portrait, FicheSujetId.nuitEtoiles]) {
          expect(fiche(id).variantes.first.titre, titre, reason: id.name);
        }
        // Portrait : à 55 mm, f/5.6 au mieux ; éloigner le modèle du fond.
        final portrait = fiche(FicheSujetId.portrait).variantes.first;
        expect(portrait.texte, contains('f/\u20605.6'));
        // Flou du fond ∝ (1/N)(1 − s/D) : modèle à 2 m, fond à 1 m puis à 4 m
        // derrière lui → deux fois plus flou, comme f/5.6 → f/2.8.
        double flou(double s, double d) => 1 - s / d;
        expect(flou(2, 6) / flou(2, 3), closeTo(2, 1e-9));
        expect(
          nombreOuvertureExact(12) / nombreOuvertureExact(6),
          closeTo(2, 1e-9),
        );
        // Nuit : 18 mm, f/3.5, 15 s, ISO 6 400 = f/2.8, 20 s, ISO 3 200.
        expect(
          const Exposition(8, 48, 18).ecartEnTiers(const Exposition(6, 49, 15)),
          0,
        );
        expect(
          fiche(FicheSujetId.nuitEtoiles).variantes.first.texte,
          contains('f/\u20603.5, 15\u00A0s, ISO\u00A06\u202F400'),
        );
      },
    );

    test('phrases corrigées par la revue finale (§ 3), droit compris', () {
      String tout(FicheSujetId id) {
        final f = fiche(id);
        return [
          f.objectif,
          for (final j in f.reglages)
            for (final l in j.lignes) ...[?l.libelle, l.valeur, ?l.plage],
          for (final p in [...f.pourquoi, ...f.pieges, ...f.variantes]) ...[
            p.titre,
            p.texte,
            ?p.chiffre,
          ],
        ].join('\n');
      }

      final textes = {for (final id in FicheSujetId.values) id: tout(id)};
      for (final t in textes.values) {
        expect(t, isNot(contains('au tiers')));
        expect(t, isNot(contains('celui du regard')));
      }
      expect(
        textes[FicheSujetId.paysage],
        contains('au double de la distance du premier plan'),
      );
      expect(
        textes[FicheSujetId.architecture],
        contains('au double de la distance du premier plan'),
      );
      expect(textes[FicheSujetId.portrait], contains('+2/3 à +2\u00A0IL'));
      expect(
        textes[FicheSujetId.nuitEtoiles],
        contains('«\u00A0fluorescent\u00A0»'),
      );
      expect(textes[FicheSujetId.nuitEtoiles], contains('Pleine lune'));
      expect(textes[FicheSujetId.macro], contains('f/\u20608 réglé'));
      expect(textes[FicheSujetId.macro], contains('avec un flash'));
      expect(
        textes[FicheSujetId.filePoseLongue],
        contains('souvent impossible'),
      );
      for (final id in [FicheSujetId.animaux, FicheSujetId.photoDeRue]) {
        expect(textes[id], contains('obturateur silencieux s’il existe'));
      }
      expect(textes[FicheSujetId.paysage], contains('boîtiers ou objectifs'));
      expect(
        textes[FicheSujetId.paysage],
        contains('Polarisant au grand-angle'),
      );
      expect(
        textes[FicheSujetId.photoDeRue],
        contains('dit «\u00A0normal\u00A0»'),
      );
      expect(
        textes[FicheSujetId.photoDeRue],
        contains('pour un mineur, il faut l’accord écrit des parents'),
      );
      expect(
        textes[FicheSujetId.architecture],
        contains('une association doit vérifier'),
      );
    });

    test('essais Capteurs : focales équivalentes plein format', () {
      double? focale(FicheSujetId id) =>
          fiche(id).essais
              .singleWhere((e) => e.outil == OutilId.capteurs)
              .prereglage!
              .focaleEqMm;
      expect(focale(FicheSujetId.paysage), 24);
      expect(focale(FicheSujetId.sportAction), 200);
      // 400 mm réels sur APS-C (×1,5).
      expect(focale(FicheSujetId.animaux), 600);
      expect(focale(FicheSujetId.nuitEtoiles), 20);
      expect(focale(FicheSujetId.architecture), 24);
    });

    test('essais Exposition : mode Équivalence', () {
      for (final f in fiches) {
        final p = f.essais
            .firstWhere((e) => e.outil == OutilId.exposition)
            .prereglage!;
        expect(p.mode, ModeExposition.equivalence, reason: f.titre);
      }
    });

    test('Nuit et étoiles : mention « correspondance partielle »', () {
      for (final f in fiches) {
        expect(
          f.modeScene?.partiel ?? false,
          f.id == FicheSujetId.nuitEtoiles,
          reason: f.titre,
        );
      }
    });

    test('cartes : durée longue avec son unité', () {
      expect(
        reglagesCles(fiche(FicheSujetId.nuitEtoiles)),
        'f/\u20602.8 · 20\u00A0mm · 20\u00A0s',
      );
    });
  });

  // Exposition relative (tiers) = −Δouverture + Δvitesse + ΔISO − filtre.
  group('scénarios Exposition des fiches', () {
    test('1 Portrait : f/2.8 → f/5.6, ISO verrouillé → 1/60', () {
      final r = compenser(_expo(6, 12, 0), Reglage.ouverture, 12, Reglage.iso);
      expect(r?.vitesse, 18);
      expect(r?.iso, 0);
    });

    test('2 Paysage : f/11 → f/5.6, ISO verrouillé → 1/500', () {
      final r = compenser(_expo(18, 15, 0), Reglage.ouverture, 12, Reglage.iso);
      expect(r?.vitesse, 9);
    });

    test('3 Sport : 1/250 → 1/1000 → f/4, puis 1/2000 → ISO 200', () {
      final a = compenser(_expo(15, 12, 0), Reglage.vitesse, 6, Reglage.iso);
      expect(a?.ouverture, 9);
      final b = compenser(a!, Reglage.vitesse, 3, Reglage.ouverture);
      expect(b?.iso, 3);
      expect(b?.ouverture, 9);
    });

    test('4 Animaux : 1/500 → 1/1000, ouverture verrouillée → ISO 800', () {
      final r = compenser(
        _expo(12, 9, 6),
        Reglage.vitesse,
        6,
        Reglage.ouverture,
      );
      expect(r?.iso, 9);
    });

    test('5 Macro : f/8 → f/16, ISO verrouillé → 1/60', () {
      final r = compenser(_expo(15, 12, 0), Reglage.ouverture, 21, Reglage.iso);
      expect(r?.vitesse, 18);
    });

    test('6 Nuit : 30 s → 15 s, ouverture verrouillée → ISO 3 200', () {
      final r = compenser(
        _expo(6, 51, 12),
        Reglage.vitesse,
        48,
        Reglage.ouverture,
      );
      expect(r?.iso, 15);
    });

    test('7 Architecture : ISO 3 200 → 100, ouverture verrouillée → 1/4', () {
      final r = compenser(_expo(15, 15, 15), Reglage.iso, 0, Reglage.ouverture);
      expect(r?.vitesse, 30);
    });

    test('8 Rue : f/8 → f/11, vitesse verrouillée → ISO 800', () {
      final r = compenser(
        _expo(15, 12, 6),
        Reglage.ouverture,
        18,
        Reglage.vitesse,
      );
      expect(r?.iso, 9);
    });

    test('9a Pose longue : 1/125 → 2 s, ISO verrouillé → butée', () {
      // Ouverture nécessaire : 18 + 24 = 42 > 24 (f/22).
      expect(
        compenser(_expo(18, 15, 0), Reglage.vitesse, 39, Reglage.iso),
        isNull,
      );
    });

    test('9b Pose longue : ND1000 (30 tiers), la vitesse compense → 8 s', () {
      final r = compenserFiltreNd(_expo(18, 15, 0), 30, Reglage.vitesse);
      expect(r?.vitesse, 45);
      expect(r?.ouverture, 18);
      expect(r?.iso, 0);
    });

    test('10 Nature morte : f/2.8 → f/16, ISO verrouillé → 1/30', () {
      final r = compenser(_expo(6, 6, 0), Reglage.ouverture, 21, Reglage.iso);
      expect(r?.vitesse, 21);
      expect(vitesses[21], '1/30');
      expect(r?.iso, 0);
    });
  });

  // N = 2^((index + 3) / 6) ; H = f² / (N × 0,030) + f ; plein format.
  group('scénarios Profondeur de champ des fiches', () {
    test('1 Portrait : 85 mm, f/2.8, 2 m → ≈ 9 cm', () {
      expect(_h(85, 6), closeTo(85232, 1));
      final z = _zone(85, 6, 2000);
      expect(z.procheMm, closeTo(1956, 1));
      expect(z.lointaineMm, closeTo(2046, 1));
      expect(z.totaleMm, closeTo(90, 1));
    });

    test('point au loin (100 m) : net dès ≈ 1,7 m, ≈ 2,3 m et ≈ 4,5 m', () {
      // Paysage, Architecture, Nuit : avant « Y faire le point ».
      for (final (focale, ouverture, proche) in [
        (24.0, 18, 1669.0),
        (24.0, 15, 2343.0),
        (20.0, 6, 4503.0),
      ]) {
        final z = _zone(focale, ouverture, 100000);
        expect(z.procheMm, closeTo(proche, 2), reason: '$focale mm');
        expect(z.lointaineMm, double.infinity);
      }
    });

    test('2 Paysage : 24 mm, f/11, hyperfocale → ≈ 0,86 m à l\'infini', () {
      final h = _h(24, 18);
      expect(h, closeTo(1721, 1));
      final z = _zone(24, 18, h);
      expect(z.procheMm, closeTo(861, 1));
      expect(z.lointaineMm, double.infinity);
    });

    test('3 Sport : 200 mm, f/4, 20 m → ≈ 2,4 m', () {
      final z = _zone(200, 9, 20000);
      expect(z.procheMm, closeTo(18879, 2));
      expect(z.lointaineMm, closeTo(21263, 2));
      expect(z.totaleMm, closeTo(2384, 2));
    });

    test('4 Animaux : 400 mm, f/5.6, 15 m → ≈ 46 cm', () {
      final z = _zone(400, 12, 15000);
      expect(z.procheMm, closeTo(14771, 2));
      expect(z.lointaineMm, closeTo(15236, 2));
      expect(z.totaleMm, closeTo(465, 2));
    });

    test('5 Macro : 1:1, f/8 → 0,96 mm, f/16 effectif, perte de 2 IL', () {
      final n = nombreOuvertureExact(15);
      expect(profondeurChampMacroMm(n, _cercle, 1), closeTo(0.96, 0.01));
      expect(ouvertureEffective(n, 1), closeTo(16, 0.01));
      expect(perteLumiereIL(1), closeTo(2, 0.01));
    });

    test('6 Nuit : 20 mm, f/2.8, hyperfocale → ≈ 2,4 m à l\'infini', () {
      final h = _h(20, 6);
      expect(h, closeTo(4734, 1));
      final z = _zone(20, 6, h);
      expect(z.procheMm, closeTo(2367, 1));
      expect(z.lointaineMm, double.infinity);
    });

    test('7 Architecture : 24 mm, f/8, hyperfocale → ≈ 1,2 m à l\'infini', () {
      final h = _h(24, 15);
      expect(h, closeTo(2424, 1));
      expect(_zone(24, 15, h).procheMm, closeTo(1212, 1));
    });

    test('8 Rue : 35 mm, f/8, 3 m → ≈ 1,9 m à ≈ 7,2 m', () {
      expect(_h(35, 15), closeTo(5139, 1));
      final z = _zone(35, 15, 3000);
      expect(z.procheMm, closeTo(1898, 1));
      expect(z.lointaineMm, closeTo(7158, 1));
    });

    test('10 Nature morte : 50 mm, 65 cm → ≈ 2,6 cm à f/2.8, ≈ 7,5 cm à f/8, '
        '≈ 15 cm à f/16', () {
      expect(_zone(50, 6, 650).totaleMm, closeTo(26.5, 0.1));
      expect(_zone(50, 15, 650).totaleMm, closeTo(75.1, 0.1));
      expect(_zone(50, 21, 650).totaleMm, closeTo(151.8, 0.1));
    });
  });
}
