// Photos du mode Défi : plans, crédit et explication.

import '../../calcul/mise_au_point.dart';
import '../../langues/langues.dart';
import 'photo_plans.dart';

/// Une photo où trouver le bon collimateur.
class PhotoDefi extends PhotoPlans {
  PhotoDefi({
    required super.scene,
    required super.auteur,
    required String super.page,
    required super.description,
    required super.textesPlans,
    required this.consigne,
    required this.explication,
  });

  /// Ce que l'Auto a rendu net, et le sujet à rendre net à sa place.
  final String Function(Textes t) consigne;

  /// Ce qui a trompé l'Auto, et quoi faire : affiché une fois le sujet net.
  final String Function(Textes t) explication;
}

/// Les photos du Défi, de la plus facile à la plus difficile. Les distances
/// sont choisies pour la simulation, au 200 mm et à f/4.
final List<PhotoDefi> photosDefi = [
  PhotoDefi(
    scene: const SceneMiseAuPoint(
      id: 'cloture',
      focaleMm: 200,
      ouverture: 9, // f/4
      vertical: true,
      plans: [
        PlanScene(distanceM: 10),
        PlanScene(distanceM: 40),
        PlanScene(distanceM: 500),
      ],
      planVise: [2, 1, 1, 1, 1, 1, 1, 1, 0],
      planSujet: 1,
    ),
    auteur: 'kevchin17',
    page: 'https://wordpress.org/photos/photo/4886b163b7/',
    description: (t) => t.photoCloture,
    textesPlans: [
      TextesPlan(
        nom: (t) => t.mapPlanCloture,
        point: (t, distance, _) => t.mapPointCloture(distance: distance),
      ),
      TextesPlan(
        nom: (t) => t.mapPlanBatiments,
        point: (t, distance, _) => t.mapPointBatiments(distance: distance),
      ),
      TextesPlan(
        nom: (t) => t.mapPlanCollines,
        point: (t, distance, _) => t.mapPointCollines(distance: distance),
      ),
    ],
    consigne: (t) => t.mapConsigneCloture,
    explication: (t) => t.mapExplicationCloture,
  ),
  PhotoDefi(
    scene: const SceneMiseAuPoint(
      id: 'riziere',
      focaleMm: 200,
      ouverture: 9, // f/4
      plans: [
        PlanScene(distanceM: 8),
        PlanScene(distanceM: 30),
        PlanScene(distanceM: 5000),
      ],
      planVise: [2, 2, 2, 2, 2, 0, 1, 1, 1],
      planSujet: 1,
    ),
    auteur: 'appealdahal',
    page: 'https://wordpress.org/photos/photo/5756b18112/',
    description: (t) => t.photoRiziere,
    textesPlans: [
      TextesPlan(
        nom: (t) => t.mapPlanBananier,
        point: (t, distance, _) => t.mapPointBananier(distance: distance),
      ),
      TextesPlan(
        nom: (t) => t.mapPlanRiziere,
        point: (t, distance, _) => t.mapPointRiziere(distance: distance),
      ),
      TextesPlan(
        nom: (t) => t.mapPlanArrierePlan,
        point: (t, distance, _) => t.mapPointArrierePlan(distance: distance),
      ),
    ],
    consigne: (t) => t.mapConsigneRiziere,
    explication: (t) => t.mapExplicationRiziere,
  ),
  PhotoDefi(
    scene: const SceneMiseAuPoint(
      id: 'drapeaux',
      focaleMm: 200,
      ouverture: 9, // f/4
      vertical: true,
      plans: [
        PlanScene(distanceM: 10),
        PlanScene(distanceM: 20),
        PlanScene(distanceM: 60),
      ],
      planVise: [2, 1, 1, 1, 1, 1, 1, 1, 0],
      planSujet: 2,
    ),
    auteur: 'Sagar Tamang',
    page: 'https://wordpress.org/photos/photo/5536954df9/',
    description: (t) => t.photoDrapeaux,
    textesPlans: [
      TextesPlan(
        nom: (t) => t.mapPlanDrapeaux,
        point: (t, distance, _) => t.mapPointDrapeaux(distance: distance),
      ),
      TextesPlan(
        nom: (t) => t.mapPlanPrairie,
        point: (t, distance, _) => t.mapPointPrairie(distance: distance),
      ),
      TextesPlan(
        nom: (t) => t.mapPlanAnimal,
        point: (t, distance, _) => t.mapPointAnimal(distance: distance),
      ),
    ],
    consigne: (t) => t.mapConsigneDrapeaux,
    explication: (t) => t.mapExplicationDrapeaux,
  ),
];
