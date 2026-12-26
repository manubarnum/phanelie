// Textes de l'outil Profondeur de champ (fonctions pures, sans import
// Flutter, testées). Entrées en mm ; virgule décimale ; espace insécable
// entre le nombre et l'unité.

import 'dart:math' as math;

import '../../calcul/capteurs.dart';
import '../../calcul/exposition.dart' show libelleOuverture, ouvertures;
import '../../calcul/profondeur_champ.dart';
import '../../commun/format_nombres.dart';
import '../../commun/typographie.dart';

const _ins = espaceInsecable;

/// Focale réelle : « 50 mm », « 2,6 mm ».
String libelleFocale(double focaleMm) =>
    '${formaterDecimal(focaleMm)}${_ins}mm';

/// Focale équivalente plein format : « ≈ 75 mm éq. » ; `null` en plein
/// format, où elle ne dit rien de plus.
String? libelleEquivalent(double focaleMm, Capteur c) =>
    c.id == CapteurId.pleinFormat
    ? null
    : '≈$_ins${focaleEquivalente(focaleMm, c).round()}${_ins}mm éq.';

/// Distance : « 85 cm » sous 1 m, puis en mètres à deux décimales au plus
/// (« 2,34 m », « 10,47 m »), au mètre près dès 100 m (« 120 m »,
/// « 8 486 m »), « ∞ ». Zéros inutiles retirés (« 3 m », « 2,5 m »).
String libelleDistance(double distanceMm) {
  if (distanceMm.isInfinite) return '∞';
  final cm = (distanceMm / 10).round();
  if (cm < 100) return '$cm${_ins}cm';
  // Arrondie à 100 cm, une distance de 995 à 999 mm s'affiche « 1 m » (et
  // non « 0,99 m », 0,995 étant stocké 0,99499…).
  final m = math.max(distanceMm, 1000) / 1000;
  return '${formaterDecimal(m, decimales: m >= 100 ? 0 : 2)}${_ins}m';
}

/// Longueur de zone nette, plus précise que [libelleDistance] pour les
/// petites valeurs : « 4,75 mm » sous 1 cm, « 1,4 cm » sous 10 cm, puis
/// comme [libelleDistance] (« 66 cm », « 1,85 m », « ∞ »).
String libelleLongueur(double mm) {
  if (mm.isInfinite) return '∞';
  if (mm < 10) return '${formaterDecimal(mm, decimales: 2)}${_ins}mm';
  if (mm < 100) return '${formaterDecimal(mm / 10, decimales: 1)}${_ins}cm';
  return libelleDistance(mm);
}

/// « Net de 2,34 m à 4,19 m », « Net de 5,23 m à l'infini ». Sous 10 cm,
/// les deux limites s'afficheraient pareil : « Net sur 4,75 mm autour de
/// 40 cm ».
String libelleZone(ZoneNettete z) {
  if (z.jusquALInfini) {
    return 'Net de ${libelleDistance(z.procheMm)} à l’infini';
  }
  if (z.totaleMm < 100) {
    return 'Net sur ${libelleLongueur(z.totaleMm)} autour de '
        '${libelleDistance(z.procheMm + z.devantMm)}';
  }
  return 'Net de ${libelleDistance(z.procheMm)} à '
      '${libelleDistance(z.lointaineMm)}';
}

/// Profondeur totale : « 1,85 m », « 4,75 mm », « infinie ».
String libelleTotal(ZoneNettete z) =>
    z.jusquALInfini ? 'infinie' : libelleLongueur(z.totaleMm);

/// Répartition autour du plan de mise au point :
/// « 66 cm devant · 1,19 m derrière » ; jusqu'à l'infini, seulement
/// « 5,23 m devant » (l'arrière infini est déjà dit par la profondeur).
String libelleRepartition(ZoneNettete z) => z.jusquALInfini
    ? '${libelleLongueur(z.devantMm)} devant'
    : '${libelleLongueur(z.devantMm)} devant · '
          '${libelleLongueur(z.derriereMm)} derrière';

/// Aide sur l'hyperfocale. « Paraît net » : le cercle de confusion vaut
/// pour un tirage vu à distance normale, pas pour l'image à 100 %.
const String aideHyperfocale =
    'Avec la mise au point à l’hyperfocale, tout paraît net de la moitié de '
    'cette distance à l’infini$_ins: un bon réglage de départ en paysage.';

/// « Hyperfocale : 10,47 m ».
String libelleHyperfocale(double hyperfocaleMm) =>
    'Hyperfocale$_ins: ${libelleDistance(hyperfocaleMm)}';

/// « Profondeur de champ : 1,85 m · 66 cm devant · 1,19 m derrière ».
String libelleProfondeur(ZoneNettete z) =>
    'Profondeur de champ$_ins: ${libelleTotal(z)} · ${libelleRepartition(z)}';

const String libelleYFaireLePoint = 'Y faire le point';

/// État affiché à la place du bouton quand la mise au point est à
/// l'hyperfocale (ou qu'elle ne peut pas l'atteindre) : la zone nette va
/// jusqu'à l'infini.
const String libelleNetJusquALInfini = 'Net jusqu’à l’infini';

/// Grossissement en rapport : « 1:10 », « 1:2 », « 1:1 ».
String libelleGrossissement(double m) => '1:${(1 / m).round()}';

/// Ouverture effective en macro : la valeur de la table la plus proche
/// (« f/16 », « f/13 ») ; au-delà de f/22, le nombre arrondi (« f/45 »).
String libelleOuvertureEffective(double n) {
  if (n > _ouvertureEffectiveMax) return 'f/${n.round()}';
  return libelleOuverture(indexCranLePlusProche(n, ouvertures));
}

/// Au-delà, l'ouverture effective sort de la table (f/22, à mi-chemin de
/// f/25 en tiers d'IL).
const double _ouvertureEffectiveMax = 23.5;

/// « Perte de lumière : ≈ 2 IL », « ≈ 1,2 IL ». Approchée : la formule
/// suppose un objectif symétrique.
String libellePerteLumiere(double il) =>
    'Perte de lumière$_ins: ≈$_ins${formaterDecimal(il)}${_ins}IL';

/// Résultats du mode macro.
String libelleProfondeurMacro(double mm) =>
    'Profondeur de champ$_ins: ${libelleLongueur(mm)}';

/// « Ouverture effective : f/16 », typographiée : « f/16 » ne se coupe pas
/// en fin de ligne.
String libelleOuvertureEffectiveComplete(double n) =>
    typographier('Ouverture effective$_ins: ${libelleOuvertureEffective(n)}');

const String aideMacro =
    'En macro, la profondeur de champ ne dépend presque plus de la '
    'focale$_ins: seulement de l’ouverture et du grossissement. À '
    'grossissement égal, le cadre est plus serré sur un petit capteur, et la '
    'profondeur de champ plus faible. Le tirage de l’objectif assombrit aussi '
    'l’image. La mesure de l’appareil en tient '
    'compte$_ins: à compenser soi-même seulement avec un flash ou une cellule '
    'à main.';
