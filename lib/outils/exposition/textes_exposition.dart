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

// ── Écran ──────────────────────────────────────────────────────────────────

/// Consigne du mode Équivalence, avant le premier geste.
const String consigneEquivalence =
    'Verrouillez un réglage, puis modifiez-en un autre$espaceInsecable: le '
    'troisième compense, l’exposition reste la même.';

/// Option du pas et son détail.
const String libellePasTiers = 'Pas de 1/3${espaceInsecable}d’IL';
String detailPas(Pas pas) => switch (pas) {
  Pas.tiersIL => 'Réglages au tiers, comme sur la plupart des boîtiers',
  Pas.unIL =>
    'Réglages par IL entier (un «${espaceInsecable}diaph'
        '$espaceInsecable»)',
};

/// Nom d'un filtre ND d'après sa densité en tiers d'IL : « Sans filtre »,
/// « ND8 », « ND64 », « ND1000 », sinon « ND 5 IL ».
String libelleFiltreNd(int tiers) {
  if (tiers == 0) return 'Sans filtre';
  for (final f in FiltreNd.values) {
    if (f.tiers == tiers) return f.name.toUpperCase();
  }
  return 'ND$espaceInsecable${quantiteIL(tiers)}';
}

/// Nom d'une pastille du filtre ND.
String nomChoixFiltreNd(FiltreNd f) => switch (f) {
  FiltreNd.aucun => 'Aucun',
  FiltreNd.libre => 'Libre',
  _ => f.name.toUpperCase(),
};

/// Message d'un changement de filtre : « Sans filtre → ND8 : −3 IL · donc
/// 1/125 → 1/15 : +3 IL ». Sans compensation (mode Libre), seulement la
/// première partie.
String messageFiltreNd(Exposition avant, Exposition apres) {
  final effet = avant.filtreNd - apres.filtreNd; // filtre ↑ = − de lumière
  final debut =
      '${libelleFiltreNd(avant.filtreNd)} → ${libelleFiltreNd(apres.filtreNd)}'
      '$espaceInsecable: ${ecartIL(effet)}';
  final suite = messageCompensation(avant, apres);
  return suite.isEmpty ? debut : '$debut · donc $suite';
}

/// « Référence : f/8 · 1/125 s · ISO 100 », filtre ND compris s'il y en a.
String libelleReference(Exposition r) {
  final valeurs = [
    for (final reglage in Reglage.values)
      libelleReglage(reglage, r.indexDe(reglage)),
    if (r.filtreNd > 0) libelleFiltreNd(r.filtreNd),
  ];
  return 'Référence$espaceInsecable: ${valeurs.join(' · ')}';
}
