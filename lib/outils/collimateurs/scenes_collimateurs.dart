// Scènes de l'outil « Collimateurs et mise au point » : distances, plan visé
// par chaque collimateur, photo.

import '../../calcul/mise_au_point.dart';
import '../../commun/photo_illustration.dart';
import 'photo_plans.dart';

/// Découverte : un chat derrière une branche, au téléobjectif. Le muret est à
/// la même distance que lui.
const SceneMiseAuPoint sceneBranche = SceneMiseAuPoint(
  id: 'branche',
  focaleMm: 400,
  ouverture: 12, // f/5.6
  plans: [
    PlanScene(distanceM: 12),
    PlanScene(distanceM: 15),
    PlanScene(distanceM: 40),
  ],
  planVise: [1, 1, 1, 1, 0, 2, 1, 1, 1],
  planSujet: 1,
);

/// La photo de [sceneBranche].
final PhotoPlans photoBranche = PhotoPlans(
  scene: sceneBranche,
  auteur: 'Emmanuel Enkirche',
  licence: LicencePhoto.reservee,
  description: (t) => t.photoChatBranche,
  textesPlans: [
    TextesPlan(
      nom: (t) => t.mapPlanBranche,
      point: (t, distance, autre) =>
          t.mapPointBranche(distance: distance, autre: autre),
    ),
    TextesPlan(
      nom: (t) => t.mapPlanChat,
      point: (t, distance, autre) =>
          t.mapPointChat(distance: distance, autre: autre),
    ),
    TextesPlan(
      nom: (t) => t.mapPlanFond,
      point: (t, distance, autre) =>
          t.mapPointFond(distance: distance, autre: autre),
    ),
  ],
);

/// Mouvement : un cycliste qui approche, le point fait à 20 m.
const SceneMouvement sceneCycliste = SceneMouvement(
  focaleMm: 200,
  ouverture: 9, // f/4
  departM: 20,
  vitesseKmh: 40,
  fondM: 60,
);
