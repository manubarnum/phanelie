// Outil 11 — Collimateurs et mise au point. Dart pur : aucun import Flutter.
//
// Conventions :
// - toutes les longueurs sont en millimètres, sauf [PlanScene.distanceM]
//   (multiplier par 1 000 avant de calculer) ;
// - `n` est le nombre d'ouverture EXACT, obtenu par
//   `nombreOuvertureExact(index)` de `exposition.dart` ;
// - « point » est la distance de mise au point, « plan » celle de ce qu'on
//   regarde.

import 'dart:math' as math;

import 'capteurs.dart';
import 'collimateurs.dart';
import 'exposition.dart';
import 'profondeur_champ.dart';

/// Pages de l'outil.
enum ModeCollimateurs { decouverte, mouvement, defi }

/// Collimateurs en jeu : tous (l'appareil choisit), un seul, ou un seul et
/// ses voisins.
enum ChoixCollimateur { auto, pointUnique, zone }

/// Mise au point faite une fois puis bloquée, ou qui suit le sujet.
enum ModeAf { ponctuel, continu }

/// Diamètre sur le capteur, en mm, de la tache de flou d'un plan à [planMm]
/// quand le point est fait à [pointMm] (optique mince) :
/// f² / (N (s − f)) × |1 − s / d|. Nul quand les deux distances sont égales.
///
/// [planMm] peut être infini. Lève une [ArgumentError] si [focaleMm], [n] ou
/// [planMm] n'est pas strictement positif, ou si [pointMm] n'est pas fini et
/// supérieur à la focale.
double tacheFlouMm(double focaleMm, double n, double pointMm, double planMm) {
  if (!(focaleMm > 0) || !(n > 0) || !(planMm > 0)) {
    throw ArgumentError(
      'focale, ouverture et distance du plan doivent être > 0',
    );
  }
  if (!pointMm.isFinite || !(pointMm > focaleMm)) {
    throw ArgumentError.value(
      pointMm,
      'pointMm',
      'la distance de mise au point doit être finie et > la focale',
    );
  }
  return focaleMm *
      focaleMm /
      (n * (pointMm - focaleMm)) *
      (1 - pointMm / planMm).abs();
}

/// La tache de [tacheFlouMm] en part de la largeur de l'image : 0,01 pour
/// 1 %. [largeurCapteurMm] est la largeur du cadre sur le capteur : 36 mm en
/// plein format, 24 mm si le cadre est vertical.
double tacheRelative(
  double focaleMm,
  double n,
  double pointMm,
  double planMm, {
  double largeurCapteurMm = 36,
}) => tacheFlouMm(focaleMm, n, pointMm, planMm) / largeurCapteurMm;

/// Vrai si un plan à [planMm] paraît net : sa tache ne dépasse pas le cercle
/// de confusion [cercleMm]. Revient à être dans la `zoneNettete` de
/// `profondeur_champ.dart`.
bool estNet(
  double focaleMm,
  double n,
  double cercleMm,
  double pointMm,
  double planMm,
) => tacheFlouMm(focaleMm, n, pointMm, planMm) <= cercleMm;

/// Distance, après [tempsS] secondes, d'un sujet qui approche à [vitesseKmh]
/// en partant de [departMm] : d₀ − v·t.
double distanceSujetMm(double departMm, double vitesseKmh, double tempsS) =>
    departMm - vitesseKmh * 1e6 / 3600 * tempsS;

/// Un sujet qui approche, à vitesse constante, une fois le point fait sur lui.
class SceneMouvement {
  const SceneMouvement({
    required this.focaleMm,
    required this.ouverture,
    required this.departM,
    required this.vitesseKmh,
    required this.fondM,
  });

  final double focaleMm;

  /// Index en tiers d'IL dans la table de `exposition.dart`.
  final int ouverture;

  /// Distance du sujet quand le point est fait, et distance du fond, en
  /// mètres.
  final double departM, fondM;

  final double vitesseKmh;

  /// Ce que donne une photo prise [tempsS] secondes après la mise au point, en
  /// plein format : distances du sujet et du point, zone nette, et si le sujet
  /// y est. En AF continu, le suivi est supposé parfait.
  ({double sujetMm, double pointMm, ZoneNettete zone, bool net}) photo(
    ModeAf mode,
    double tempsS,
  ) {
    final departMm = departM * 1000;
    final sujetMm = distanceSujetMm(departMm, vitesseKmh, tempsS);
    final pointMm = switch (mode) {
      ModeAf.ponctuel => departMm,
      ModeAf.continu => sujetMm,
    };
    final n = nombreOuvertureExact(ouverture);
    final cercle = cercleConfusionMm(1);
    return (
      sujetMm: sujetMm,
      pointMm: pointMm,
      zone: zoneNettete(focaleMm, n, cercle, pointMm),
      net: estNet(focaleMm, n, cercle, pointMm, sujetMm),
    );
  }
}

/// Mémoriser le point puis recadrer : de combien la netteté passe derrière le
/// sujet, en mm, quand l'appareil tourne de [angleDeg] degrés après un point
/// fait à [pointMm] : s (1 − cos θ).
double decalageRecadrageMm(double pointMm, double angleDeg) =>
    pointMm * (1 - math.cos(angleDeg * math.pi / 180));

/// Un plan d'une scène. Les accords sont écrits avec le nom : « le chat »,
/// « est net », « est flou ».
class PlanScene {
  const PlanScene({
    required this.nom,
    required this.net,
    required this.flou,
    required this.distanceM,
  });

  final String nom, net, flou;

  /// Distance à l'appareil, en mètres.
  final double distanceM;
}

/// Une scène où faire le point : ses plans, et ce que vise chaque
/// collimateur.
class SceneMiseAuPoint {
  const SceneMiseAuPoint({
    required this.id,
    required this.focaleMm,
    required this.ouverture,
    this.vertical = false,
    required this.plans,
    required this.planVise,
    required this.planSujet,
  });

  final String id;

  final double focaleMm;

  /// Ouverture de départ : index en tiers d'IL dans la table de
  /// `exposition.dart`.
  final int ouverture;

  /// Cadre vertical (2:3) au lieu de 3:2.
  final bool vertical;

  /// Les trois plans, du plus proche au plus loin.
  final List<PlanScene> plans;

  /// Pour chacun des neuf [collimateurs], l'index dans [plans] du plan visé.
  final List<int> planVise;

  /// Index du sujet dans [plans].
  final int planSujet;

  /// Largeur / hauteur du cadre.
  double get rapport => vertical ? 2 / 3 : 3 / 2;

  /// Largeur du cadre sur un capteur plein format, pour [tacheRelative].
  double get largeurCapteurMm => vertical ? 24 : 36;
}

/// Fait le point sur la scène [s] : plan retenu et collimateurs allumés.
///
/// Les candidats sont les neuf collimateurs en Auto, [collimateur] seul en
/// Point unique, lui et ses voisins en Zone. Le plus proche des plans visés
/// l'emporte, et les candidats posés dessus s'allument.
({int plan, Set<int> allumes}) faireLePoint(
  SceneMiseAuPoint s,
  ChoixCollimateur choix,
  int collimateur,
) {
  final candidats = switch (choix) {
    ChoixCollimateur.auto => {for (var i = 0; i < collimateurs.length; i++) i},
    ChoixCollimateur.pointUnique => {collimateur},
    ChoixCollimateur.zone => zoneAutour(collimateur),
  };
  // Les plans sont rangés du plus proche au plus loin.
  final plan = candidats.map((i) => s.planVise[i]).reduce(math.min);
  return (
    plan: plan,
    allumes: {
      for (final i in candidats)
        if (s.planVise[i] == plan) i,
    },
  );
}
