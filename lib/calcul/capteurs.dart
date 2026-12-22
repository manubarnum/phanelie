// Outil 3 — Capteurs et focales. Table unique des capteurs, partagée avec
// l'outil 2 (cercle de confusion = 0,030 mm ÷ coefficient).
//
// Deux mesures du capteur, à ne pas mélanger :
// - le coefficient NOMINAL (annoncé par les fabricants) sert à la focale
//   équivalente, à l'ouverture équivalente et au cercle de confusion ;
// - les DIMENSIONS réelles (mm) servent aux angles de champ et aux dessins.
// Conséquence : un 50 mm APS-C (31,5°) n'a pas exactement l'angle d'un
// 75 mm plein format (32,2°).
//
// Unités : longueurs en mm, angles en degrés, ouvertures en index de tiers
// d'IL (table `ouvertures` de exposition.dart ; index ↑ = diaphragme plus
// fermé).

import 'dart:math';

import 'exposition.dart' show ouvertures;

/// Identifiants fixes des capteurs de la table unique.
enum CapteurId {
  pleinFormat,
  apscNikon,
  apscCanon,
  micro43,
  unPouce,
  smartphone,
}

/// Une ligne de la table des capteurs.
class Capteur {
  /// Crée une ligne de la table.
  const Capteur({
    required this.id,
    required this.nom,
    required this.largeurMm,
    required this.hauteurMm,
    required this.coefficient,
  });

  /// Identifiant fixe.
  final CapteurId id;

  /// Nom affiché.
  final String nom;

  /// Largeur réelle du capteur, en mm (angles et dessins).
  final double largeurMm;

  /// Hauteur réelle du capteur, en mm (angles et dessins).
  final double hauteurMm;

  /// Coefficient nominal de conversion (×1 ; ×1,5 ; ×1,6 ; ×2 ; ×2,7 ; ×5,4).
  final double coefficient;

  /// Diagonale réelle du capteur, en mm : √(largeur² + hauteur²).
  double get diagonaleMm => sqrt(largeurMm * largeurMm + hauteurMm * hauteurMm);
}

/// La table unique des capteurs, dans l'ordre d'affichage
/// (coefficients croissants).
const List<Capteur> capteurs = [
  Capteur(
    id: CapteurId.pleinFormat,
    nom: 'Plein format',
    largeurMm: 36,
    hauteurMm: 24,
    coefficient: 1,
  ),
  Capteur(
    id: CapteurId.apscNikon,
    nom: 'APS-C Nikon, Sony, Fuji',
    largeurMm: 23.5,
    hauteurMm: 15.6,
    coefficient: 1.5,
  ),
  Capteur(
    id: CapteurId.apscCanon,
    nom: 'APS-C Canon',
    largeurMm: 22.3,
    hauteurMm: 14.9,
    coefficient: 1.6,
  ),
  Capteur(
    id: CapteurId.micro43,
    nom: 'Micro 4/3',
    largeurMm: 17.3,
    hauteurMm: 13,
    coefficient: 2,
  ),
  Capteur(
    id: CapteurId.unPouce,
    nom: '1 pouce',
    largeurMm: 13.2,
    hauteurMm: 8.8,
    coefficient: 2.7,
  ),
  Capteur(
    id: CapteurId.smartphone,
    nom: 'Smartphone type 1/2″',
    largeurMm: 6.4,
    hauteurMm: 4.8,
    coefficient: 5.4,
  ),
];

/// Renvoie la ligne de la table correspondant à [id].
Capteur capteurParId(CapteurId id) => capteurs.firstWhere((c) => c.id == id);

/// Un module photo du smartphone type (capteur [CapteurId.smartphone]).
class ModuleTelephone {
  /// Crée un module.
  const ModuleTelephone({required this.focaleMm, required this.focaleEqMm});

  /// Focale réelle, en mm.
  final double focaleMm;

  /// Focale équivalente plein format affichée, en mm (arrondie).
  final double focaleEqMm;
}

/// Les trois modules du smartphone type : 2,6 mm (≈ 14 mm éq.),
/// 4,8 mm (≈ 26 mm éq.), 13 mm (≈ 70 mm éq.).
const List<ModuleTelephone> modulesTelephone = [
  ModuleTelephone(focaleMm: 2.6, focaleEqMm: 14),
  ModuleTelephone(focaleMm: 4.8, focaleEqMm: 26),
  ModuleTelephone(focaleMm: 13, focaleEqMm: 70),
];

/// Cercle de confusion du plein format, en mm.
const double cercleConfusionPleinFormatMm = 0.030;

/// Produit (ouverture affichée × coefficient) au-delà duquel l'ouverture
/// équivalente sort de la table : 23,5, milieu entre f/22 et f/25.
const double _produitOuvertureMax = 23.5;

/// Marge de comparaison des flottants (égalités de distance, butée).
const double _epsilon = 1e-9;

/// Diagonale du plein format 36 × 24, en mm (≈ 43,267).
final double _diagonalePleinFormatMm = sqrt(36.0 * 36.0 + 24.0 * 24.0);

/// Focale équivalente plein format, en mm : [focaleMm] × coefficient nominal.
///
/// Exemple : 50 mm sur APS-C (×1,5) → 75 mm.
/// Lève une [ArgumentError] si [focaleMm] n'est pas strictement positive.
double focaleEquivalente(double focaleMm, Capteur capteur) {
  _verifierPositif(focaleMm, 'focaleMm');
  return focaleMm * capteur.coefficient;
}

/// Angles de champ d'un couple focale / capteur, en degrés.
class AngleDeChamp {
  /// Crée un triplet d'angles.
  const AngleDeChamp({
    required this.diagonalDeg,
    required this.horizontalDeg,
    required this.verticalDeg,
  });

  /// Angle sur la diagonale du capteur, en degrés.
  final double diagonalDeg;

  /// Angle sur la largeur du capteur, en degrés.
  final double horizontalDeg;

  /// Angle sur la hauteur du capteur, en degrés.
  final double verticalDeg;
}

/// Angles de champ (mise au point à l'infini) : 2·atan(d ÷ 2f), où d est
/// une dimension RÉELLE du capteur (diagonale, largeur, hauteur).
///
/// Exemple : 50 mm en plein format → ≈ 46,8° en diagonale.
/// Lève une [ArgumentError] si [focaleMm] n'est pas strictement positive.
AngleDeChamp angleDeChamp(double focaleMm, Capteur capteur) {
  _verifierPositif(focaleMm, 'focaleMm');
  double angleDeg(double dimensionMm) =>
      2 * atan(dimensionMm / (2 * focaleMm)) * 180 / pi;
  return AngleDeChamp(
    diagonalDeg: angleDeg(capteur.diagonaleMm),
    horizontalDeg: angleDeg(capteur.largeurMm),
    verticalDeg: angleDeg(capteur.hauteurMm),
  );
}

/// Ouverture équivalente plein format (même flou d'arrière-plan), en index
/// de tiers d'IL.
///
/// Règle : valeur AFFICHÉE de la table × coefficient nominal, ramenée à la
/// valeur de table la plus proche (écart linéaire). Ce n'est ni N exact ni
/// une addition d'index : f/2.8 × 2 → f/5.6 ; f/2.8 × 1,5 = 4,2 → f/4.
/// - Égalité de distance (f/9 × 1,5 = 13,5, entre f/13 et f/14) : index le
///   plus grand (diaphragme le plus fermé).
/// - Butée : renvoie `null` si le produit dépasse 23,5 (f/16 × 2 = f/32) ;
///   l'écran affiche alors « une ouverture plus fermée que f/22 ».
///
/// Lève une [ArgumentError] si [ouverture] sort de la table.
int? ouvertureEquivalente(int ouverture, Capteur capteur) {
  if (ouverture < 0 || ouverture >= ouvertures.length) {
    throw ArgumentError.value(ouverture, 'ouverture', 'index hors de la table');
  }
  final produit = ouvertures[ouverture] * capteur.coefficient;
  if (produit > _produitOuvertureMax + _epsilon) return null;

  var meilleurIndex = 0;
  var meilleurEcart = double.infinity;
  for (var i = 0; i < ouvertures.length; i++) {
    final ecart = (ouvertures[i] - produit).abs();
    // « <= » avec marge : à égalité, l'index le plus grand l'emporte.
    if (ecart <= meilleurEcart + _epsilon) {
      meilleurIndex = i;
      meilleurEcart = ecart;
    }
  }
  return meilleurIndex;
}

/// Cercle de confusion, en mm : 0,030 ÷ [coefficient] (nominal).
///
/// 0,030 en plein format, 0,020 en APS-C (×1,5), 0,015 en Micro 4/3.
/// Lève une [ArgumentError] si [coefficient] n'est pas strictement positif.
double cercleConfusionMm(double coefficient) {
  _verifierPositif(coefficient, 'coefficient');
  return cercleConfusionPleinFormatMm / coefficient;
}

/// Coefficient RÉEL calculé sur les dimensions : diagonale du 36 × 24
/// ÷ diagonale du capteur. Sert à la carte « Votre téléphone ».
///
/// Exemple : 6,4 × 4,8 mm → ≈ 5,408.
/// Lève une [ArgumentError] si une dimension n'est pas strictement positive.
double coefficientDepuisDimensions(double largeurMm, double hauteurMm) {
  _verifierPositif(largeurMm, 'largeurMm');
  _verifierPositif(hauteurMm, 'hauteurMm');
  return _diagonalePleinFormatMm /
      sqrt(largeurMm * largeurMm + hauteurMm * hauteurMm);
}

/// Cadre de [capteur] centré dans celui de [reference], en fractions
/// (0 à 1) de la largeur et de la hauteur de la référence.
///
/// Origine en haut à gauche : `left` et `top` = marges, `width` et `height`
/// = taille relative. Sert au dessin des capteurs à l'échelle et au cadrage
/// sur une photo. Si [capteur] est plus grand que [reference], les marges
/// sont négatives et la taille dépasse 1.
Rectangle<double> cadreRelatif(Capteur capteur, Capteur reference) {
  final largeur = capteur.largeurMm / reference.largeurMm;
  final hauteur = capteur.hauteurMm / reference.hauteurMm;
  return Rectangle<double>(
    (1 - largeur) / 2,
    (1 - hauteur) / 2,
    largeur,
    hauteur,
  );
}

/// Focales réelles du curseur de l'outil Capteurs (boîtiers), en mm, de 8 à
/// 600 mm : du fish-eye APS-C au super-téléobjectif.
const List<double> focalesCapteursMm = [
  8, 10, 12, 14, 16, 18, 20, 24, 25, 28, 35, 40, 50, 55, //
  70, 75, 85, 100, 105, 135, 150, 200, 250, 300, 400, 500, 600,
];

/// Crans de focale de l'outil Capteurs pour [capteur] : les trois modules
/// du smartphone type, sinon [focalesCapteursMm].
List<double> focalesCapteurs(Capteur capteur) =>
    capteur.id == CapteurId.smartphone
    ? [for (final m in modulesTelephone) m.focaleMm]
    : focalesCapteursMm;

/// Focale de départ de l'outil Capteurs : 50 mm, ou le module principal
/// (4,8 mm) du smartphone.
double focaleDeDepartCapteurs(Capteur capteur) =>
    capteur.id == CapteurId.smartphone ? modulesTelephone[1].focaleMm : 50;

/// Champ de [capteur] derrière la focale réelle [focaleMm], en part de celui
/// du plein format derrière [focaleReferenceMm] : (largeur, hauteur).
/// Au-delà de 1, le champ est plus large que la référence.
(double, double) champRelatif(
  double focaleMm,
  Capteur capteur, {
  required double focaleReferenceMm,
}) {
  _verifierPositif(focaleMm, 'focaleMm');
  _verifierPositif(focaleReferenceMm, 'focaleReferenceMm');
  final k = focaleReferenceMm / focaleMm;
  return (capteur.largeurMm / 36 * k, capteur.hauteurMm / 24 * k);
}

/// Lève une [ArgumentError] si [valeur] n'est pas un nombre fini > 0.
void _verifierPositif(double valeur, String nom) {
  if (!(valeur > 0) || valeur.isInfinite) {
    throw ArgumentError.value(valeur, nom, 'doit être strictement positif');
  }
}
