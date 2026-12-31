// La loupe des défis photo : la zone de l'image qu'elle montre, et sa place
// par-dessus la photo.

import 'dart:ui';

import '../../calcul/scenes_3d.dart';

/// Taille des images, en pixels.
const Size tailleImageScene = Size(1440, 960);

/// Zone de l'image montrée par la loupe, en pixels.
const Size tailleZoneLoupe = Size(300, 200);

/// Agrandissement de la zone, par rapport à la photo affichée.
const double agrandissementLoupe = 2.2;

/// Ce que montre la loupe pour chaque mise au point, en pixels de l'image. Entre
/// les deux, elle prend le bord de la tasse et celui du citron.
Offset centrePoint(SceneId scene, PointScene point) => switch (scene) {
  SceneId.natureMorte => switch (point) {
    PointScene.citron => const Offset(855, 625),
    PointScene.entre => const Offset(675, 585),
    PointScene.tasse => const Offset(495, 545),
    PointScene.jardin => const Offset(1000, 240),
  },
};

/// Zone montrée autour de [centre], tenue dans l'image.
Rect zoneLoupe(Offset centre) => Rect.fromCenter(
  center: Offset(
    centre.dx.clamp(
      tailleZoneLoupe.width / 2,
      tailleImageScene.width - tailleZoneLoupe.width / 2,
    ),
    centre.dy.clamp(
      tailleZoneLoupe.height / 2,
      tailleImageScene.height - tailleZoneLoupe.height / 2,
    ),
  ),
  width: tailleZoneLoupe.width,
  height: tailleZoneLoupe.height,
);

/// Place de l'image agrandie : dans le coin opposé à la [zone], en pixels de
/// l'image.
Rect placeLoupe(Rect zone) {
  final taille = tailleZoneLoupe * agrandissementLoupe;
  final milieu = tailleImageScene.center(Offset.zero);
  return Offset(
        zone.center.dx < milieu.dx ? tailleImageScene.width - taille.width : 0,
        zone.center.dy < milieu.dy
            ? tailleImageScene.height - taille.height
            : 0,
      ) &
      taille;
}
