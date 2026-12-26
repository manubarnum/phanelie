import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/collimateurs.dart';

void main() {
  group('collimateurs', () {
    test('neuf, dans le cadre, tous distincts', () {
      expect(collimateurs, hasLength(9));
      expect({for (final c in collimateurs) (c.x, c.y)}, hasLength(9));
      for (final c in collimateurs) {
        expect(c.x, inInclusiveRange(0.27, 0.73), reason: '(${c.x}, ${c.y})');
        expect(c.y, inInclusiveRange(0.27, 0.73), reason: '(${c.x}, ${c.y})');
      }
    });

    test('le collimateur central est au centre', () {
      final c = collimateurs[collimateurCentral];
      expect((c.x, c.y), (0.5, 0.5));
    });
  });

  group('collimateurProche', () {
    test('(0,72 ; 0,52) dans un cadre 3:2 : celui de droite', () {
      expect(collimateurProche(0.72, 0.52, 3 / 2), 5);
    });

    test('le rapport du cadre compte : coin haut gauche en 3:2, en 2:3', () {
      expect(collimateurProche(0, 0, 3 / 2), 3);
      expect(collimateurProche(0, 0, 2 / 3), 0);
    });

    test('chacun est le plus proche de lui-même', () {
      for (final rapport in [3 / 2, 2 / 3]) {
        for (final (i, c) in collimateurs.indexed) {
          expect(
            collimateurProche(c.x, c.y, rapport),
            i,
            reason: '(${c.x}, ${c.y})',
          );
        }
      }
    });
  });

  group('zoneAutour', () {
    test('chaque collimateur et ses voisins directs', () {
      const attendus = [
        {0, 1, 2},
        {1, 0, 3, 4},
        {2, 0, 4, 5},
        {3, 1, 6},
        {4, 1, 2, 6, 7},
        {5, 2, 7},
        {6, 3, 4, 8},
        {7, 4, 5, 8},
        {8, 6, 7},
      ];
      for (final (i, zone) in attendus.indexed) {
        expect(zoneAutour(i), zone, reason: '$i');
      }
    });

    test('voisinage réciproque', () {
      for (var i = 0; i < collimateurs.length; i++) {
        for (final j in zoneAutour(i)) {
          expect(zoneAutour(j), contains(i), reason: '$i et $j');
        }
      }
    });
  });
}
