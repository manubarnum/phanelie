import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/scenes_3d.dart';
import 'package:phanelie/outils/scenes_3d/loupe_scene.dart';

void main() {
  final image = Offset.zero & tailleImageScene;

  test('un point choisi est au milieu de la loupe, qui ne le cache pas', () {
    for (final scene in SceneId.values) {
      for (final point in PointScene.values) {
        final centre = centrePoint(scene, point);
        final zone = zoneLoupe(centre);
        expect(zone.center, centre, reason: point.name);
        expect(zone.size, tailleZoneLoupe);
        expect(placeLoupe(zone).overlaps(zone), isFalse, reason: point.name);
      }
    }
  });

  test('où que l’on touche, la zone et la loupe restent dans l’image, et '
      'l’endroit touché reste visible', () {
    for (var x = 0.0; x <= image.width; x += 40) {
      for (var y = 0.0; y <= image.height; y += 40) {
        final touche = Offset(x, y);
        final zone = zoneLoupe(touche);
        final place = placeLoupe(zone);
        for (final r in [zone, place]) {
          expect(r.intersect(image), r, reason: '$touche');
        }
        expect(zone.inflate(0.01).contains(touche), isTrue);
        expect(place.contains(touche), isFalse, reason: '$touche');
      }
    }
  });

  test('agrandie de 2 à 3 fois', () {
    expect(agrandissementLoupe, inInclusiveRange(2, 3));
    final largeur = placeLoupe(zoneLoupe(Offset.zero)).width;
    expect(
      largeur,
      closeTo(tailleZoneLoupe.width * agrandissementLoupe, 0.001),
    );
  });
}
