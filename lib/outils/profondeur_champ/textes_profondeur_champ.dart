// Textes de l'outil Profondeur de champ (fonctions pures, sans import
// Flutter, testées). Entrées en mm ; virgule décimale ; espace insécable
// entre le nombre et l'unité.

import '../../calcul/capteurs.dart';
import '../../calcul/profondeur_champ.dart';
import '../../commun/format_nombres.dart';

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

/// Distance : « 85 cm » sous 1 m, « 2,34 m », « 10,5 m », « 120 m »,
/// « ∞ ». Zéros inutiles retirés (« 3 m », « 2,5 m »).
String libelleDistance(double distanceMm) {
  if (distanceMm.isInfinite) return '∞';
  final cm = (distanceMm / 10).round();
  if (cm < 100) return '$cm${_ins}cm';
  final metres = distanceMm / 1000;
  final decimales = metres < 10 ? 2 : (metres < 100 ? 1 : 0);
  return '${formaterDecimal(metres, decimales: decimales)}${_ins}m';
}

/// « Net de 2,34 m à 4,19 m », « Net de 5,23 m à l'infini ».
String libelleZone(ZoneNettete z) => z.jusquALInfini
    ? 'Net de ${libelleDistance(z.procheMm)} à l’infini'
    : 'Net de ${libelleDistance(z.procheMm)} à '
          '${libelleDistance(z.lointaineMm)}';

/// Profondeur totale : « 1,85 m », « infinie ».
String libelleTotal(ZoneNettete z) =>
    z.jusquALInfini ? 'infinie' : libelleDistance(z.totaleMm);

/// Répartition autour du plan de mise au point :
/// « 66 cm devant · 1,19 m derrière » ; jusqu'à l'infini, seulement
/// « 5,23 m devant » (l'arrière infini est déjà dit par la profondeur).
String libelleRepartition(ZoneNettete z) => z.jusquALInfini
    ? '${libelleDistance(z.devantMm)} devant'
    : '${libelleDistance(z.devantMm)} devant · '
          '${libelleDistance(z.derriereMm)} derrière';

/// Aide sur l'hyperfocale.
const String aideHyperfocale =
    'Mise au point à l’hyperfocale, tout est net de la moitié de cette '
    'distance à l’infini$_ins: le réglage idéal en paysage.';
