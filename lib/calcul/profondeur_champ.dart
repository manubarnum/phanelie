// Outil 2 — Profondeur de champ. Dart pur : aucun import Flutter.
//
// Conventions :
// - toutes les longueurs sont en millimètres, sauf [distancesMiseAuPointM]
//   (crans du curseur, en mètres : multiplier par 1 000 avant de calculer) ;
// - `n` est le nombre d'ouverture EXACT (√2 par IL), obtenu par
//   `nombreOuvertureExact(index)` de `exposition.dart` à partir de l'index en
//   tiers d'IL ; ne jamais le lire dans le libellé (« f/5.6 » vaut 5,657) ;
// - `cercleMm` est le cercle de confusion, obtenu par
//   `cercleConfusionMm(capteur.coefficient)` de `capteurs.dart`
//   (0,030 mm ÷ coefficient) ;
// - le grossissement `m` est le rapport image / sujet : 1:1 → 1 ; 1:10 → 0,1 ;
// - une limite lointaine infinie vaut `double.infinity`.

import 'dart:math' as math;

import 'capteurs.dart';

/// Focales proposées pour les capteurs à objectif interchangeable, en mm.
const List<double> focalesMm = [
  14, 16, 18, 20, 24, 28, 35, 40, 50, 55, 70, //
  85, 100, 105, 135, 150, 200, 300, 400, 500, 600,
];

/// Crans du curseur de mise au point, en **mètres**, de 0,25 à 100 m.
const List<double> distancesMiseAuPointM = [
  0.25, 0.3, 0.35, 0.4, 0.5, 0.6, 0.7, 0.8, 1, 1.2, 1.5, 2, //
  2.5, 3, 4, 5, 7, 10, 15, 20, 30, 50, 100,
];

/// Crans du mode macro : grossissements de 1:10 à 1:1 (rapport image / sujet).
const List<double> grossissements = [0.1, 0.125, 0.2, 0.25, 1 / 3, 0.5, 1];

/// Distance hyperfocale, en mm : H = f² / (N·c) + f.
///
/// [focaleMm] : focale réelle (pas l'équivalent plein format) ; [n] : nombre
/// d'ouverture exact ; [cercleMm] : cercle de confusion.
/// Lève une [ArgumentError] si l'un des paramètres n'est pas strictement
/// positif.
double hyperfocaleMm(double focaleMm, double n, double cercleMm) {
  if (!(focaleMm > 0) || !(n > 0) || !(cercleMm > 0)) {
    throw ArgumentError(
      'focale, ouverture et cercle de confusion doivent être > 0',
    );
  }
  return focaleMm * focaleMm / (n * cercleMm) + focaleMm;
}

/// Zone de netteté autour de la distance de mise au point (tout en mm,
/// distances comptées depuis l'appareil).
class ZoneNettete {
  /// Limite proche de la zone nette.
  final double procheMm;

  /// Limite lointaine ; `double.infinity` dès que la mise au point atteint
  /// l'hyperfocale.
  final double lointaineMm;

  /// Profondeur totale = lointaine − proche (peut être infinie).
  final double totaleMm;

  /// Part de la zone nette devant le sujet = distance − proche (≥ 0).
  final double devantMm;

  /// Part de la zone nette derrière le sujet = lointaine − distance
  /// (≥ 0, peut être infinie).
  final double derriereMm;

  const ZoneNettete({
    required this.procheMm,
    required this.lointaineMm,
    required this.totaleMm,
    required this.devantMm,
    required this.derriereMm,
  });

  /// Vrai si la zone nette s'étend jusqu'à l'infini.
  bool get jusquALInfini => lointaineMm == double.infinity;
}

/// Zone de netteté (optique mince) pour une mise au point à [distanceMm] :
/// - limite proche = s(H − f) / (H + s − 2f) ;
/// - limite lointaine = s(H − f) / (H − s), infinie dès que s ≥ H.
///
/// Lève une [ArgumentError] si [distanceMm] est inférieure à [focaleMm],
/// n'est pas finie, ou si un paramètre n'est pas strictement positif.
ZoneNettete zoneNettete(
  double focaleMm,
  double n,
  double cercleMm,
  double distanceMm,
) {
  final h = hyperfocaleMm(focaleMm, n, cercleMm);
  if (!distanceMm.isFinite || !(distanceMm >= focaleMm)) {
    throw ArgumentError.value(
      distanceMm,
      'distanceMm',
      'la distance de mise au point doit être finie et ≥ la focale',
    );
  }
  final numerateur = distanceMm * (h - focaleMm);
  final proche = numerateur / (h + distanceMm - 2 * focaleMm);
  // Tester s ≥ H AVANT de diviser (dénominateur nul ou négatif).
  final lointaine = distanceMm >= h
      ? double.infinity
      : numerateur / (h - distanceMm);
  return ZoneNettete(
    procheMm: proche,
    lointaineMm: lointaine,
    totaleMm: lointaine - proche,
    devantMm: distanceMm - proche,
    derriereMm: lointaine - distanceMm,
  );
}

/// Distance minimale de mise au point de l'outil, en mm :
/// 8 × focale, avec un minimum de 250 mm (25 cm).
double distanceMinimaleMm(double focaleMm) => math.max(8 * focaleMm, 250.0);

/// Focales réelles proposées pour le capteur [c], en mm : les trois modules
/// du smartphone, sinon [focalesMm].
List<double> focalesPour(Capteur c) {
  if (c.id == CapteurId.smartphone) {
    return [for (final module in modulesTelephone) module.focaleMm];
  }
  return focalesMm;
}

/// Index du cran de [crans] le plus proche de [valeur], l'écart étant mesuré
/// en logarithme (échelles de focales et de distances). [valeur] et les crans
/// doivent être > 0 ; en cas d'égalité, le premier cran l'emporte.
///
/// Sert aussi à l'écran pour placer le curseur quand la distance est hors
/// cran (« Y faire le point », préréglage).
int indexCranLePlusProche(double valeur, List<double> crans) {
  if (crans.isEmpty || !(valeur > 0)) {
    throw ArgumentError('valeur > 0 et liste de crans non vide attendues');
  }
  var meilleur = 0;
  var ecartMin = double.infinity;
  for (var i = 0; i < crans.length; i++) {
    final ecart = (math.log(crans[i]) - math.log(valeur)).abs();
    if (ecart < ecartMin) {
      ecartMin = ecart;
      meilleur = i;
    }
  }
  return meilleur;
}

/// Cran de [distancesMiseAuPointM] suivant [distanceM] (plus loin), ou
/// `null` au bout de la table. Une distance hors cran (hyperfocale…) passe
/// au premier cran au-delà ; la tolérance relative de 1e-4 absorbe les
/// arrondis.
double? cranSuivant(double distanceM) {
  for (final d in distancesMiseAuPointM) {
    if (d > distanceM * 1.0001) return d;
  }
  return null;
}

/// Cran de [distancesMiseAuPointM] précédant [distanceM] (plus près), ou
/// `null` au bout de la table ou s'il est sous [minimumM] (distance minimale
/// de mise au point de la focale, en m).
double? cranPrecedent(double distanceM, {double minimumM = 0}) {
  for (final d in distancesMiseAuPointM.reversed) {
    if (d < distanceM * 0.9999) return d >= minimumM ? d : null;
  }
  return null;
}

/// Focale réelle (mm) qui donne sur le capteur [vers] le même cadrage que
/// [focaleMm] sur le capteur [de] : f × coefficient(de) / coefficient(vers),
/// ramenée au cran le plus proche (écart en log) de `focalesPour(vers)`.
double focalePourMemeCadrage(double focaleMm, Capteur de, Capteur vers) {
  final cible = focaleMm * de.coefficient / vers.coefficient;
  final crans = focalesPour(vers);
  return crans[indexCranLePlusProche(cible, crans)];
}

/// Profondeur de champ totale en macro, en mm : PdC ≈ 2·N·c·(1 + m) / m².
///
/// [n] : nombre d'ouverture exact affiché (pas l'ouverture effective) ;
/// [grossissement] : m > 0 (1 pour le rapport 1:1).
double profondeurChampMacroMm(double n, double cercleMm, double grossissement) {
  if (!(n > 0) || !(cercleMm > 0)) {
    throw ArgumentError('ouverture et cercle de confusion doivent être > 0');
  }
  _verifierGrossissement(grossissement);
  return 2 *
      n *
      cercleMm *
      (1 + grossissement) /
      (grossissement * grossissement);
}

/// Ouverture effective en macro : N·(1 + m). À 1:1, f/8 se comporte comme f/16.
double ouvertureEffective(double n, double grossissement) {
  _verifierGrossissement(grossissement);
  return n * (1 + grossissement);
}

/// Perte de lumière due au tirage en macro, en IL (valeur positive = lumière
/// perdue) : 2·log₂(1 + m). À 1:1 : 2 IL.
double perteLumiereIL(double grossissement) {
  _verifierGrossissement(grossissement);
  return 2 * math.log(1 + grossissement) / math.ln2;
}

void _verifierGrossissement(double grossissement) {
  if (!(grossissement > 0)) {
    throw ArgumentError.value(
      grossissement,
      'grossissement',
      'le grossissement doit être > 0',
    );
  }
}
