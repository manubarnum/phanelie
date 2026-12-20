import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/composition.dart';
import 'package:phanelie/outils/composition/scenes_composition.dart';

void main() {
  final toutes = [sceneRecadreur, ...manchesJeu];

  test('chaque scène a les dimensions de sa photo', () {
    for (final s in toutes) {
      expect(
        (s.scene.largeur, s.scene.hauteur),
        (s.photo.largeur.toDouble(), s.photo.hauteur.toDouble()),
        reason: s.scene.id,
      );
    }
  });

  test('points d’intérêt dans l’image ; trois manches, attraits variés', () {
    for (final s in toutes) {
      final p = s.scene.pointInteret;
      expect(s.scene.image.containsPoint(p), isTrue, reason: s.scene.id);
    }
    expect(manchesJeu, hasLength(3));
    expect(
      {for (final m in manchesJeu) ...m.scene.attraits},
      containsAll([
        AttraitRegard.lignes,
        AttraitRegard.cadre,
        AttraitRegard.nettete,
      ]),
    );
  });

  test('cadres des avant / après : 3:2, dans la photo', () {
    final ilot = sceneRecadreur.scene.image;
    final lac = Rectangle<double>(
      0,
      0,
      photoSymetrie.largeur.toDouble(),
      photoSymetrie.hauteur.toDouble(),
    );
    for (final (cadre, image) in [
      (cadreIlotCentre, ilot),
      (cadreIlotTiers, ilot),
      (cadreSymetrieTiers, lac),
      (cadreSymetrieCentre, lac),
    ]) {
      expect(cadre.width / cadre.height, closeTo(3 / 2, 1e-9));
      expect(image.containsRectangle(cadre), isTrue, reason: '$cadre');
    }
  });

  test('îlot : au centre, puis sur le point fort haut-droite, horizon '
      'près de la ligne du haut', () {
    final p = sceneRecadreur.scene.pointInteret;
    final c = cadreIlotCentre;
    expect(p.x, closeTo(c.left + c.width / 2, 1));
    expect(p.y, closeTo(c.top + c.height / 2, 1));
    expect(pointFortAllume(p, c), isNull);
    final t = cadreIlotTiers;
    expect(pointFortAllume(p, t), 1);
    expect((horizonIlot - t.top) / t.height, closeTo(1 / 3, 0.04));
  });

  test('symétrie : la rive sur la ligne du haut, puis au milieu', () {
    expect(
      (axeSymetrie - cadreSymetrieTiers.top) / cadreSymetrieTiers.height,
      closeTo(1 / 3, 0.01),
    );
    expect(
      (axeSymetrie - cadreSymetrieCentre.top) / cadreSymetrieCentre.height,
      closeTo(1 / 2, 0.01),
    );
  });
}
