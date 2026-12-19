// Textes de l'outil Exposition (fonctions pures, sans import Flutter,
// testées). Les libellés des réglages et de l'écart sont dans
// `calcul/exposition.dart`.

import '../../calcul/exposition.dart';
import '../../commun/format_nombres.dart';

/// Nom d'un réglage : « Ouverture », « Vitesse », « ISO ».
String nomReglage(Reglage r) => switch (r) {
  Reglage.ouverture => 'Ouverture',
  Reglage.vitesse => 'Vitesse',
  Reglage.iso => 'ISO',
};

/// Libellé de la valeur [index] du réglage [r] : « f/8 », « 1/125 s »,
/// « ISO 1 600 ».
String libelleReglage(Reglage r, int index) => switch (r) {
  Reglage.ouverture => libelleOuverture(index),
  Reglage.vitesse => libelleVitesse(index),
  Reglage.iso => libelleIso(index),
};

/// Écart signé : « +1 IL », « −2/3 IL », « 0 IL ».
String ecartIL(int tiers) => switch (tiers.sign) {
  1 => '+${quantiteIL(tiers)}',
  -1 => '$signeMoins${quantiteIL(tiers)}',
  _ => quantiteIL(0),
};

// ── Légendes de la vignette ────────────────────────────────────────────────

/// Index de f/2.8 et de f/8 dans la table des ouvertures.
const int _ouvertureFaible = 6, _ouvertureMoyenne = 15;

/// Index d'ISO 400 et d'ISO 3 200 dans la table des ISO.
const int _isoFaible = 6, _isoVisible = 15;

/// Profondeur de champ : « faible » jusqu'à f/2.8, « moyenne » jusqu'à
/// f/8, « grande » au-delà.
String legendeProfondeur(int ouverture) {
  if (ouverture <= _ouvertureFaible) return 'faible';
  if (ouverture <= _ouvertureMoyenne) return 'moyenne';
  return 'grande';
}

/// Mouvement du sujet : « figé » jusqu'à 1/500, « léger flou » jusqu'à la
/// moitié de la traînée, « filé » au-delà.
String legendeMouvement(int vitesse) {
  final t = intensiteFileVignette(vitesse);
  if (t == 0) return 'figé';
  if (t <= 0.5) return 'léger flou';
  return 'filé';
}

/// Grain : « faible » jusqu'à ISO 400, « visible » jusqu'à ISO 3 200,
/// « fort » au-delà.
String legendeGrain(int iso) {
  if (iso <= _isoFaible) return 'faible';
  if (iso <= _isoVisible) return 'visible';
  return 'fort';
}

// ── Mode du reflex équivalent ──────────────────────────────────────────────

/// « ≈ mode A / Av (priorité ouverture) »… ; sans mode déterminé (aucun
/// réglage encore modifié), rappelle les trois possibilités.
String libelleModeReflex(ModeReflex? mode) => switch (mode) {
  ModeReflex.prioriteOuverture =>
    '≈${espaceInsecable}mode A / Av (priorité ouverture)',
  ModeReflex.prioriteVitesse =>
    '≈${espaceInsecable}mode S / Tv (priorité vitesse)',
  ModeReflex.manuelIsoAuto => '≈${espaceInsecable}mode M + ISO auto',
  ModeReflex.manuel => '≈${espaceInsecable}mode M (manuel)',
  null => '≈${espaceInsecable}mode A, S ou M selon le réglage modifié',
};

/// Aide sur le mode du reflex.
String aideModeReflex(ModeExposition mode) => switch (mode) {
  ModeExposition.libre =>
    'La jauge reproduit l’indicateur d’exposition du viseur.',
  ModeExposition.equivalence =>
    'L’exposition de départ joue le rôle de la mesure de lumière '
        'du reflex.',
};
