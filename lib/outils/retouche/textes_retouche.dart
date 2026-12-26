// Textes de l'outil Retouches élémentaires (Dart pur, sans import Flutter).

import '../../langues/langues.dart';

/// Les quatre pages de l'outil.
enum ModeRetouche { taches, degrade, pinceau, limites }

String nomMode(Textes t, ModeRetouche m) => switch (m) {
  ModeRetouche.taches => t.retTaches,
  ModeRetouche.degrade => t.retDegrade,
  ModeRetouche.pinceau => t.retPinceau,
  ModeRetouche.limites => t.retLimites,
};

String explicationMode(Textes t, ModeRetouche m) => switch (m) {
  ModeRetouche.taches => t.retTachesTexte,
  ModeRetouche.degrade => t.retDegradeTexte,
  ModeRetouche.pinceau => t.retPinceauTexte,
  ModeRetouche.limites => t.retTitreLimites,
};

/// Consigne du geste dans la zone, pour TalkBack.
String consigneZone(Textes t, ModeRetouche m) => switch (m) {
  ModeRetouche.taches => t.retConsigneTaches,
  ModeRetouche.degrade => t.retConsigneDegrade,
  ModeRetouche.pinceau => t.retConsignePinceau,
  ModeRetouche.limites => '',
};

/// « 2 poussières sur 3 restent », « Plus de poussière ».
String etatPoussieres(Textes t, int restantes, int total) =>
    t.retPoussieres(restantes: restantes, total: '$total');

/// Libellé d'une taille de pinceau (2 %, 4 %, 8 % du petit côté).
String nomTaillePinceau(Textes t, int index) =>
    [t.retPetit, t.retMoyen, t.retGrand][index];

/// La même, lue seule.
String aideTaillePinceau(Textes t, int index) =>
    [t.retPinceauPetit, t.retPinceauMoyen, t.retPinceauGrand][index];

String traitPremierPlan(Textes t, {required bool eclaircir}) =>
    eclaircir ? t.retEclaircirPremierPlan : t.retAssombrirPremierPlan;

/// Sous « Comparer avant / après » activé : les gestes sur la photo
/// déplacent le séparateur et ne retouchent plus.
String? consigneComparer(Textes t, ModeRetouche m) => switch (m) {
  ModeRetouche.taches => t.retComparerTaches,
  ModeRetouche.degrade => t.retComparerDegrade,
  ModeRetouche.pinceau => t.retComparerPinceau,
  ModeRetouche.limites => null,
};

/// Facteur de transition du dégradé, en pourcentage du geste.
String libelleTransition(Textes t, double facteur) =>
    t.pourcentage(valeur: '${(facteur * 100).round()}');

// ── Page « Limites » ─────────────────────────────────────────────────────────
// BROUILLON : textes à relire par Emmanuel avant publication.

List<String> paragraphesLimites(Textes t) => [
  t.retLimites1,
  t.retLimites2,
  // Guide national des compétitions 2026 de la Fédération photographique
  // de France (sections couleur, noir et blanc, nature, reportage).
  t.retLimites3,
];
