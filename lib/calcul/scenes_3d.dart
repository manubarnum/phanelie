// Défis photo : une scène en image de synthèse, à photographier depuis une
// fiche « Par sujet ». Dart pur : aucun import Flutter.
//
// Conventions :
// - toutes les longueurs sont en millimètres ;
// - les réglages sont des index en tiers d'IL dans les tables de
//   `exposition.dart` ;
// - « point » est ce sur quoi le point est fait, « plan » ce qu'on regarde ;
// - une tache de flou est une part de la largeur de l'image (0,01 pour 1 %).
//
// Les images sont calculées d'avance, une par réglage : la réussite d'un défi
// vient du calcul, jamais de l'image.

import 'capteurs.dart';
import 'exposition.dart';
import 'mise_au_point.dart';

/// Scènes à photographier. Le nom sert de clé (`defi`) dans les données des
/// fiches : ne pas le changer.
enum SceneId { natureMorte }

/// Ce qui peut être net ou flou.
enum SujetScene { citron, tasse, jardin }

/// Où faire le point, du plus près au plus loin. Le nom est celui des images.
enum PointScene {
  citron,

  /// Entre le citron et la tasse, là où ils sont aussi flous l'un que l'autre.
  entre,
  tasse,
  jardin,
}

/// Ce qui est demandé : détacher le citron du fond, ou garder le citron et la
/// tasse nets.
enum DefiScene { detacher, deuxNets }

/// Focale de la scène, en plein format.
const double focaleSceneMm = 50;

/// Largeur du capteur plein format.
const double _largeurCapteurMm = 36;

/// Ouvertures proposées, de f/1.4 à f/16 par IL entier.
const List<int> ouverturesScene = [0, 3, 6, 9, 12, 15, 18, 21];

/// Réglages à l'ouverture de chaque défi : le point au loin, à f/5.6. Aucun
/// défi n'y est réussi.
const PointScene pointDepartScene = PointScene.jardin;
const int ouvertureDepartScene = 12;

/// Tache du jardin à partir de laquelle le citron se détache du fond.
const double tacheFondDetache = 0.035;

/// Distance d'un sujet à l'objectif.
double distanceMm(SujetScene s) => switch (s) {
  SujetScene.citron => 642.7,
  SujetScene.tasse => 719.5,
  SujetScene.jardin => double.infinity,
};

/// Distance de mise au point.
double distancePointMm(PointScene p) => switch (p) {
  PointScene.citron => distanceMm(SujetScene.citron),
  PointScene.entre => _distanceEntreMm,
  PointScene.tasse => distanceMm(SujetScene.tasse),
  PointScene.jardin => distanceMm(SujetScene.jardin),
};

/// 678,9 mm : le flou dépend de l'inverse des distances, d'où leur moyenne
/// harmonique. Un peu plus près du citron que de la tasse.
final double _distanceEntreMm =
    2 / (1 / distanceMm(SujetScene.citron) + 1 / distanceMm(SujetScene.tasse));

/// Vitesse choisie par l'appareil en priorité à l'ouverture, à ISO 100 :
/// 1/4000 s à f/1.4, 1/125 s à f/8, 1/30 s à f/16. Les deux tables avancent
/// ensemble, d'où le même index.
int vitessePour(int ouverture) => ouverture;

/// Tache de flou d'un [plan] quand le point est fait sur [point].
double tacheScene(PointScene point, int ouverture, SujetScene plan) {
  final n = nombreOuvertureExact(ouverture);
  final pointMm = distancePointMm(point);
  final planMm = distanceMm(plan);
  if (pointMm == planMm) return 0;
  // `tacheFlouMm` refuse un point à l'infini ; sa limite est f² / (N d).
  if (pointMm.isInfinite) {
    return focaleSceneMm * focaleSceneMm / (n * planMm) / _largeurCapteurMm;
  }
  return tacheRelative(
    focaleSceneMm,
    n,
    pointMm,
    planMm,
    largeurCapteurMm: _largeurCapteurMm,
  );
}

/// Vrai si un [plan] paraît net : sa tache ne dépasse pas le cercle de
/// confusion du plein format.
bool netScene(PointScene point, int ouverture, SujetScene plan) =>
    tacheScene(point, ouverture, plan) <=
    cercleConfusionMm(1) / _largeurCapteurMm;

/// Nom de l'image calculée pour ces réglages : « citron-06.webp ».
String fichierScene(PointScene point, int ouverture) {
  if (!ouverturesScene.contains(ouverture)) {
    throw ArgumentError.value(ouverture, 'ouverture', 'aucune image');
  }
  return '${point.name}-${'$ouverture'.padLeft(2, '0')}.webp';
}

/// Ce que montre la photo, une fois le déclencheur pressé : un texte par cas.
enum RetourDefi {
  /// Point sur le jardin : le citron est flou.
  detacherPointAuLoin,

  /// Point entre les deux, citron pas tout à fait net.
  detacherPointEntre,

  /// Point entre les deux, citron net : le fond se reconnaît.
  detacherEntreCitronNet,

  /// Point sur la tasse, citron flou.
  detacherPointSurTasse,

  /// Point sur la tasse, citron net lui aussi : le fond se reconnaît.
  detacherTasseEtCitronNets,

  /// Citron net, mais fond trop reconnaissable.
  detacherFondTropNet,

  detacherReussi,

  /// Point sur le jardin : le citron et la tasse sont flous.
  deuxNetsPointAuLoin,

  /// Un seul des deux est net.
  deuxNetsUnSeul,

  /// Point entre les deux, trop ouvert : aucun n'est tout à fait net.
  deuxNetsEntreTropOuvert,

  /// Point sur l'un des deux, à f/16.
  deuxNetsReussi,

  /// Point entre les deux, dès f/8.
  deuxNetsEntreReussi;

  bool get reussi =>
      this == detacherReussi ||
      this == deuxNetsReussi ||
      this == deuxNetsEntreReussi;
}

/// Juge une photo prise pour le [defi], point fait sur [point].
RetourDefi juger(DefiScene defi, PointScene point, int ouverture) {
  final citronNet = netScene(point, ouverture, SujetScene.citron);
  switch (defi) {
    case DefiScene.detacher:
      final fond = tacheScene(point, ouverture, SujetScene.jardin);
      if (citronNet && fond >= tacheFondDetache) {
        return RetourDefi.detacherReussi;
      }
      return switch (point) {
        PointScene.citron => RetourDefi.detacherFondTropNet,
        PointScene.entre when citronNet => RetourDefi.detacherEntreCitronNet,
        PointScene.entre => RetourDefi.detacherPointEntre,
        PointScene.tasse when citronNet => RetourDefi.detacherTasseEtCitronNets,
        PointScene.tasse => RetourDefi.detacherPointSurTasse,
        PointScene.jardin => RetourDefi.detacherPointAuLoin,
      };
    case DefiScene.deuxNets:
      final deuxNets =
          citronNet && netScene(point, ouverture, SujetScene.tasse);
      return switch (point) {
        PointScene.citron || PointScene.tasse =>
          deuxNets ? RetourDefi.deuxNetsReussi : RetourDefi.deuxNetsUnSeul,
        PointScene.entre =>
          deuxNets
              ? RetourDefi.deuxNetsEntreReussi
              : RetourDefi.deuxNetsEntreTropOuvert,
        PointScene.jardin => RetourDefi.deuxNetsPointAuLoin,
      };
  }
}
