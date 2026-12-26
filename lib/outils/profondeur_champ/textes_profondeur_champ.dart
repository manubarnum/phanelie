// Textes de l'outil Profondeur de champ (fonctions pures, sans import
// Flutter, testées). Entrées en mm ; virgule décimale ; espace insécable
// entre le nombre et l'unité.

import 'dart:math' as math;

import '../../calcul/capteurs.dart';
import '../../calcul/exposition.dart' show libelleOuverture, ouvertures;
import '../../calcul/profondeur_champ.dart';
import '../../commun/format_nombres.dart';
import '../../commun/typographie.dart';
import '../../langues/langues.dart';

const _ins = espaceInsecable;

/// Focale réelle : « 50 mm », « 2,6 mm ».
String libelleFocale(Textes t, double focaleMm) =>
    t.focaleMm(focale: formaterDecimal(focaleMm, langue: t.langue));

/// Focale équivalente plein format : « ≈ 75 mm éq. » ; `null` en plein
/// format, où elle ne dit rien de plus.
String? libelleEquivalent(Textes t, double focaleMm, Capteur c) =>
    c.id == CapteurId.pleinFormat
    ? null
    : t.focaleEquivalente(focale: '${focaleEquivalente(focaleMm, c).round()}');

/// Distance : « 85 cm » sous 1 m, puis en mètres à deux décimales au plus
/// (« 2,34 m », « 10,47 m »), au mètre près dès 100 m (« 120 m »,
/// « 8 486 m »), « ∞ ». Zéros inutiles retirés (« 3 m », « 2,5 m »).
String libelleDistance(Textes t, double distanceMm) {
  if (distanceMm.isInfinite) return '∞';
  final cm = (distanceMm / 10).round();
  if (cm < 100) return '$cm${_ins}cm';
  // Arrondie à 100 cm, une distance de 995 à 999 mm s'affiche « 1 m » (et
  // non « 0,99 m », 0,995 étant stocké 0,99499…).
  final m = math.max(distanceMm, 1000) / 1000;
  return '${formaterDecimal(m, decimales: m >= 100 ? 0 : 2, langue: t.langue)}${_ins}m';
}

/// Longueur de zone nette, plus précise que [libelleDistance] pour les
/// petites valeurs : « 4,75 mm » sous 1 cm, « 1,4 cm » sous 10 cm, puis
/// comme [libelleDistance] (« 66 cm », « 1,85 m », « ∞ »).
String libelleLongueur(Textes t, double mm) {
  if (mm.isInfinite) return '∞';
  String nombre(double v, int decimales) =>
      formaterDecimal(v, decimales: decimales, langue: t.langue);
  if (mm < 10) return '${nombre(mm, 2)}${_ins}mm';
  if (mm < 100) return '${nombre(mm / 10, 1)}${_ins}cm';
  return libelleDistance(t, mm);
}

/// « Net de 2,34 m à 4,19 m », « Net de 5,23 m à l'infini ». Sous 10 cm,
/// les deux limites s'afficheraient pareil : « Net sur 4,75 mm autour de
/// 40 cm ».
String libelleZone(Textes t, ZoneNettete z) {
  if (z.jusquALInfini) {
    return t.netALInfini(proche: libelleDistance(t, z.procheMm));
  }
  if (z.totaleMm < 100) {
    return t.netAutour(
      longueur: libelleLongueur(t, z.totaleMm),
      distance: libelleDistance(t, z.procheMm + z.devantMm),
    );
  }
  return t.netEntre(
    proche: libelleDistance(t, z.procheMm),
    lointaine: libelleDistance(t, z.lointaineMm),
  );
}

/// Profondeur totale : « 1,85 m », « 4,75 mm », « infinie ».
String libelleTotal(Textes t, ZoneNettete z) =>
    z.jusquALInfini ? t.profondeurInfinie : libelleLongueur(t, z.totaleMm);

/// Répartition autour du plan de mise au point :
/// « 66 cm devant · 1,19 m derrière » ; jusqu'à l'infini, seulement
/// « 5,23 m devant » (l'arrière infini est déjà dit par la profondeur).
String libelleRepartition(Textes t, ZoneNettete z) => z.jusquALInfini
    ? t.profondeurDevant(devant: libelleLongueur(t, z.devantMm))
    : t.profondeurRepartition(
        devant: libelleLongueur(t, z.devantMm),
        derriere: libelleLongueur(t, z.derriereMm),
      );

/// « Hyperfocale : 10,47 m ».
String libelleHyperfocale(Textes t, double hyperfocaleMm) =>
    t.hyperfocaleDistance(distance: libelleDistance(t, hyperfocaleMm));

/// « Profondeur de champ : 1,85 m · 66 cm devant · 1,19 m derrière ».
String libelleProfondeur(Textes t, ZoneNettete z) => t.profondeurComplete(
  profondeur: libelleTotal(t, z),
  repartition: libelleRepartition(t, z),
);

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
String libellePerteLumiere(Textes t, double il) =>
    t.macroPerteLumiere(quantite: formaterDecimal(il, langue: t.langue));

/// Résultats du mode macro.
String libelleProfondeurMacro(Textes t, double mm) =>
    t.macroProfondeur(profondeur: libelleLongueur(t, mm));

/// « Ouverture effective : f/16 », typographiée : « f/16 » ne se coupe pas
/// en fin de ligne.
String libelleOuvertureEffectiveComplete(Textes t, double n) => typographier(
  t.macroOuvertureEffective(ouverture: libelleOuvertureEffective(n)),
  langue: t.langue,
);
