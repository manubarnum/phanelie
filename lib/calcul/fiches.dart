// Rubrique « Par sujet » : modèle des fiches, lecture du JSON, validation des
// préréglages. Dart pur (aucun import Flutter).
//
// Conventions :
// - réglages d'exposition = index entiers en tiers d'IL dans les tables de
//   `exposition.dart` (ouverture 0 – 24, vitesse 0 – 51, ISO 0 – 24, filtre ND
//   0 – 45 tiers), jamais de valeur affichée ;
// - focales en mm équivalent plein format (`focaleEqMm`) ;
// - distances en mètres dans les données (`distanceM`), en mm dans les calculs.
// - les textes peuvent contenir `*…*` et `**…**` (mise en valeur), à rendre par
//   l'écran ;
// - réglages et textes sont dans deux fichiers, réunis et typographiés à la
//   lecture (`donnees.dart`).

import '../commun/format_nombres.dart';
import '../commun/typographie.dart';
import 'donnees.dart';
import 'exposition.dart';
import 'identifiants.dart';
import 'prereglage.dart';
import 'profondeur_champ.dart';
import 'scenes_3d.dart';

/// Icône du mode scène, dessinée dans le style de la charte.
enum IconeModeScene { tete, montagne, coureur, fleur, personnageEtoile }

/// Nature d'une ligne du tableau « Réglages de départ ».
/// `autre` couvre Accessoires, Déclenchement, Position, etc. (avec `libelle`).
enum TypeReglage {
  mode,
  ouverture,
  vitesse,
  iso,
  focale,
  miseAuPoint,
  mesure,
  distance,
  autre,
}

/// Section « Sur votre boîtier » d'une fiche (mode scène correspondant).
class ModeScene {
  /// Crée la description d'un mode scène.
  const ModeScene({
    required this.icone,
    required this.nom,
    required this.ceQuilFait,
    required this.prenezLaMain,
    this.partiel = false,
  });

  /// Icône du mode.
  final IconeModeScene icone;

  /// Nom du mode (« Portrait », « Gros-plan »…).
  final String nom;

  /// Texte « Ce que fait ce mode ».
  final String ceQuilFait;

  /// Texte « Prenez la main ».
  final String prenezLaMain;

  /// Vrai si le mode ne correspond qu'en partie au sujet de la fiche.
  final bool partiel;
}

/// Une ligne du tableau « Réglages de départ ».
///
/// `valeur` porte le texte affiché. Les index (`ouverture`, `vitesse`, `iso`,
/// en tiers d'IL) ne sont renseignés que si la ligne correspond à une valeur
/// unique des tables (absents pour « résultat de la mesure », par exemple).
class LigneReglage {
  /// Crée une ligne de réglage.
  const LigneReglage({
    required this.type,
    required this.valeur,
    this.libelle,
    this.plage,
    this.ouverture,
    this.vitesse,
    this.iso,
    this.focaleEqMm,
    this.distanceM,
  });

  /// Nature de la ligne.
  final TypeReglage type;

  /// Libellé affiché quand `type` vaut `autre` (« Accessoires »…).
  final String? libelle;

  /// Texte de la colonne « Valeur ».
  final String valeur;

  /// Texte de la colonne « Plage utile ».
  final String? plage;

  /// Index d'ouverture (tiers d'IL, 0 = f/1.4, index ↑ = moins de lumière).
  final int? ouverture;

  /// Index de vitesse (tiers d'IL, 0 = 1/4000, index ↑ = plus de lumière).
  final int? vitesse;

  /// Index d'ISO (tiers d'IL, 0 = ISO 100, index ↑ = plus de lumière).
  final int? iso;

  /// Focale en mm, équivalent plein format.
  final double? focaleEqMm;

  /// Distance du sujet, en mètres.
  final double? distanceM;
}

/// Un tableau de réglages. Un seul par fiche, sans titre, sauf la fiche
/// « Filé et pose longue » (deux jeux : « Filé », « Pose longue »).
class JeuReglages {
  /// Crée un jeu de réglages.
  const JeuReglages({required this.lignes, this.titre});

  /// Titre du jeu, absent s'il est unique.
  final String? titre;

  /// Lignes du tableau, dans l'ordre d'affichage.
  final List<LigneReglage> lignes;
}

/// Élément des sections « Pourquoi », « Pièges courants » et « Variantes ».
class PointFiche {
  /// Crée un point de fiche.
  const PointFiche({
    required this.titre,
    required this.texte,
    this.chiffre,
    this.ficheLiee,
  });

  /// Partie en gras (peut être vide).
  final String titre;

  /// Explication (peut être vide si le titre suffit).
  final String texte;

  /// Chiffre tiré des outils, affiché en annotation.
  final String? chiffre;

  /// Fiche vers laquelle ce point renvoie.
  final FicheSujetId? ficheLiee;
}

/// Bouton « Essayer » : ouvre un outil, avec un préréglage facultatif.
class Essai {
  /// Crée un essai.
  const Essai({required this.outil, required this.libelle, this.prereglage});

  /// Outil ouvert.
  final OutilId outil;

  /// Texte du bouton ou de la consigne.
  final String libelle;

  /// État d'ouverture de l'outil (index en tiers d'IL), s'il y en a un.
  final Prereglage? prereglage;
}

/// Une fiche sujet (données affichées par l'écran générique).
class FicheSujet {
  /// Crée une fiche.
  const FicheSujet({
    required this.id,
    required this.titre,
    required this.objectif,
    required this.reglages,
    required this.pourquoi,
    required this.pieges,
    required this.variantes,
    required this.essais,
    this.modeScene,
    this.defi,
  });

  /// Identifiant fixe de la fiche.
  final FicheSujetId id;

  /// Titre affiché.
  final String titre;

  /// Objectif (une phrase).
  final String objectif;

  /// Section « Sur votre boîtier », si un mode scène correspond.
  final ModeScene? modeScene;

  /// Tableaux « Réglages de départ ».
  final List<JeuReglages> reglages;

  /// Section « Pourquoi ».
  final List<PointFiche> pourquoi;

  /// Section « Pièges courants ».
  final List<PointFiche> pieges;

  /// Section « Variantes ».
  final List<PointFiche> variantes;

  /// Section « Essayer ».
  final List<Essai> essais;

  /// Scène du « Défi photo », si la fiche en a un.
  final SceneId? defi;
}

/// Index de 0,3 s : à partir de là, les vitesses s'écrivent en secondes.
const int _indexPremiereDuree = 31;

/// Filtre ND maximal : 15 IL, soit 45 tiers d'IL (outil 1, filtre libre).
const int _filtreNdMaxTiers = 45;

/// Bornes du grossissement en mode macro : de 1:10 à 1:1.
const double _grossissementMin = 0.1;
const double _grossissementMax = 1.0;

/// Mise au point maximale de l'outil Profondeur de champ, en mètres.
const double _distanceMaxM = 100;

/// Bornes de température de couleur de l'outil Balance des blancs, en kelvins.
const int _kelvinMin = 1900;
const int _kelvinMax = 10000;

/// Lit les fiches : [structure] `{ "version": 1, "fiches": [ … ] }` et ses
/// [textes] dans la [langue], réunis par [reunirDonnees].
///
/// Lève une [FormatException] si le JSON est mal formé, si un enum est
/// inconnu ou si un champ requis est absent. La validité des index et des
/// préréglages se contrôle ensuite avec [erreursFiche].
List<FicheSujet> fichesDepuisJson(
  String structure,
  String textes, {
  Langue langue = Langue.fr,
}) {
  final racine = reunirDonnees(structure, textes, langue: langue);
  return [
    for (final f in _liste(racine, 'fiches')) _fiche(_objet(f, 'fiches')),
  ];
}

/// Contrôle un préréglage pour l'outil qu'il ouvre.
///
/// Renvoie la liste des erreurs (vide = préréglage valide) :
/// - index d'ouverture, de vitesse et d'ISO dans leurs tables, filtre ND de
///   0 à 45 tiers ;
/// - mode Équivalence : un réglage verrouillé est exigé ;
/// - températures de couleur de 1 900 à 10 000 K ;
/// - Profondeur de champ : ouverture exigée (sinon l'outil garderait la
///   sienne et les chiffres annoncés seraient faux) ; exactement un réglage
///   parmi `distanceM`, `grossissement` et `faireLePointHyperfocale` ;
///   focale présente dans
///   `focalesMm` (facultative en macro) ; distance comprise entre la distance
///   minimale de la focale et 100 m ; grossissement de 0,1 à 1.
List<String> erreursPrereglage(OutilId outil, Prereglage p) {
  final erreurs = _erreursIndex(
    ouverture: p.ouverture,
    vitesse: p.vitesse,
    iso: p.iso,
    filtreNd: p.filtreNd,
  );
  if (p.mode == ModeExposition.equivalence && p.verrouille == null) {
    erreurs.add('mode Équivalence sans réglage verrouillé');
  }
  for (final k in [p.sceneK, p.reglageK]) {
    if (k != null && (k < _kelvinMin || k > _kelvinMax)) {
      erreurs.add('température $k K hors de $_kelvinMin – $_kelvinMax K');
    }
  }
  if (p.manches case final m? when m < 1) {
    erreurs.add('$m manche(s) : au moins une');
  }
  if (outil == OutilId.profondeurChamp) {
    erreurs.addAll(_erreursProfondeurChamp(p));
  }
  return erreurs;
}

/// Contrôle une fiche : index des lignes de réglages, préréglages des essais,
/// renvois vers une autre fiche (`ficheLiee` différent de la fiche elle-même).
///
/// Renvoie la liste des erreurs (vide = fiche valide).
List<String> erreursFiche(FicheSujet f) {
  final erreurs = <String>[];
  if (f.reglages.isEmpty) erreurs.add('aucun jeu de réglages');
  for (final jeu in f.reglages) {
    for (final ligne in jeu.lignes) {
      if (ligne.type == TypeReglage.autre &&
          (ligne.libelle ?? '').trim().isEmpty) {
        erreurs.add(
          'réglage « ${ligne.valeur} » : type « autre » sans libellé',
        );
      }
      for (final e in _erreursIndex(
        ouverture: ligne.ouverture,
        vitesse: ligne.vitesse,
        iso: ligne.iso,
      )) {
        erreurs.add('réglage « ${ligne.valeur} » : $e');
      }
    }
  }
  for (final point in [...f.pourquoi, ...f.pieges, ...f.variantes]) {
    if (point.ficheLiee == f.id) {
      erreurs.add('« ${point.titre} » renvoie à la fiche elle-même');
    }
  }
  for (final essai in f.essais) {
    final p = essai.prereglage;
    if (p == null) continue;
    for (final e in erreursPrereglage(essai.outil, p)) {
      erreurs.add('essai ${essai.outil.name} : $e');
    }
  }
  return erreurs;
}

/// Réglages clés de la carte d'une fiche : « f/2.8 · 85 mm · 1/250 ».
///
/// Prend le premier jeu de réglages, dans l'ordre ouverture · focale ·
/// vitesse, et omet les valeurs sans index (ou sans focale).
///
/// Vitesse sans unité jusqu'à 1/4 ; au-delà, « 20 s » (« 20 » seul serait
/// ambigu). Typographiés : « f/2.8 » ne se coupe pas en fin de ligne.
String reglagesCles(FicheSujet f, {Langue langue = Langue.fr}) {
  if (f.reglages.isEmpty) return '';
  int? ouverture, vitesse;
  double? focale;
  for (final ligne in f.reglages.first.lignes) {
    ouverture ??= ligne.ouverture;
    focale ??= ligne.focaleEqMm;
    vitesse ??= ligne.vitesse;
  }
  return typographier(
    [
      if (ouverture != null) libelleOuverture(ouverture),
      if (focale != null) '${formaterDecimal(focale, langue: langue)}\u00A0mm',
      if (vitesse != null)
        libelleVitesse(
          vitesse,
          court: vitesse < _indexPremiereDuree,
          langue: langue,
        ),
    ].join(' · '),
    langue: langue,
  );
}

// --- Validation -----------------------------------------------------------

List<String> _erreursIndex({
  int? ouverture,
  int? vitesse,
  int? iso,
  int? filtreNd,
}) {
  final erreurs = <String>[];
  void controler(String nom, int? index, int max) {
    if (index != null && (index < 0 || index > max)) {
      erreurs.add('index $nom $index hors de 0 – $max');
    }
  }

  controler('ouverture', ouverture, ouvertures.length - 1);
  controler('vitesse', vitesse, vitesses.length - 1);
  controler('ISO', iso, isos.length - 1);
  controler('filtre ND', filtreNd, _filtreNdMaxTiers);
  return erreurs;
}

List<String> _erreursProfondeurChamp(Prereglage p) {
  final erreurs = <String>[];
  if (p.ouverture == null) erreurs.add('ouverture absente');
  final distanceM = p.distanceM;
  final grossissement = p.grossissement;
  final nombre =
      (distanceM != null ? 1 : 0) +
      (grossissement != null ? 1 : 0) +
      (p.faireLePointHyperfocale == true ? 1 : 0);
  if (nombre != 1) {
    erreurs.add(
      'il faut exactement un réglage parmi distance, grossissement et '
      'hyperfocale ($nombre fournis)',
    );
  }
  if (grossissement != null &&
      (grossissement < _grossissementMin ||
          grossissement > _grossissementMax)) {
    erreurs.add('grossissement $grossissement hors de 0,1 – 1');
  }
  final focale = p.focaleEqMm;
  if (focale == null) {
    // En macro, la profondeur de champ ne dépend pas de la focale.
    if (grossissement == null) erreurs.add('focale absente');
  } else if (!focalesMm.any((f) => (f - focale).abs() < 1e-6)) {
    erreurs.add('focale ${formaterDecimal(focale)} mm absente de la liste');
  } else if (distanceM != null) {
    final distanceMm = distanceM * 1000;
    if (distanceMm < distanceMinimaleMm(focale)) {
      erreurs.add('distance $distanceM m inférieure au minimum de la focale');
    } else if (distanceM > _distanceMaxM) {
      erreurs.add('distance $distanceM m supérieure à 100 m');
    }
  }
  return erreurs;
}

// --- Lecture du JSON --------------------------------------------------------

FicheSujet _fiche(Map<String, dynamic> j) {
  final modeScene = j['modeScene'];
  final defi = j['defi'];
  return FicheSujet(
    id: _valeurEnum(FicheSujetId.values, j['id'], 'id'),
    titre: _texte(j, 'titre'),
    objectif: _texte(j, 'objectif'),
    modeScene: modeScene == null
        ? null
        : _modeScene(_objet(modeScene, 'modeScene')),
    reglages: [
      for (final r in _liste(j, 'reglages')) _jeu(_objet(r, 'reglages')),
    ],
    pourquoi: _points(j, 'pourquoi'),
    pieges: _points(j, 'pieges'),
    variantes: _points(j, 'variantes'),
    essais: [for (final e in _liste(j, 'essais')) _essai(_objet(e, 'essais'))],
    defi: defi == null ? null : _valeurEnum(SceneId.values, defi, 'defi'),
  );
}

ModeScene _modeScene(Map<String, dynamic> j) => ModeScene(
  icone: _valeurEnum(IconeModeScene.values, j['icone'], 'icone'),
  nom: _texte(j, 'nom'),
  ceQuilFait: _texte(j, 'ceQuilFait'),
  prenezLaMain: _texte(j, 'prenezLaMain'),
  partiel: _booleen(j, 'partiel'),
);

JeuReglages _jeu(Map<String, dynamic> j) => JeuReglages(
  titre: _texteOpt(j, 'titre'),
  lignes: [for (final l in _liste(j, 'lignes')) _ligne(_objet(l, 'lignes'))],
);

LigneReglage _ligne(Map<String, dynamic> j) => LigneReglage(
  type: _valeurEnum(TypeReglage.values, j['type'], 'type'),
  libelle: _texteOpt(j, 'libelle'),
  valeur: _texte(j, 'valeur'),
  plage: _texteOpt(j, 'plage'),
  ouverture: _entierOpt(j, 'ouverture'),
  vitesse: _entierOpt(j, 'vitesse'),
  iso: _entierOpt(j, 'iso'),
  focaleEqMm: _reelOpt(j, 'focaleEqMm'),
  distanceM: _reelOpt(j, 'distanceM'),
);

List<PointFiche> _points(Map<String, dynamic> j, String cle) => [
  for (final p in _liste(j, cle)) _point(_objet(p, cle)),
];

/// `titre` ou `texte` peut manquer (chaîne vide), mais pas les deux.
PointFiche _point(Map<String, dynamic> j) {
  final titre = _texteOpt(j, 'titre') ?? '';
  final texte = _texteOpt(j, 'texte') ?? '';
  if (titre.isEmpty && texte.isEmpty) {
    throw const FormatException('Point de fiche sans « titre » ni « texte »');
  }
  final ficheLiee = j['ficheLiee'];
  return PointFiche(
    titre: titre,
    texte: texte,
    chiffre: _texteOpt(j, 'chiffre'),
    ficheLiee: ficheLiee == null
        ? null
        : _valeurEnum(FicheSujetId.values, ficheLiee, 'ficheLiee'),
  );
}

Essai _essai(Map<String, dynamic> j) {
  final prereglage = j['prereglage'];
  return Essai(
    outil: _valeurEnum(OutilId.values, j['outil'], 'outil'),
    libelle: _texte(j, 'libelle'),
    prereglage: prereglage == null
        ? null
        : Prereglage.depuisJson(_objet(prereglage, 'prereglage')),
  );
}

Map<String, dynamic> _objet(Object? valeur, String ou) {
  if (valeur is Map<String, dynamic>) return valeur;
  throw FormatException('Objet JSON attendu pour « $ou »');
}

List<dynamic> _liste(Map<String, dynamic> j, String cle) {
  final valeur = j[cle];
  if (valeur is List) return valeur;
  throw FormatException('Liste requise absente : « $cle »');
}

String _texte(Map<String, dynamic> j, String cle) {
  final valeur = j[cle];
  if (valeur is String) return valeur;
  throw FormatException('Texte requis absent : « $cle »');
}

String? _texteOpt(Map<String, dynamic> j, String cle) {
  final valeur = j[cle];
  if (valeur == null) return null;
  if (valeur is String) return valeur;
  throw FormatException('Texte attendu pour « $cle »');
}

/// Booléen facultatif, faux s'il est absent.
bool _booleen(Map<String, dynamic> j, String cle) {
  final valeur = j[cle];
  if (valeur == null || valeur is bool) return valeur == true;
  throw FormatException('Booléen attendu pour « $cle »');
}

int? _entierOpt(Map<String, dynamic> j, String cle) {
  final valeur = j[cle];
  if (valeur == null || valeur is int) return valeur as int?;
  throw FormatException('Index entier attendu pour « $cle »');
}

double? _reelOpt(Map<String, dynamic> j, String cle) {
  final valeur = j[cle];
  if (valeur == null) return null;
  if (valeur is num) return valeur.toDouble();
  throw FormatException('Nombre attendu pour « $cle »');
}

T _valeurEnum<T extends Enum>(List<T> valeurs, Object? nom, String champ) {
  for (final v in valeurs) {
    if (v.name == nom) return v;
  }
  throw FormatException('Valeur « $nom » inconnue pour « $champ »');
}
