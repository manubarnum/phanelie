// Parcours guidé « Premiers pas » : modèle des étapes (données), conditions de
// réussite, quiz et progression locale. Dart pur, aucun import Flutter.
//
// Conventions :
// - réglages d'exposition = index de tiers d'IL (tables de `exposition.dart`),
//   jamais de valeur affichée ;
// - écart d'exposition en tiers d'IL, positif = plus de lumière que la référence
//   (−Δouverture + Δvitesse + ΔISO − Δfiltre, calculé par `Exposition.ecartEnTiers`) ;
// - index de vitesse : plus petit = plus rapide (1/1000 = 6, 1/15 = 24) ;
// - profondeur de champ en mètres (`double`, `double.infinity` possible).
//
// `dureeMinutes`, `objectif`, `comprendre` et `mission` peuvent manquer (null, ''
// ou []) : leurs textes ne sont pas tous rédigés.

import 'dart:math';

import '../commun/format_nombres.dart';
import 'donnees.dart';
import 'exposition.dart';
import 'identifiants.dart';
import 'prereglage.dart';

/// Les trois niveaux du parcours (4 étapes chacun).
enum NiveauParcours { comprendreLaLumiere, prendreLaMain, allerPlusLoin }

/// Les 12 étapes, dans l'ordre conseillé.
enum EtapeParcoursId {
  appareilEtModes,
  triangleExposition,
  ouvertureEtFlou,
  vitesseEtMouvement,
  isoEtBruit,
  prioriteOuverture,
  prioriteVitesse,
  composerImage,
  couleurLumiere,
  modeManuel,
  capteursEtFocales,
  rawImageFinale,
}

/// Version du parcours : reflex (ou hybride) ou téléphone seul.
enum ProfilAppareil { reflexOuHybride, telephone }

/// Types de condition de réussite d'une découverte.
enum TypeCondition {
  /// Écart nul avec la référence ; `seuil` = index d'ouverture exigé
  /// (facultatif : sans seuil, seul l'écart nul compte).
  expositionEquivalente,

  /// Vitesse aussi rapide ou plus rapide : index de vitesse ≤ `seuil`.
  vitesseAuPlus,

  /// Vitesse aussi lente ou plus lente : index de vitesse ≥ `seuil`.
  vitesseAuMoins,

  /// |écart| ≤ `seuil` (tolérance en tiers d'IL, 1 par défaut).
  jaugeAZero,

  /// Profondeur de champ strictement inférieure à `seuil` (en mètres).
  profondeurInferieureA,

  /// Profondeur de champ strictement supérieure à `seuil` (en mètres) ;
  /// une profondeur infinie dépasse tout seuil.
  profondeurSuperieureA,
}

/// Niveau d'une étape, déduit de son rang (4 étapes par niveau).
NiveauParcours niveauDe(EtapeParcoursId id) =>
    NiveauParcours.values[id.index ~/ 4];

/// Forme « données » d'une condition de réussite (sérialisable).
class ConditionReussite {
  const ConditionReussite(this.type, {this.seuil});

  /// Lit `{ "type": …, "seuil"?: … }` ; [FormatException] si invalide.
  factory ConditionReussite.depuisJson(Map<String, dynamic> j) {
    final type = _enumParNom(TypeCondition.values, j['type'], 'type');
    final seuil = j['seuil'];
    if (seuil != null && seuil is! num) {
      throw const FormatException('« seuil » doit être un nombre');
    }
    final seuilFacultatif =
        type == TypeCondition.expositionEquivalente ||
        type == TypeCondition.jaugeAZero;
    if (seuil == null && !seuilFacultatif) {
      throw FormatException('« seuil » manquant pour ${type.name}');
    }
    return ConditionReussite(type, seuil: seuil as num?);
  }

  final TypeCondition type;

  /// Index (ouverture, vitesse), tolérance en tiers d'IL ou mètres, selon [type].
  final num? seuil;
}

/// Une cible de « Découvrir » : un outil **ou** une fiche, avec sa consigne.
/// Sans [conditionDeReussite], la découverte se valide par « J'ai fait ».
class Decouverte {
  const Decouverte({
    this.outil,
    this.fiche,
    this.prereglage,
    required this.consigne,
    this.conditionDeReussite,
  }) : assert((outil == null) != (fiche == null));

  /// [FormatException] si `outil` et `fiche` sont tous deux présents ou absents.
  factory Decouverte.depuisJson(Map<String, dynamic> j) {
    final outil = j['outil'] == null
        ? null
        : _enumParNom(OutilId.values, j['outil'], 'outil');
    final fiche = j['fiche'] == null
        ? null
        : _enumParNom(FicheSujetId.values, j['fiche'], 'fiche');
    if ((outil == null) == (fiche == null)) {
      throw const FormatException(
        'Une découverte cible exactement un outil ou une fiche',
      );
    }
    final prereglage = j['prereglage'];
    final condition = j['conditionDeReussite'];
    return Decouverte(
      outil: outil,
      fiche: fiche,
      prereglage: prereglage == null
          ? null
          : Prereglage.depuisJson(_objet(prereglage, 'prereglage')),
      consigne: _texte(j, 'consigne'),
      conditionDeReussite: condition == null
          ? null
          : ConditionReussite.depuisJson(
              _objet(condition, 'conditionDeReussite'),
            ),
    );
  }

  final OutilId? outil;
  final FicheSujetId? fiche;

  /// État d'ouverture de l'outil ; absent pour le second temps d'une consigne
  /// en deux temps (l'outil reste dans l'état courant).
  final Prereglage? prereglage;
  final String consigne;
  final ConditionReussite? conditionDeReussite;
}

/// Un outil à ouvrir librement depuis une étape. Il ne compte pas dans
/// « étape faite », à la différence d'une [Decouverte] : en ajouter un ne
/// rouvre donc pas une étape déjà terminée.
class LienEtape {
  const LienEtape({
    required this.outil,
    required this.libelle,
    this.prereglage,
  });

  /// [FormatException] si `outil` ou `libelle` manque ou est mal typé.
  factory LienEtape.depuisJson(Map<String, dynamic> j) {
    final prereglage = j['prereglage'];
    return LienEtape(
      outil: _enumParNom(OutilId.values, j['outil'], 'outil'),
      libelle: _texte(j, 'libelle'),
      prereglage: prereglage == null
          ? null
          : Prereglage.depuisJson(_objet(prereglage, 'prereglage')),
    );
  }

  final OutilId outil;

  /// Texte du bouton.
  final String libelle;

  /// État d'ouverture de l'outil.
  final Prereglage? prereglage;
}

/// Une question du quiz. [bonneReponse] = index dans [choix] (ordre d'origine,
/// avant mélange à l'affichage).
class Question {
  const Question({
    required this.enonce,
    required this.choix,
    required this.bonneReponse,
    required this.explication,
    this.enonceTelephone,
    this.choixTelephone,
    this.bonneReponseTelephone,
    this.explicationTelephone,
  });

  /// [FormatException] si un index de bonne réponse sort de ses choix.
  factory Question.depuisJson(Map<String, dynamic> j) {
    final choix = _textes(j['choix'], 'choix');
    final bonne = j['bonneReponse'];
    if (choix.length < 2 ||
        bonne is! int ||
        bonne < 0 ||
        bonne >= choix.length) {
      throw const FormatException('« choix » ou « bonneReponse » invalide');
    }
    final choixTel = j['choixTelephone'] == null
        ? null
        : _textes(j['choixTelephone'], 'choixTelephone');
    final bonneTel = j['bonneReponseTelephone'];
    if (bonneTel != null && bonneTel is! int) {
      throw const FormatException('« bonneReponseTelephone » invalide');
    }
    if (choixTel != null && bonneTel == null) {
      throw const FormatException(
        '« choixTelephone » sans « bonneReponseTelephone »',
      );
    }
    if (bonneTel is int &&
        (bonneTel < 0 || bonneTel >= (choixTel ?? choix).length)) {
      throw const FormatException('« bonneReponseTelephone » hors des choix');
    }
    return Question(
      enonce: _texte(j, 'enonce'),
      choix: choix,
      bonneReponse: bonne,
      explication: _texte(j, 'explication'),
      enonceTelephone: _texteFacultatif(j, 'enonceTelephone'),
      choixTelephone: choixTel,
      bonneReponseTelephone: bonneTel as int?,
      explicationTelephone: _texteFacultatif(j, 'explicationTelephone'),
    );
  }

  final String enonce;
  final List<String> choix;
  final int bonneReponse;
  final String explication;
  final String? enonceTelephone;
  final List<String>? choixTelephone;
  final int? bonneReponseTelephone;
  final String? explicationTelephone;

  bool _tel(ProfilAppareil p) => p == ProfilAppareil.telephone;

  /// Énoncé pour le profil : variante téléphone si elle existe.
  String enoncePour(ProfilAppareil p) =>
      _tel(p) ? enonceTelephone ?? enonce : enonce;

  /// Choix pour le profil, dans l'ordre d'origine.
  List<String> choixPour(ProfilAppareil p) =>
      _tel(p) ? choixTelephone ?? choix : choix;

  /// Index de la bonne réponse dans [choixPour] (ordre d'origine).
  int bonneReponsePour(ProfilAppareil p) =>
      _tel(p) ? bonneReponseTelephone ?? bonneReponse : bonneReponse;

  /// Explication pour le profil.
  ///
  /// Quand une variante téléphone existe sans `explicationTelephone`,
  /// l'explication commune ne lui correspond pas : renvoie '' et l'écran
  /// n'affiche que la bonne réponse.
  String explicationPour(ProfilAppareil p) {
    if (!_tel(p)) return explication;
    final aVariante = enonceTelephone != null || choixTelephone != null;
    return explicationTelephone ?? (aVariante ? '' : explication);
  }
}

/// Une étape du parcours (données).
class EtapeParcours {
  const EtapeParcours({
    required this.id,
    required this.niveau,
    required this.titre,
    this.dureeMinutes,
    this.objectif = '',
    required this.decouvrir,
    this.comprendre = const [],
    this.liens = const [],
    required this.quiz,
    required this.mission,
    this.missionTelephone,
    this.consigneTelephone,
    this.consigneTelephoneWeb,
  });

  /// [FormatException] si un champ obligatoire manque ou est mal typé.
  factory EtapeParcours.depuisJson(Map<String, dynamic> j) {
    final niveau = j['niveau'];
    final duree = j['dureeMinutes'];
    final comprendre = j['comprendre'];
    final liens = j['liens'];
    return EtapeParcours(
      id: _enumParNom(EtapeParcoursId.values, j['id'], 'id'),
      // Nom de l'enum ; un numéro 1 à 3 est toléré.
      niveau: niveau is int && niveau >= 1 && niveau <= 3
          ? NiveauParcours.values[niveau - 1]
          : _enumParNom(NiveauParcours.values, niveau, 'niveau'),
      titre: _texte(j, 'titre'),
      dureeMinutes: duree is int ? duree : null,
      objectif: _texteFacultatif(j, 'objectif') ?? '',
      decouvrir: List.unmodifiable([
        for (final d in _liste(j['decouvrir'], 'decouvrir'))
          Decouverte.depuisJson(_objet(d, 'decouvrir')),
      ]),
      comprendre: comprendre == null
          ? const []
          : comprendre is String
          ? [comprendre]
          : _textes(comprendre, 'comprendre'),
      liens: liens == null
          ? const []
          : List.unmodifiable([
              for (final l in _liste(liens, 'liens'))
                LienEtape.depuisJson(_objet(l, 'liens')),
            ]),
      quiz: List.unmodifiable([
        for (final q in _liste(j['quiz'], 'quiz'))
          Question.depuisJson(_objet(q, 'quiz')),
      ]),
      mission: _texteFacultatif(j, 'mission') ?? '',
      missionTelephone: _texteFacultatif(j, 'missionTelephone'),
      consigneTelephone: _texteFacultatif(j, 'consigneTelephone'),
      consigneTelephoneWeb: _texteFacultatif(j, 'consigneTelephoneWeb'),
    );
  }

  final EtapeParcoursId id;
  final NiveauParcours niveau;
  final String titre;

  /// Durée indicative en minutes (≈ 10 à 15) ; null tant qu'elle n'est pas rédigée.
  final int? dureeMinutes;
  final String objectif;

  /// Cibles de « Découvrir », dans l'ordre ; deux temps = deux entrées.
  final List<Decouverte> decouvrir;

  /// Phrases du bloc « Comprendre ».
  final List<String> comprendre;

  /// Outils proposés sous « Comprendre », pour qui veut en voir plus.
  final List<LienEtape> liens;
  final List<Question> quiz;
  final String mission;
  final String? missionTelephone;
  final String? consigneTelephone;

  /// Remplace [consigneTelephone] dans la version web, quand elle parle de ce
  /// qui n'existe que sous Android ; vide : pas de consigne.
  final String? consigneTelephoneWeb;

  /// Consigne du profil téléphone, `null` s'il n'y en a pas.
  String? consigneTelephonePour({required bool web}) {
    final t = web
        ? consigneTelephoneWeb ?? consigneTelephone
        : consigneTelephone;
    return t == null || t.isEmpty ? null : t;
  }
}

/// État d'un outil observé par le parcours (fourni par l'écran de l'outil).
class EtatOutil {
  const EtatOutil({this.exposition, this.reference, this.profondeurChampM});

  /// Exposition courante (index de tiers d'IL).
  final Exposition? exposition;

  /// Exposition de référence (mesure de lumière simulée).
  final Exposition? reference;

  /// Profondeur de champ totale, en mètres ; `double.infinity` possible.
  final double? profondeurChampM;
}

/// Lit les étapes : [structure] `{ "version": 1, "etapes": [ … ] }` et ses
/// [textes] dans la [langue], réunis par [reunirDonnees]. [FormatException]
/// si invalide.
List<EtapeParcours> etapesDepuisJson(
  String structure,
  String textes, {
  Langue langue = Langue.fr,
}) {
  final racine = reunirDonnees(structure, textes, langue: langue);
  return List.unmodifiable([
    for (final e in _liste(racine['etapes'], 'etapes'))
      EtapeParcours.depuisJson(_objet(e, 'etapes')),
  ]);
}

/// Vrai si la condition [c] est remplie par l'état [e]. Fonction pure ;
/// renvoie `false` si l'état nécessaire (exposition, référence, profondeur)
/// ou un seuil obligatoire est absent. Comparaisons de profondeur strictes.
bool conditionRemplie(ConditionReussite c, EtatOutil e) {
  final seuil = c.seuil;
  final ex = e.exposition;
  final ref = e.reference;
  final pdc = e.profondeurChampM;
  return switch (c.type) {
    TypeCondition.expositionEquivalente =>
      ex != null &&
          ref != null &&
          (seuil == null || ex.ouverture == seuil) &&
          ex.ecartEnTiers(ref) == 0,
    TypeCondition.vitesseAuPlus =>
      ex != null && seuil != null && ex.vitesse <= seuil,
    TypeCondition.vitesseAuMoins =>
      ex != null && seuil != null && ex.vitesse >= seuil,
    TypeCondition.jaugeAZero =>
      ex != null && ref != null && ex.ecartEnTiers(ref).abs() <= (seuil ?? 1),
    TypeCondition.profondeurInferieureA =>
      pdc != null && seuil != null && pdc < seuil,
    TypeCondition.profondeurSuperieureA =>
      pdc != null && seuil != null && pdc > seuil,
  };
}

/// Vrai si toutes les [reponses] sont justes pour le profil [p].
/// [reponses] : index choisis dans l'ordre **d'origine** des choix (avant
/// mélange), un par question. [ArgumentError] si les longueurs diffèrent.
bool quizReussi(List<Question> q, List<int> reponses, ProfilAppareil p) {
  if (q.length != reponses.length) {
    throw ArgumentError('Une réponse par question est attendue');
  }
  for (var i = 0; i < q.length; i++) {
    if (reponses[i] != q[i].bonneReponsePour(p)) return false;
  }
  return true;
}

/// Permutation de 0..n−1 pour l'affichage des choix : la position affichée `i`
/// montre le choix d'origine `ordre[i]`.
List<int> ordreMelange(int n, Random alea) =>
    List<int>.generate(n, (i) => i)..shuffle(alea);

/// Progression locale du parcours. Immuable : chaque méthode `avec…` renvoie
/// une nouvelle valeur. La mission est facultative et ne compte pas dans
/// « étape faite ».
class ProgressionParcours {
  const ProgressionParcours({
    this.profil,
    this.decouvertesReussies = const {},
    this.quizReussis = const {},
    this.missionsDeclarees = const {},
  });

  /// Relit [versJson]. Identifiants inconnus et valeurs mal typées ignorés,
  /// sans exception.
  factory ProgressionParcours.depuisJson(Map<String, dynamic> j) {
    T? parNom<T extends Enum>(List<T> valeurs, Object? nom) {
      for (final v in valeurs) {
        if (v.name == nom) return v;
      }
      return null;
    }

    Set<EtapeParcoursId> ids(Object? liste) {
      final resultat = <EtapeParcoursId>{};
      if (liste is List) {
        for (final nom in liste) {
          final id = parNom(EtapeParcoursId.values, nom);
          if (id != null) resultat.add(id);
        }
      }
      return resultat;
    }

    final decouvertes = <EtapeParcoursId, Set<int>>{};
    final d = j['decouvertesReussies'];
    if (d is Map) {
      d.forEach((cle, valeur) {
        final id = parNom(EtapeParcoursId.values, cle);
        if (id == null || valeur is! List) return;
        final indices = {
          for (final i in valeur)
            if (i is int && i >= 0) i,
        };
        if (indices.isNotEmpty) decouvertes[id] = indices;
      });
    }
    return ProgressionParcours(
      profil: parNom(ProfilAppareil.values, j['profil']),
      decouvertesReussies: decouvertes,
      quizReussis: ids(j['quizReussis']),
      missionsDeclarees: ids(j['missionsDeclarees']),
    );
  }

  /// Profil choisi ; null tant que la question n'a pas été posée.
  final ProfilAppareil? profil;

  /// Par étape, index (dans `decouvrir`) des découvertes réussies.
  final Map<EtapeParcoursId, Set<int>> decouvertesReussies;
  final Set<EtapeParcoursId> quizReussis;
  final Set<EtapeParcoursId> missionsDeclarees;

  /// Change le profil (modifiable à tout moment).
  ProgressionParcours avecProfil(ProfilAppareil? p) => ProgressionParcours(
    profil: p,
    decouvertesReussies: decouvertesReussies,
    quizReussis: quizReussis,
    missionsDeclarees: missionsDeclarees,
  );

  /// Mémorise la découverte n° [index] (≥ 0) de l'étape [id] ; acquis définitif.
  ProgressionParcours avecDecouverte(EtapeParcoursId id, int index) {
    if (index < 0) throw ArgumentError.value(index, 'index');
    return ProgressionParcours(
      profil: profil,
      decouvertesReussies: {
        ...decouvertesReussies,
        id: {...?decouvertesReussies[id], index},
      },
      quizReussis: quizReussis,
      missionsDeclarees: missionsDeclarees,
    );
  }

  /// Mémorise le quiz réussi de l'étape [id].
  ProgressionParcours avecQuiz(EtapeParcoursId id) => ProgressionParcours(
    profil: profil,
    decouvertesReussies: decouvertesReussies,
    quizReussis: {...quizReussis, id},
    missionsDeclarees: missionsDeclarees,
  );

  /// Mémorise la mission déclarée (« J'ai fait ») de l'étape [id].
  ProgressionParcours avecMission(EtapeParcoursId id) => ProgressionParcours(
    profil: profil,
    decouvertesReussies: decouvertesReussies,
    quizReussis: quizReussis,
    missionsDeclarees: {...missionsDeclarees, id},
  );

  /// Étape faite = toutes ses découvertes réussies + quiz réussi.
  bool estFaite(EtapeParcours e) {
    final reussies = decouvertesReussies[e.id] ?? const <int>{};
    for (var i = 0; i < e.decouvrir.length; i++) {
      if (!reussies.contains(i)) return false;
    }
    return quizReussis.contains(e.id);
  }

  /// Étape suivante **conseillée** (jamais bloquante) : la première non faite ;
  /// null si tout est fait.
  EtapeParcoursId? etapeSuivante(List<EtapeParcours> e) {
    for (final etape in e) {
      if (!estFaite(etape)) return etape.id;
    }
    return null;
  }

  /// Nombre d'étapes faites parmi [e].
  int nombreFaites(List<EtapeParcours> e) => e.where(estFaite).length;

  /// Progression vide ; le profil est conservé.
  ProgressionParcours recommencer() => ProgressionParcours(profil: profil);

  /// Forme JSON pour `shared_preferences` : enums par leur nom, listes triées.
  Map<String, dynamic> versJson() {
    final p = profil;
    return {
      'version': 1,
      if (p != null) 'profil': p.name,
      'decouvertesReussies': {
        for (final id in EtapeParcoursId.values)
          if (decouvertesReussies[id]?.isNotEmpty ?? false)
            id.name: decouvertesReussies[id]!.toList()..sort(),
      },
      'quizReussis': [
        for (final id in EtapeParcoursId.values)
          if (quizReussis.contains(id)) id.name,
      ],
      'missionsDeclarees': [
        for (final id in EtapeParcoursId.values)
          if (missionsDeclarees.contains(id)) id.name,
      ],
    };
  }

  @override
  bool operator ==(Object other) =>
      other is ProgressionParcours &&
      other.profil == profil &&
      _memeEnsemble(other.quizReussis, quizReussis) &&
      _memeEnsemble(other.missionsDeclarees, missionsDeclarees) &&
      other.decouvertesReussies.length == decouvertesReussies.length &&
      decouvertesReussies.entries.every((e) {
        final autre = other.decouvertesReussies[e.key];
        return autre != null && _memeEnsemble(e.value, autre);
      });

  @override
  int get hashCode => Object.hash(
    profil,
    Object.hashAllUnordered(quizReussis),
    Object.hashAllUnordered(missionsDeclarees),
    Object.hashAllUnordered(
      decouvertesReussies.entries.map(
        (e) => Object.hash(e.key, Object.hashAllUnordered(e.value)),
      ),
    ),
  );
}

bool _memeEnsemble<T>(Set<T> a, Set<T> b) =>
    a.length == b.length && a.containsAll(b);

T _enumParNom<T extends Enum>(List<T> valeurs, Object? nom, String champ) {
  for (final v in valeurs) {
    if (v.name == nom) return v;
  }
  throw FormatException('Valeur inconnue pour « $champ » : $nom');
}

String _texte(Map<String, dynamic> j, String cle) {
  final v = j[cle];
  if (v is String) return v;
  throw FormatException('Texte attendu pour « $cle »');
}

String? _texteFacultatif(Map<String, dynamic> j, String cle) =>
    j[cle] == null ? null : _texte(j, cle);

List<Object?> _liste(Object? v, String cle) {
  if (v is List) return v;
  throw FormatException('Liste attendue pour « $cle »');
}

List<String> _textes(Object? v, String cle) {
  if (v is List && v.every((e) => e is String)) {
    return List<String>.unmodifiable(v.cast<String>());
  }
  throw FormatException('Liste de textes attendue pour « $cle »');
}

Map<String, dynamic> _objet(Object? v, String cle) {
  if (v is Map<String, dynamic>) return v;
  throw FormatException('Objet attendu pour « $cle »');
}
