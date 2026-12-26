// Photos du mode Défi : plans, crédit et explication.

import '../../calcul/mise_au_point.dart';
import '../../commun/typographie.dart';
import 'photo_plans.dart';

/// Une photo où trouver le bon collimateur.
class PhotoDefi extends PhotoPlans {
  PhotoDefi({
    required super.scene,
    required super.auteur,
    required String super.page,
    required super.description,
    required String explication,
  }) : explication = typographier(explication);

  /// Ce qui a trompé l'Auto, et quoi faire : affiché une fois le sujet net.
  final String explication;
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
        PlanScene(
          nom: 'la clôture',
          net: 'est nette',
          flou: 'est floue',
          distanceM: 10,
        ),
        PlanScene(
          nom: 'les bâtiments',
          net: 'sont nets',
          flou: 'sont flous',
          distanceM: 40,
        ),
        PlanScene(
          nom: 'les collines',
          net: 'sont nettes',
          flou: 'sont floues',
          distanceM: 500,
        ),
      ],
      planVise: [2, 1, 1, 1, 1, 1, 1, 1, 0],
      planSujet: 1,
    ),
    auteur: 'kevchin17',
    page: 'https://wordpress.org/photos/photo/4886b163b7/',
    description:
        'Une clôture de fil barbelé et son poteau rouge, puis de longs '
        'bâtiments aux toits rouges, et des collines boisées.',
    explication:
        'Un seul collimateur, celui du bas, est sur la clôture : cela suffit '
        "à l'Auto, qui prend le plan le plus proche. Sept autres visent les "
        'bâtiments.',
  ),
  PhotoDefi(
    scene: const SceneMiseAuPoint(
      id: 'riziere',
      focaleMm: 200,
      ouverture: 9, // f/4
      plans: [
        PlanScene(
          nom: 'le bananier',
          net: 'est net',
          flou: 'est flou',
          distanceM: 8,
        ),
        PlanScene(
          nom: 'la rizière',
          net: 'est nette',
          flou: 'est floue',
          distanceM: 30,
        ),
        PlanScene(
          nom: "l'arrière-plan",
          net: 'est net',
          flou: 'est flou',
          distanceM: 5000,
        ),
      ],
      planVise: [2, 2, 2, 2, 2, 0, 1, 1, 1],
      planSujet: 1,
    ),
    auteur: 'appealdahal',
    page: 'https://wordpress.org/photos/photo/5756b18112/',
    description:
        'À droite, un bananier devant une rizière dorée ; au loin, un village '
        'et des montagnes.',
    explication:
        'Le bananier est sur le côté, mais le collimateur de droite est sur '
        "une de ses feuilles : cela suffit à l'Auto. Les trois collimateurs "
        "du bas visent la rizière ; celui du centre, déjà l'arrière-plan.",
  ),
  PhotoDefi(
    scene: const SceneMiseAuPoint(
      id: 'drapeaux',
      focaleMm: 200,
      ouverture: 9, // f/4
      vertical: true,
      plans: [
        PlanScene(
          nom: 'les drapeaux',
          net: 'sont nets',
          flou: 'sont flous',
          distanceM: 10,
        ),
        PlanScene(
          nom: 'la prairie',
          net: 'est nette',
          flou: 'est floue',
          distanceM: 20,
        ),
        PlanScene(
          nom: "l'animal",
          net: 'est net',
          flou: 'est flou',
          distanceM: 60,
        ),
      ],
      planVise: [2, 1, 1, 1, 1, 1, 1, 1, 0],
      planSujet: 2,
    ),
    auteur: 'Sagar Tamang',
    page: 'https://wordpress.org/photos/photo/5536954df9/',
    description:
        'Des drapeaux de prières sur une clôture, une prairie sèche et, plus '
        'haut, un animal à cornes couché.',
    explication:
        "L'animal est petit et loin : un seul collimateur, celui du haut, est "
        'dessus. Si aucun ne tombe sur votre sujet, faites le point avec '
        'celui du centre, gardez le déclencheur à mi-course, puis recadrez.',
  ),
];
