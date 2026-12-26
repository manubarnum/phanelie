// Textes de l'outil Exposition (fonctions pures, sans import Flutter,
// testées). Les libellés de l'écart et du filtre ND sont dans
// `langues/textes_calcul.dart`.

import '../../calcul/exposition.dart';
import '../../commun/format_nombres.dart';
import '../../commun/typographie.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';

/// Nom d'un réglage : « Ouverture », « Vitesse », « ISO ».
String nomReglage(Textes t, Reglage r) => switch (r) {
  Reglage.ouverture => t.reglageOuverture,
  Reglage.vitesse => t.reglageVitesse,
  Reglage.iso => t.reglageIso,
};

/// Libellé de la valeur [index] du réglage [r] : « f/8 », « 1/125 s »,
/// « ISO 1 600 ».
String libelleReglage(Textes t, Reglage r, int index) => switch (r) {
  Reglage.ouverture => libelleOuverture(index),
  Reglage.vitesse => libelleVitesse(index, langue: t.langue),
  Reglage.iso => libelleIso(index, langue: t.langue),
};

/// Écart signé : « +1 IL », « −2/3 IL », « 0 IL ».
String ecartIL(Textes t, int tiers) => switch (tiers.sign) {
  1 => '+${quantiteIL(t, tiers)}',
  -1 => '$signeMoins${quantiteIL(t, tiers)}',
  _ => quantiteIL(t, 0),
};

// ── Légendes de la vignette ────────────────────────────────────────────────

/// Index de f/2.8 et de f/8 dans la table des ouvertures.
const int _ouvertureFaible = 6, _ouvertureMoyenne = 15;

/// Index d'ISO 400 et d'ISO 3 200 dans la table des ISO.
const int _isoFaible = 6, _isoVisible = 15;

/// Profondeur de champ : « faible » jusqu'à f/2.8, « moyenne » jusqu'à
/// f/8, « grande » au-delà.
String legendeProfondeur(Textes t, int ouverture) {
  if (ouverture <= _ouvertureFaible) return t.profondeurFaible;
  if (ouverture <= _ouvertureMoyenne) return t.profondeurMoyenne;
  return t.profondeurGrande;
}

/// Mouvement du sujet : « figé » jusqu'à 1/500, « léger flou » jusqu'à la
/// moitié de la traînée, « filé » au-delà.
String legendeMouvement(Textes t, int vitesse) {
  final trainee = intensiteFileVignette(vitesse);
  if (trainee == 0) return t.mouvementFige;
  if (trainee <= 0.5) return t.mouvementLegerFlou;
  return t.mouvementFile;
}

/// Grain : « faible » jusqu'à ISO 400, « visible » jusqu'à ISO 3 200,
/// « fort » au-delà.
String legendeGrain(Textes t, int iso) {
  if (iso <= _isoFaible) return t.grainFaible;
  if (iso <= _isoVisible) return t.grainVisible;
  return t.grainFort;
}

// ── Mode du reflex équivalent ──────────────────────────────────────────────

/// « ≈ mode A / Av (priorité ouverture) »… ; sans mode déterminé (aucun
/// réglage encore modifié), rappelle les trois possibilités.
String libelleModeReflex(Textes t, ModeReflex? mode) => switch (mode) {
  ModeReflex.prioriteOuverture => t.reflexPrioriteOuverture,
  ModeReflex.prioriteVitesse => t.reflexPrioriteVitesse,
  ModeReflex.manuelIsoAuto => t.reflexManuelIsoAuto,
  ModeReflex.manuel => t.reflexManuel,
  null => t.reflexIndetermine,
};

/// Aide sur le mode du reflex.
String aideModeReflex(Textes t, ModeExposition mode) => switch (mode) {
  ModeExposition.libre => t.reflexAideLibre,
  ModeExposition.equivalence => t.reflexAideEquivalence,
};

// ── Écran ──────────────────────────────────────────────────────────────────

String detailPas(Textes t, Pas pas) => switch (pas) {
  Pas.tiersIL => t.expoPasTiersDetail,
  Pas.unIL => t.expoPasEntierDetail,
};

/// Nom d'une pastille du filtre ND.
String nomChoixFiltreNd(Textes t, FiltreNd f) => switch (f) {
  FiltreNd.aucun => t.filtreAucun,
  FiltreNd.libre => t.filtreLibre,
  _ => f.name.toUpperCase(),
};

/// Message d'un changement de filtre : « Sans filtre → ND8 : −3 IL · donc
/// 1/125 → 1/15 : +3 IL ». Sans compensation (mode Libre), seulement la
/// première partie.
String messageFiltreNd(Textes t, Exposition avant, Exposition apres) {
  final effet = avant.filtreNd - apres.filtreNd; // filtre ↑ = − de lumière
  final debut = t.compensationChangement(
    avant: libelleFiltreNd(t, avant.filtreNd),
    apres: libelleFiltreNd(t, apres.filtreNd),
    effet: ecartIL(t, effet),
  );
  final suite = messageCompensation(t, avant, apres);
  return suite.isEmpty
      ? debut
      : t.compensationSuite(debut: debut, suite: suite);
}

/// « Référence : f/8 · 1/125 s · ISO 100 », filtre ND compris s'il y en a.
/// Typographiée : « f/8 » ne se coupe pas en fin de ligne.
String libelleReference(Textes t, Exposition r) {
  final valeurs = [
    for (final reglage in Reglage.values)
      libelleReglage(t, reglage, r.indexDe(reglage)),
    if (r.filtreNd > 0) libelleFiltreNd(t, r.filtreNd),
  ];
  return typographier(
    t.expoReference(reglages: valeurs.join(' · ')),
    langue: t.langue,
  );
}
