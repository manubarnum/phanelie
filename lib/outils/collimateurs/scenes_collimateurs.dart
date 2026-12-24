// Scènes de l'outil « Collimateurs et mise au point » : distances, plan visé
// par chaque collimateur, calques.

import 'package:flutter/widgets.dart';

import '../../calcul/mise_au_point.dart';
import 'scenes_dessinees.dart';

/// Découverte : un chat derrière une branche, au téléobjectif.
const SceneMiseAuPoint sceneBranche = SceneMiseAuPoint(
  id: 'branche',
  focaleMm: 400,
  ouverture: 12, // f/5.6
  plans: [
    PlanScene(
      nom: 'la branche',
      net: 'est nette',
      flou: 'est floue',
      distanceM: 12,
    ),
    PlanScene(nom: 'le chat', net: 'est net', flou: 'est flou', distanceM: 15),
    PlanScene(nom: 'le fond', net: 'est net', flou: 'est flou', distanceM: 40),
  ],
  planVise: [2, 0, 1, 0, 0, 1, 2, 1, 2],
  planSujet: 1,
);

/// Calques de [sceneBranche], dans l'ordre de ses plans.
const List<Widget> calquesBranche = [
  CustomPaint(painter: PeintreBranche()),
  CustomPaint(painter: PeintreChat()),
  CustomPaint(painter: PeintreCampagne()),
];
