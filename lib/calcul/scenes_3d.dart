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

/// Sujets sur lesquels faire le point. Le nom est celui des images.
enum SujetScene { citron, tasse, jardin }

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
const SujetScene pointDepartScene = SujetScene.jardin;
const int ouvertureDepartScene = 12;

/// Tache du jardin à partir de laquelle le citron se détache du fond.
const double tacheFondDetache = 0.035;

/// Distance d'un sujet à l'objectif.
double distanceMm(SujetScene s) => switch (s) {
  SujetScene.citron => 642.7,
  SujetScene.tasse => 719.5,
  SujetScene.jardin => double.infinity,
};

/// Vitesse choisie par l'appareil en priorité à l'ouverture, à ISO 100 :
/// 1/4000 s à f/1.4, 1/125 s à f/8, 1/30 s à f/16. Les deux tables avancent
/// ensemble, d'où le même index.
int vitessePour(int ouverture) => ouverture;

/// Tache de flou d'un [plan] quand le point est fait sur [point].
double tacheScene(SujetScene point, int ouverture, SujetScene plan) {
  if (point == plan) return 0;
  final n = nombreOuvertureExact(ouverture);
  final pointMm = distanceMm(point);
  final planMm = distanceMm(plan);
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
bool netScene(SujetScene point, int ouverture, SujetScene plan) =>
    tacheScene(point, ouverture, plan) <=
    cercleConfusionMm(1) / _largeurCapteurMm;

/// Nom de l'image calculée pour ces réglages : « citron-06.webp ».
String fichierScene(SujetScene point, int ouverture) {
  if (!ouverturesScene.contains(ouverture)) {
    throw ArgumentError.value(ouverture, 'ouverture', 'aucune image');
  }
  return '${point.name}-${'$ouverture'.padLeft(2, '0')}.webp';
}

/// Ce que montre la photo, une fois le déclencheur pressé : un texte par cas.
enum RetourDefi {
  /// Point sur le jardin : le citron est flou.
  detacherPointAuLoin,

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

  deuxNetsReussi;

  bool get reussi => this == detacherReussi || this == deuxNetsReussi;
}

/// Juge une photo prise pour le [defi], point fait sur [point].
RetourDefi juger(DefiScene defi, SujetScene point, int ouverture) {
  final citronNet = netScene(point, ouverture, SujetScene.citron);
  switch (defi) {
    case DefiScene.detacher:
      final fond = tacheScene(point, ouverture, SujetScene.jardin);
      if (citronNet && fond >= tacheFondDetache) {
        return RetourDefi.detacherReussi;
      }
      return switch (point) {
        SujetScene.citron => RetourDefi.detacherFondTropNet,
        SujetScene.tasse when citronNet => RetourDefi.detacherTasseEtCitronNets,
        SujetScene.tasse => RetourDefi.detacherPointSurTasse,
        SujetScene.jardin => RetourDefi.detacherPointAuLoin,
      };
    case DefiScene.deuxNets:
      if (citronNet && netScene(point, ouverture, SujetScene.tasse)) {
        return RetourDefi.deuxNetsReussi;
      }
      return point == SujetScene.jardin
          ? RetourDefi.deuxNetsPointAuLoin
          : RetourDefi.deuxNetsUnSeul;
  }
}
