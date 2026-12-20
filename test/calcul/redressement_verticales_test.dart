import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/developpement.dart';

void main() {
  // Image de 1 440 px de haut, point de fuite à (918, −2 235).
  const r = RedressementVerticales(xFuite: 918, distance: 2235, hauteur: 1440);

  test('la ligne du bas ne bouge pas', () {
    for (final x in [0.0, 500.0, 1440.0]) {
      final p = r.appliquer(Point(x, 1440));
      expect(p.x, closeTo(x, 1e-9));
      expect(p.y, closeTo(1440, 1e-9));
    }
  });

  test('une droite qui fuit vers le point de fuite devient verticale', () {
    // Gouttière relevée sur la photo : de (200, 720) vers (918, −2 235).
    const bas = Point<double>(200, 720);
    final t = 0.25; // un quart du chemin vers le point de fuite
    final haut = Point<double>(
      bas.x + t * (918 - bas.x),
      bas.y + t * (-2235 - bas.y),
    );
    expect(r.appliquer(haut).x, closeTo(r.appliquer(bas).x, 1e-6));
  });

  test('le haut s’élargit de (hauteur + distance) / distance', () {
    final g = r.appliquer(const Point(0, 0)),
        d = r.appliquer(const Point(1440, 0));
    expect((d.x - g.x) / 1440, closeTo((1440 + 2235) / 2235, 1e-9));
    expect(g.y, closeTo(0, 1e-9));
  });

  test('mise à l’échelle : même correction sur l’image réduite', () {
    final petite = r.echelle(0.25);
    const p = Point<double>(600, 300);
    final grand = r.appliquer(p);
    final reduit = petite.appliquer(Point(p.x * 0.25, p.y * 0.25));
    expect(reduit.x, closeTo(grand.x * 0.25, 1e-9));
    expect(reduit.y, closeTo(grand.y * 0.25, 1e-9));
  });
}
