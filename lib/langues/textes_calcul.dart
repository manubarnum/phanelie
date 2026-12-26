// Textes des identifiants, des tables et des résultats de `lib/calcul/`, qui
// n'en contient pas : le calcul rend une valeur, le texte se choisit ici.

import '../calcul/balance_blancs.dart';
import '../calcul/exposition.dart';
import '../calcul/identifiants.dart';
import '../calcul/prise_de_vue.dart';
import '../calcul/soleil.dart';
import '../commun/format_nombres.dart';
import '../commun/typographie.dart';
import 'langues.dart';

// ── Outils et rubriques ──────────────────────────────────────────────────────

/// Nom affiché d'une rubrique.
String nomRubrique(Textes t, RubriqueId rubrique) => switch (rubrique) {
  RubriqueId.comprendre => t.rubriqueComprendre,
  RubriqueId.surLeTerrain => t.rubriqueSurLeTerrain,
  RubriqueId.postProduction => t.rubriquePostProduction,
  RubriqueId.parSujet => t.rubriqueParSujet,
};

/// Nom affiché d'un outil.
String nomOutil(Textes t, OutilId id) => switch (id) {
  OutilId.exposition => t.outilExposition,
  OutilId.profondeurChamp => t.outilProfondeurChamp,
  OutilId.capteurs => t.outilCapteurs,
  OutilId.balanceBlancs => t.outilBalanceBlancs,
  OutilId.raw => t.outilRaw,
  OutilId.heureDoree => t.outilHeureDoree,
  OutilId.composition => t.outilComposition,
  OutilId.collimateurs => t.outilCollimateurs,
  OutilId.mesureLumiere => t.outilMesureLumiere,
  OutilId.priseDeVue => t.outilPriseDeVue,
  OutilId.compressionJpeg => t.outilCompressionJpeg,
  OutilId.developpement => t.outilDeveloppement,
  OutilId.retouche => t.outilRetouche,
};

// ── Tables ───────────────────────────────────────────────────────────────────

/// Place du collimateur d'index [i] dans la table `collimateurs` :
/// « haut gauche ».
String nomCollimateur(Textes t, int i) => [
  t.collimateurHaut,
  t.collimateurHautGauche,
  t.collimateurHautDroite,
  t.collimateurGauche,
  t.collimateurCentre,
  t.collimateurDroite,
  t.collimateurBasGauche,
  t.collimateurBasDroite,
  t.collimateurBas,
][i];

/// Nom d'une lumière dans une phrase, en minuscules : « ampoule ».
String nomLumiere(Textes t, PrereglageLumiere p) => switch (p) {
  PrereglageLumiere.bougie => t.lumiereBougie,
  PrereglageLumiere.ampoule => t.lumiereAmpoule,
  PrereglageLumiere.neon => t.lumiereNeon,
  PrereglageLumiere.soleil => t.lumiereSoleil,
  PrereglageLumiere.flash => t.lumiereFlash,
  PrereglageLumiere.nuageux => t.lumiereNuageux,
  PrereglageLumiere.ombre => t.lumiereOmbre,
};

/// Abréviation d'une direction : « N », « SO ».
String abreviationCardinale(Textes t, PointCardinal p) => switch (p) {
  PointCardinal.nord => t.cardinalNord,
  PointCardinal.nordEst => t.cardinalNordEst,
  PointCardinal.est => t.cardinalEst,
  PointCardinal.sudEst => t.cardinalSudEst,
  PointCardinal.sud => t.cardinalSud,
  PointCardinal.sudOuest => t.cardinalSudOuest,
  PointCardinal.ouest => t.cardinalOuest,
  PointCardinal.nordOuest => t.cardinalNordOuest,
};

// ── Exposition ───────────────────────────────────────────────────────────────

/// Quantité d'IL, sans signe, pour un nombre de tiers : « 0 IL »,
/// « 2/3 IL », « 1 IL », « 1 IL 1/3 » (espaces insécables). Le signe de
/// [tiers] est ignoré.
String quantiteIL(Textes t, int tiers) {
  final entiers = tiers.abs() ~/ 3;
  final reste = tiers.abs() % 3;
  if (reste == 0) return t.quantiteILEntiers(entiers: '$entiers');
  if (entiers == 0) return t.quantiteILTiers(tiers: '$reste');
  return t.quantiteILMixte(entiers: '$entiers', tiers: '$reste');
}

/// Libellé de la jauge pour un écart en tiers d'IL : « Exposition correcte »,
/// « Sous-exposée de 2/3 IL », « Surexposée de 1 IL 1/3 ».
/// Les espaces autour de « IL » sont insécables (U+00A0).
String libelleEcart(Textes t, int tiers) => switch (etatExposition(tiers)) {
  EtatExposition.correcte => t.ecartCorrect,
  EtatExposition.sousExposee => t.ecartSousExposee(
    quantite: quantiteIL(t, tiers),
  ),
  EtatExposition.surexposee => t.ecartSurexposee(
    quantite: quantiteIL(t, tiers),
  ),
};

/// Nom d'un filtre ND d'après sa densité en tiers d'IL : « Sans filtre »,
/// « ND8 », « ND64 », « ND1000 », sinon « ND 5 IL ».
String libelleFiltreNd(Textes t, int tiers) {
  if (tiers == 0) return t.sansFiltreNd;
  for (final f in FiltreNd.values) {
    if (f.tiers == tiers) return f.name.toUpperCase();
  }
  return 'ND$espaceInsecable${quantiteIL(t, tiers)}';
}

/// Libellé court du réglage [r] de [e] : vitesse sans unité pour les
/// fractions (« 1/125 »), avec l'unité dès 0,3 s (« 8 s »).
String _libelleCourt(Reglage r, Exposition e, Langue langue) => switch (r) {
  Reglage.ouverture => libelleOuverture(e.ouverture),
  Reglage.vitesse => libelleVitesse(
    e.vitesse,
    court: vitesses[e.vitesse].contains('/'),
    langue: langue,
  ),
  Reglage.iso => libelleIso(e.iso, langue: langue),
};

/// Message du mode Équivalence, ex. :
/// « f/8 → f/11 : −1 IL · donc 1/250 → 1/125 : +1 IL ».
///
/// Le réglage [modifie] est cité en premier ; sans lui, c'est le premier
/// réglage qui diffère dans l'ordre ouverture, vitesse, ISO. Renvoie une
/// chaîne vide si aucun des trois réglages ne change.
///
/// Deux états ne disent pas lequel des deux réglages a été modifié : le
/// préciser avec [modifie] dès qu'il est connu. Un changement de filtre ND
/// n'est pas cité : à l'écran de l'ajouter.
///
/// Typographié : « f/11 » ne se coupe pas en fin de ligne.
String messageCompensation(
  Textes t,
  Exposition avant,
  Exposition apres, {
  Reglage? modifie,
}) {
  final changes = [
    for (final r in Reglage.values)
      if (avant.indexDe(r) != apres.indexDe(r)) r,
  ];
  if (changes.isEmpty) return '';
  final premier = (modifie != null && changes.contains(modifie))
      ? modifie
      : changes.first;
  final langue = t.langue;
  String changement(Reglage r) {
    final effet = r.sensLumiere * (apres.indexDe(r) - avant.indexDe(r));
    return t.compensationChangement(
      avant: _libelleCourt(r, avant, langue),
      apres: _libelleCourt(r, apres, langue),
      effet: '${effet < 0 ? signeMoins : '+'}${quantiteIL(t, effet)}',
    );
  }

  final ordre = [premier, ...changes.where((r) => r != premier)];
  return typographier(
    ordre
        .map(changement)
        .reduce((a, b) => t.compensationSuite(debut: a, suite: b)),
    langue: langue,
  );
}

// ── Partage d'une photo ──────────────────────────────────────────────────────

/// Légende de partage : « f/8 · 1/125 · ISO 100 », puis le filtre ND s'il y
/// en a (« · ND8 »), « (simulation) » si [simulation], et la signature à la
/// ligne. Les fractions de seconde s'écrivent sans unité ; une durée d'au
/// moins 0,3 s garde son « s » (« 8 s »).
String legendePartage(
  Textes t,
  Exposition exposition, {
  bool simulation = false,
}) {
  final langue = t.langue;
  final reglages = [
    for (final r in const [Reglage.ouverture, Reglage.vitesse, Reglage.iso])
      _libelleCourt(r, exposition, langue),
    if (exposition.filtreNd > 0) libelleFiltreNd(t, exposition.filtreNd),
  ].join(' · ');
  final debut = simulation ? t.partageSimulation(reglages: reglages) : reglages;
  return '$debut\n${t.partageSignature}';
}

/// Légende d'une photo partagée : les réglages réels (index les plus
/// proches) si aucun effet n'est simulé, sinon les réglages choisis suivis
/// de « (simulation) ». [effets] : ceux réellement appliqués, s'ils sont
/// connus ([ParametresSimulation.effetsAppliques]).
String legendePhoto(
  Textes t,
  ReglagesPhoto reel,
  Exposition choisie, {
  ParametresSimulation? effets,
}) {
  if ((effets ?? parametresSimulation(reel, choisie)).neutre) {
    return legendePartage(t, reel.versExposition());
  }
  return legendePartage(t, choisie, simulation: true);
}
