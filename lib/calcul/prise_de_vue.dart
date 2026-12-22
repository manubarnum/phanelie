// Prise de vue : paramètres des simulations appliquées à une photo prise en
// automatique par le téléphone, et légende de partage. Dart pur.
//
// La photo porte ses réglages réels (EXIF : ouverture, durée de pose, ISO),
// qui servent de référence. Les réglages choisis par l'utilisateur sont des
// index des tables de `exposition.dart` ; leur écart avec la référence est
// simulé sur l'image :
//   - exposition : luminosité × 2^(écart / 3) ;
//   - pose plus longue : rafale d'images du viseur moyennées (filé) ;
//   - pose plus courte : impossible à simuler (le flou est déjà dans la
//     photo), signalé ;
//   - ouverture : flou de l'arrière-plan détouré, d'autant plus fort que le
//     diaphragme est ouvert ;
//   - ISO plus haut : grain ajouté.
// Les réglages réels sont placés sur l'index le plus proche de chaque table,
// et les écarts se calculent par différence d'index : les arrondis (jusqu'à
// 1/6 d'IL par réglage) ne créent pas d'écart au départ. Seule la part hors
// des tables (un téléphone pose à 1/8000 s ou à ISO 50) s'ajoute.

import 'dart:math' as math;

import 'exposition.dart';

double _log2(num x) => math.log(x) / math.ln2;

/// Plafond de la rafale : au-delà, mémoire et temps de calcul deviennent
/// excessifs. 16 images du viseur ≈ 0,53 s de pose.
const int nombreImagesMax = 16;

/// Durée d'une image du viseur, en secondes (30 images par seconde) :
/// valeur supposée quand elle n'a pas pu être mesurée pendant la rafale.
const double dureeImageFluxS = 1 / 30;

/// Durée mesurée d'une image du viseur : [ecoule] entre la première et la
/// dernière des [images], divisé par le nombre d'intervalles. `null` sous
/// deux images ; bornée de 1/120 à 1/4 s (une mesure aberrante ne fausse
/// pas la pose simulée). Un téléphone lent peut tomber à 10 ou 15 images
/// par seconde : le filé serait trop long avec la valeur supposée.
double? dureeImageMesuree(Duration ecoule, int images) {
  if (images < 2) return null;
  final s = ecoule.inMicroseconds / 1e6 / (images - 1);
  return s.clamp(1 / 120, 0.25).toDouble();
}

/// Rayon du flou de l'arrière-plan à f/1.4, en fraction du grand côté de
/// l'image : ordre de grandeur d'un portrait au 50 mm plein format.
const double rayonFlouMax = 0.025;

/// Écart type du grain à l'intensité 1 (niveaux de 0 à 1).
const double grainMax = 0.12;

/// Signature ajoutée sous la légende de partage.
const String signatureLegende = 'Phanélie – révéler l’image';

void _verifierValeur(double valeur, String nom) {
  if (!valeur.isFinite || !(valeur > 0)) {
    throw ArgumentError.value(valeur, nom, 'doit être finie et > 0');
  }
}

void _verifierIndex(int index, Reglage r, String nom) {
  if (index < 0 || index > r.indexMax) {
    throw ArgumentError.value(index, nom, 'hors de la table');
  }
}

int _borne(double index, Reglage r) =>
    index.round().clamp(0, r.indexMax).toInt();

/// Position non arrondie et non bornée d'un nombre d'ouverture [n] dans la
/// table des ouvertures : 6·log₂(N) − 3 (f/2 → 3, f/8 → 15).
double _positionOuverture(double n) => 6 * _log2(n) - 3;

/// Position d'une durée [dureeS] dans la table des vitesses :
/// 36 + 3·log₂(t) (1 s → 36, 1/128 s → 15).
double _positionVitesse(double dureeS) => 36 + 3 * _log2(dureeS);

/// Position d'une sensibilité [iso] dans la table des ISO : 3·log₂(ISO/100).
double _positionIso(double iso) => 3 * _log2(iso / 100);

/// Index d'ouverture le plus proche du nombre d'ouverture réel [n], borné à
/// la table (f/1.2 → 0). Lève [ArgumentError] si [n] n'est pas fini et > 0.
int indexOuvertureProche(double n) {
  _verifierValeur(n, 'n');
  return _borne(_positionOuverture(n), Reglage.ouverture);
}

/// Index de vitesse le plus proche de la durée réelle [dureeS], borné à la
/// table (1/10 000 s → 0, 60 s → 51). Lève [ArgumentError] si [dureeS]
/// n'est pas finie et > 0.
int indexVitesseProche(double dureeS) {
  _verifierValeur(dureeS, 'dureeS');
  return _borne(_positionVitesse(dureeS), Reglage.vitesse);
}

/// Index ISO le plus proche de la sensibilité réelle [iso], borné à la
/// table (ISO 50 → 0). Lève [ArgumentError] si [iso] n'est pas fini et > 0.
int indexIsoProche(double iso) {
  _verifierValeur(iso, 'iso');
  return _borne(_positionIso(iso), Reglage.iso);
}

/// Sensibilité exacte de l'index [index] : 100 × 2^(index / 3).
/// Lève [ArgumentError] si [index] sort de la table.
double isoExact(int index) {
  _verifierIndex(index, Reglage.iso, 'index');
  return 100 * math.pow(2, index / 3).toDouble();
}

/// Réglages réels d'une photo, lus dans ses données EXIF.
class ReglagesPhoto {
  /// Crée les réglages ; chaque valeur doit être finie et > 0.
  ReglagesPhoto({
    required this.ouverture,
    required this.dureeS,
    required this.iso,
  }) {
    _verifierValeur(ouverture, 'ouverture');
    _verifierValeur(dureeS, 'dureeS');
    _verifierValeur(iso, 'iso');
  }

  /// Réglages à partir des valeurs EXIF ; `null` si l'une manque ou n'a pas
  /// de sens (nulle, négative, non finie).
  static ReglagesPhoto? depuisValeurs({
    double? ouverture,
    double? dureeS,
    num? iso,
  }) {
    if (ouverture == null || dureeS == null || iso == null) return null;
    final valeurs = [ouverture, dureeS, iso.toDouble()];
    if (!valeurs.every((v) => v.isFinite && v > 0)) return null;
    return ReglagesPhoto(
      ouverture: ouverture,
      dureeS: dureeS,
      iso: iso.toDouble(),
    );
  }

  /// Nombre d'ouverture (FNumber), ex. 1,8.
  final double ouverture;

  /// Durée de pose en secondes (ExposureTime), ex. 0,008.
  final double dureeS;

  /// Sensibilité (ISOSpeedRatings), ex. 125.
  final double iso;

  double _position(Reglage r) => switch (r) {
    Reglage.ouverture => _positionOuverture(ouverture),
    Reglage.vitesse => _positionVitesse(dureeS),
    Reglage.iso => _positionIso(iso),
  };

  /// Réglages des tables les plus proches, bornés aux tables : point de
  /// départ de l'utilisateur.
  Exposition versExposition() => Exposition(
    indexOuvertureProche(ouverture),
    indexVitesseProche(dureeS),
    indexIsoProche(iso),
  );

  /// Lumière gagnée en bornant la photo aux tables, en tiers d'IL : 0 quand
  /// ses réglages sont dans les tables. Les arrondis à l'index le plus
  /// proche n'y entrent pas.
  double get _horsTables => Reglage.values.fold(0.0, (somme, r) {
    final position = _position(r);
    final borne = position.clamp(0, r.indexMax).toDouble();
    return somme + r.sensLumiere * (borne - position);
  });

  /// Écart d'exposition de [choisie] avec la photo, en tiers d'IL :
  /// positif = image plus claire. Nul pour [versExposition] quand la photo
  /// est dans les tables ; sinon, la part hors tables s'ajoute (ISO 50 à
  /// 1/8000 s : +3 + 3 = +6 tiers).
  int ecartEnTiers(Exposition choisie) =>
      choisie.ecartEnTiers(versExposition()) + _horsTables.round();

  @override
  String toString() => 'ReglagesPhoto(f/$ouverture, $dureeS s, ISO $iso)';
}

/// Réglages de départ. Sans consigne, ceux de la photo ; si elle sort des
/// tables (un téléphone descend à ISO 50 ou 25 en plein jour), l'ouverture
/// rend la lumière en trop : f/1.8 à ISO 50 devient f/2.5 à ISO 100, même
/// exposition, et la simulation ne démarre pas surexposée.
///
/// Venus d'un autre outil : [ouverture] et [vitesse]
/// (index des tables) remplacent ceux de la photo quand ils sont donnés, et
/// l'ISO compense, comme un ISO auto, pour garder l'exposition de la photo
/// décalée de [ecartEnTiers]. Un filtre ND de [filtreNd] tiers d'IL est
/// posé sur l'exposition, et l'ISO compense aussi sa perte de lumière.
/// L'ISO est borné à sa table : l'écart obtenu peut alors différer. Lève
/// [ArgumentError] si un index sort de sa table ou si [filtreNd] < 0.
Exposition departSouhaite(
  ReglagesPhoto reel, {
  int? ouverture,
  int? vitesse,
  int ecartEnTiers = 0,
  int filtreNd = 0,
}) {
  if (filtreNd < 0) {
    throw ArgumentError.value(filtreNd, 'filtreNd', 'doit être ≥ 0');
  }
  var e = reel.versExposition();
  if (ouverture == null &&
      vitesse == null &&
      ecartEnTiers == 0 &&
      filtreNd == 0) {
    final trop = reel.ecartEnTiers(e);
    return trop <= 0
        ? e
        : e.copieAvec(
            ouverture: math.min(e.ouverture + trop, Reglage.ouverture.indexMax),
          );
  }
  e = e.copieAvec(filtreNd: filtreNd);
  if (ouverture != null) {
    _verifierIndex(ouverture, Reglage.ouverture, 'ouverture');
    e = e.copieAvec(ouverture: ouverture);
  }
  if (vitesse != null) {
    _verifierIndex(vitesse, Reglage.vitesse, 'vitesse');
    e = e.copieAvec(vitesse: vitesse);
  }
  // Chaque cran d'ISO ajoute un tiers d'IL.
  final iso = e.iso + ecartEnTiers - reel.ecartEnTiers(e);
  return e.copieAvec(iso: iso.clamp(0, Reglage.iso.indexMax).toInt());
}

/// Faux si la vitesse demandée est plus rapide que la réelle (index plus
/// petit) : un mouvement flou ne peut pas être figé après coup.
/// Lève [ArgumentError] si un index sort de la table.
bool estSimulable(int vitesse, int vitesseReelle) {
  _verifierIndex(vitesse, Reglage.vitesse, 'vitesse');
  _verifierIndex(vitesseReelle, Reglage.vitesse, 'vitesseReelle');
  return vitesse >= vitesseReelle;
}

/// Nombre d'images du viseur à moyenner avant plafond : 1 tant que la pose
/// choisie n'est pas plus longue que la réelle ; sinon la durée choisie
/// divisée par celle d'une image du viseur ([dureeImageS]), arrondie, au
/// moins 1.
int _imagesRafale(int vitesse, int vitesseReelle, double dureeImageS) {
  _verifierIndex(vitesse, Reglage.vitesse, 'vitesse');
  _verifierIndex(vitesseReelle, Reglage.vitesse, 'vitesseReelle');
  _verifierValeur(dureeImageS, 'dureeImageS');
  if (vitesse <= vitesseReelle) return 1;
  return math.max(1, (dureeExacteS(vitesse) / dureeImageS).round());
}

/// Images du viseur à moyenner pour simuler la vitesse [vitesse] sur une
/// photo prise à [vitesseReelle] (index), bornées à [1, plafond] ; chaque
/// image dure [dureeImageS] secondes. Lève [ArgumentError] si un index sort
/// de la table.
int nombreImagesRafale(
  int vitesse,
  int vitesseReelle, {
  int plafond = nombreImagesMax,
  double dureeImageS = dureeImageFluxS,
}) => math.min(_imagesRafale(vitesse, vitesseReelle, dureeImageS), plafond);

/// Vitesse la plus rapide (index) que la rafale peut simuler : au moins deux
/// images du viseur de [dureeImageS] secondes. À 30 images par seconde,
/// 1/15 s (index 24) ; plus rapide, la pose tient dans une seule image et
/// rien ne change à l'écran.
int vitessePoseLongueMin({double dureeImageS = dureeImageFluxS}) {
  _verifierValeur(dureeImageS, 'dureeImageS');
  for (var v = 0; v < Reglage.vitesse.indexMax; v++) {
    if ((dureeExacteS(v) / dureeImageS).round() >= 2) return v;
  }
  return Reglage.vitesse.indexMax;
}

/// Flou de l'arrière-plan selon l'ouverture, de 1 à f/1.4 à 0 à f/22. Le
/// diamètre du flou varie comme 1/N (diamètre de la pupille), et non
/// linéairement avec l'index comme dans la vignette de l'outil Exposition.
/// Lève [ArgumentError] si [ouverture] sort de la table.
double intensiteFlouOptique(int ouverture) {
  _verifierIndex(ouverture, Reglage.ouverture, 'ouverture');
  final inverse = 1 / nombreOuvertureExact(ouverture);
  final inverseMax = 1 / nombreOuvertureExact(0);
  final inverseMin = 1 / nombreOuvertureExact(Reglage.ouverture.indexMax);
  return ((inverse - inverseMin) / (inverseMax - inverseMin))
      .clamp(0.0, 1.0)
      .toDouble();
}

/// Rayon du flou de l'arrière-plan, en fraction du grand côté de l'image :
/// [rayonFlouMax] × [intensiteFlouOptique] (0 à f/22).
double rayonFlou(int ouverture) =>
    rayonFlouMax * intensiteFlouOptique(ouverture);

/// Amplification de l'ISO choisi (index [iso]) par rapport à l'ISO réel
/// [isoReel] (valeur EXIF) : ISO exact ÷ ISO réel. Elle ne sert qu'au grain :
/// la luminosité vient de [gainExposition] seul.
double gainIso(int iso, double isoReel) {
  _verifierValeur(isoReel, 'isoReel');
  return isoExact(iso) / isoReel;
}

/// Grain à ajouter pour passer de [isoReel] à l'index [iso], de 0 à 1 : le
/// grain déjà présent dans la photo compte, rien n'est ajouté si l'ISO
/// choisi n'est pas plus haut. 1 = 8 IL de plus (ISO 100 → 25 600).
double intensiteGrain(int iso, double isoReel) =>
    (_log2(gainIso(iso, isoReel)) / 8).clamp(0.0, 1.0).toDouble();

/// Facteur de luminosité d'un écart de [ecartTiers] tiers d'IL :
/// 2^(écart / 3).
double gainExposition(int ecartTiers) => math.pow(2, ecartTiers / 3).toDouble();

/// Ce qu'il faut appliquer à la photo pour simuler les réglages choisis.
class ParametresSimulation {
  /// Crée les paramètres.
  const ParametresSimulation({
    required this.ecartEnTiers,
    required this.images,
    required this.rafalePlafonnee,
    required this.vitesseNonSimulable,
    required this.rayonFlou,
    required this.grain,
    this.dureeImageS = dureeImageFluxS,
  });

  /// Écart d'exposition en tiers d'IL (0 = même luminosité).
  final int ecartEnTiers;

  /// Nombre d'images du viseur à moyenner (1 = pas de rafale).
  final int images;

  /// Vrai si la pose choisie dépasse ce que la rafale peut couvrir : le
  /// filé simulé est celui de [images] × [dureeImageS].
  final bool rafalePlafonnee;

  /// Durée d'une image du viseur, en secondes (mesurée pendant la rafale,
  /// sinon [dureeImageFluxS]).
  final double dureeImageS;

  /// Vrai si la pose choisie est plus courte que celle de la photo.
  final bool vitesseNonSimulable;

  /// Rayon du flou de l'arrière-plan, en fraction du grand côté (0 = net).
  final double rayonFlou;

  /// Écart type du grain ajouté, niveaux de 0 à 1 (0 = aucun).
  final double grain;

  /// Facteur de luminosité : [gainExposition] de [ecartEnTiers].
  double get gain => gainExposition(ecartEnTiers);

  /// Durée de pose simulée par la rafale, en secondes.
  double get dureeSimuleeS => images * dureeImageS;

  /// Vrai si aucun effet n'est à appliquer.
  bool get neutre =>
      ecartEnTiers == 0 && images == 1 && rayonFlou == 0 && grain == 0;

  /// Effets réellement appliqués à l'image : sans [flou] (aucun sujet
  /// détouré), l'arrière-plan reste net ; [images] du viseur au plus (aucune
  /// sans rafale). Une photo sans effet n'est pas une simulation.
  ParametresSimulation effetsAppliques({
    required bool flou,
    required int images,
  }) => ParametresSimulation(
    ecartEnTiers: ecartEnTiers,
    images: math.max(1, math.min(this.images, images)),
    rafalePlafonnee: rafalePlafonnee,
    vitesseNonSimulable: vitesseNonSimulable,
    rayonFlou: flou ? rayonFlou : 0,
    grain: grain,
    dureeImageS: dureeImageS,
  );
}

/// Paramètres pour simuler [choisie] sur une photo prise avec [reel] ;
/// chaque image du viseur dure [dureeImageS] secondes.
ParametresSimulation parametresSimulation(
  ReglagesPhoto reel,
  Exposition choisie, {
  double dureeImageS = dureeImageFluxS,
}) {
  final depart = reel.versExposition();
  final vitesseReelle = depart.vitesse;
  return ParametresSimulation(
    ecartEnTiers: reel.ecartEnTiers(choisie),
    images: nombreImagesRafale(
      choisie.vitesse,
      vitesseReelle,
      dureeImageS: dureeImageS,
    ),
    rafalePlafonnee:
        _imagesRafale(choisie.vitesse, vitesseReelle, dureeImageS) >
        nombreImagesMax,
    dureeImageS: dureeImageS,
    vitesseNonSimulable: !estSimulable(choisie.vitesse, vitesseReelle),
    rayonFlou: rayonFlou(choisie.ouverture),
    // Rien au cran de la photo ou en dessous : l'arrondi de l'ISO réel à
    // la table (ISO 250 → 251,98) n'ajoute pas de grain.
    grain: choisie.iso <= depart.iso
        ? 0
        : grainMax * intensiteGrain(choisie.iso, reel.iso),
  );
}

/// Légende de partage : « f/8 · 1/125 · ISO 100 », puis le filtre ND s'il y
/// en a (« · ND8 »), « (simulation) » si [simulation], et [signatureLegende]
/// à la ligne. Les fractions de seconde s'écrivent sans unité ; une durée
/// d'au moins 0,3 s garde son « s » (« 8 s »).
String legendePartage(Exposition exposition, {bool simulation = false}) {
  final vitesse = exposition.vitesse;
  final reglages = [
    libelleOuverture(exposition.ouverture),
    libelleVitesse(vitesse, court: vitesses[vitesse].contains('/')),
    libelleIso(exposition.iso),
    if (exposition.filtreNd > 0) libelleFiltreNd(exposition.filtreNd),
  ].join(' · ');
  final suffixe = simulation ? ' (simulation)' : '';
  return '$reglages$suffixe\n$signatureLegende';
}

/// Légende d'une photo partagée : les réglages réels (index les plus
/// proches) si aucun effet n'est simulé, sinon les réglages choisis suivis
/// de « (simulation) ». [effets] : ceux réellement appliqués, s'ils sont
/// connus ([ParametresSimulation.effetsAppliques]).
String legendePhoto(
  ReglagesPhoto reel,
  Exposition choisie, {
  ParametresSimulation? effets,
}) {
  if ((effets ?? parametresSimulation(reel, choisie)).neutre) {
    return legendePartage(reel.versExposition());
  }
  return legendePartage(choisie, simulation: true);
}

/// Outil (ou fiche) d'où viennent les réglages de départ de la simulation.
enum OrigineReglages { calculateur, profondeur, fiche }

/// Résultat du détourage du sujet, pour le flou de l'arrière-plan.
enum EtatDetourage {
  /// Un sujet a été détouré : le flou est simulé.
  sujet,

  /// Aucun sujet au premier plan : pas de flou simulé.
  aucunSujet,

  /// Module de détourage pas encore téléchargé (téléchargement unique par
  /// les services Google Play) : seulement si l'erreur de ML Kit le dit.
  indisponible,

  /// Autre échec du détourage (photo illisible, ML Kit en erreur…).
  echec,
}

/// Début du message de ML Kit tant que son module de détourage n'est pas
/// téléchargé.
const String attenteModuleDetourage =
    'Waiting for the subject segmentation optional module';

/// État du détourage après l'erreur [erreur] : [EtatDetourage.indisponible]
/// si ML Kit attend son module, [EtatDetourage.echec] pour toute autre
/// erreur, dont le message ne doit pas parler du module.
EtatDetourage etatApresErreurDetourage(Object erreur) =>
    '$erreur'.contains(attenteModuleDetourage)
    ? EtatDetourage.indisponible
    : EtatDetourage.echec;

/// État de l'appareil photo de l'outil Prise de vue.
enum EtatPriseDeVue {
  /// Appareil libéré (écran masqué, appli en arrière-plan).
  fermee,

  /// Démarrage en cours, demande d'autorisation comprise.
  ouverture,

  /// Viseur affiché, prise de vue possible.
  prete,

  /// L'utilisateur a refusé l'accès à l'appareil photo.
  refusee,

  /// Aucun appareil photo sur ce téléphone.
  aucuneCamera,

  /// Échec du démarrage.
  erreur,
}

/// Issue d'un enregistrement dans la galerie.
enum ResultatEnregistrement { enregistre, ancienAndroid, echec }
