import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/composition.dart';

/// Image de référence : 3000 × 2000 px.
final imageRef = Rectangle<double>(0, 0, 3000, 2000);

Rectangle<double> rect(double l, double t, double w, double h) =>
    Rectangle<double>(l, t, w, h);

void attendreRectangle(
  Rectangle<double> obtenu,
  double left,
  double top,
  double width,
  double height, {
  double tolerance = 0.01,
}) {
  expect(obtenu.left, closeTo(left, tolerance), reason: 'left');
  expect(obtenu.top, closeTo(top, tolerance), reason: 'top');
  expect(obtenu.width, closeTo(width, tolerance), reason: 'width');
  expect(obtenu.height, closeTo(height, tolerance), reason: 'height');
}

void attendrePoint(Point<double> obtenu, double x, double y) {
  expect(obtenu.x, closeTo(x, 0.01), reason: 'x');
  expect(obtenu.y, closeTo(y, 0.01), reason: 'y');
}

void main() {
  group('FormatCadre', () {
    test('rapports largeur / hauteur', () {
      expect(FormatCadre.troisDeux.rapport, closeTo(1.5, 1e-4));
      expect(FormatCadre.quatreTiers.rapport, closeTo(1.3333, 1e-4));
      expect(FormatCadre.carre.rapport, closeTo(1, 1e-4));
      expect(FormatCadre.seizeNeuf.rapport, closeTo(1.7778, 1e-4));
    });
  });

  group('diagonale', () {
    test('image 3000 × 2000 : √13 000 000 ≈ 3605,55', () {
      expect(diagonale(imageRef), closeTo(3605.55, 0.01));
    });
  });

  group('contraindreCadre — cadre maximal', () {
    test('3:2 : toute l\'image', () {
      attendreRectangle(
        contraindreCadre(imageRef, imageRef, FormatCadre.troisDeux),
        0,
        0,
        3000,
        2000,
      );
    });

    test('1:1 : w = min(3000, 2000 × 1) = 2000, centré', () {
      attendreRectangle(
        contraindreCadre(imageRef, imageRef, FormatCadre.carre),
        500,
        0,
        2000,
        2000,
      );
    });

    test('16:9 : h = 3000 × 9/16 = 1687,5 ; top = 1000 − 843,75', () {
      attendreRectangle(
        contraindreCadre(imageRef, imageRef, FormatCadre.seizeNeuf),
        0,
        156.25,
        3000,
        1687.5,
      );
    });

    test('4:3 : w = 2000 × 4/3 ≈ 2666,67 ; left = 1500 − 1333,33', () {
      attendreRectangle(
        contraindreCadre(imageRef, imageRef, FormatCadre.quatreTiers),
        166.67,
        0,
        2666.67,
        2000,
      );
    });

    test('image verticale 2000 × 3000, 16:9 : h = 1125 ; top = 937,5', () {
      final image = rect(0, 0, 2000, 3000);
      attendreRectangle(
        contraindreCadre(image, image, FormatCadre.seizeNeuf),
        0,
        937.5,
        2000,
        1125,
      );
    });

    test('image dont l\'origine n\'est pas (0, 0), 1:1', () {
      // w = 2000 ; centre (1600, 1050) ; left = 600 ; top = 50.
      final image = rect(100, 50, 3000, 2000);
      attendreRectangle(
        contraindreCadre(image, image, FormatCadre.carre),
        600,
        50,
        2000,
        2000,
      );
    });

    test('cadre plus grand que l\'image : ramené au maximum', () {
      // Centre (1500, 1000) ; w = min(6000, 3000) = 3000.
      attendreRectangle(
        contraindreCadre(
          rect(-1500, -1000, 6000, 4000),
          imageRef,
          FormatCadre.troisDeux,
        ),
        0,
        0,
        3000,
        2000,
      );
    });
  });

  group('contraindreCadre — déplacement et format', () {
    test('cadre déjà valide : inchangé (idempotence)', () {
      final cadre = rect(900, 600, 1200, 800);
      final une = contraindreCadre(cadre, imageRef, FormatCadre.troisDeux);
      attendreRectangle(une, 900, 600, 1200, 800);
      final deux = contraindreCadre(une, imageRef, FormatCadre.troisDeux);
      attendreRectangle(deux, 900, 600, 1200, 800);
    });

    test('butée droite et bas', () {
      attendreRectangle(
        contraindreCadre(
          rect(2500, 1500, 1200, 800),
          imageRef,
          FormatCadre.troisDeux,
        ),
        1800,
        1200,
        1200,
        800,
      );
    });

    test('butée gauche et haut', () {
      attendreRectangle(
        contraindreCadre(
          rect(-300, -100, 1200, 800),
          imageRef,
          FormatCadre.troisDeux,
        ),
        0,
        0,
        1200,
        800,
      );
    });

    test('changement de format vers 1:1, centre gardé', () {
      attendreRectangle(
        contraindreCadre(
          rect(900, 600, 1200, 800),
          imageRef,
          FormatCadre.carre,
        ),
        900,
        400,
        1200,
        1200,
      );
    });

    test('changement de format vers 16:9 : h = 675 ; top = 662,5', () {
      attendreRectangle(
        contraindreCadre(
          rect(900, 600, 1200, 800),
          imageRef,
          FormatCadre.seizeNeuf,
        ),
        900,
        662.5,
        1200,
        675,
      );
    });

    test('largeurMin : cadre trop petit agrandi autour de son centre', () {
      // Centre (1430, 970) ; w = 600 ; h = 400.
      attendreRectangle(
        contraindreCadre(
          rect(1400, 950, 60, 40),
          imageRef,
          FormatCadre.troisDeux,
          largeurMin: 600,
        ),
        1130,
        770,
        600,
        400,
      );
    });

    test('largeurMin supérieure à l\'image : l\'image prime', () {
      attendreRectangle(
        contraindreCadre(
          rect(1400, 950, 60, 40),
          imageRef,
          FormatCadre.troisDeux,
          largeurMin: 5000,
        ),
        0,
        0,
        3000,
        2000,
      );
    });

    test('largeurMin relative : 20 % de 3000 = 600 px', () {
      final r = contraindreCadre(
        rect(1400, 950, 60, 40),
        imageRef,
        FormatCadre.troisDeux,
        largeurMin: largeurMinRelative * imageRef.width,
      );
      expect(r.width, closeTo(600, 0.01));
    });

    test(
      'le résultat reste dans l\'image et au format, pour les 4 formats',
      () {
        final cadres = [
          rect(-500, -500, 800, 100),
          rect(2800, 1900, 2500, 300),
          rect(1000, 1990, 400, 5),
          imageRef,
        ];
        for (final format in FormatCadre.values) {
          for (final cadre in cadres) {
            final r = contraindreCadre(cadre, imageRef, format);
            expect(r.left, greaterThanOrEqualTo(-1e-6));
            expect(r.top, greaterThanOrEqualTo(-1e-6));
            expect(r.left + r.width, lessThanOrEqualTo(3000 + 1e-6));
            expect(r.top + r.height, lessThanOrEqualTo(2000 + 1e-6));
            expect(r.width / r.height, closeTo(format.rapport, 1e-9));
          }
        }
      },
    );

    test('largeurMin près du bord : agrandi puis repoussé dans l\'image', () {
      // Centre (2980, 1970) ; w = 600 ; h = 400 ;
      // left = 2680 → 3000 − 600 = 2400 ; top = 1770 → 2000 − 400 = 1600.
      attendreRectangle(
        contraindreCadre(
          rect(2950, 1950, 60, 40),
          imageRef,
          FormatCadre.troisDeux,
          largeurMin: 600,
        ),
        2400,
        1600,
        600,
        400,
      );
    });

    test('butée droite et bas, image dont l\'origine n\'est pas (0, 0)', () {
      // Centre (3100, 1900) ; left = 2500 → 100 + 3000 − 1200 = 1900 ;
      // top = 1500 → 50 + 2000 − 800 = 1250.
      attendreRectangle(
        contraindreCadre(
          rect(2500, 1500, 1200, 800),
          rect(100, 50, 3000, 2000),
          FormatCadre.troisDeux,
        ),
        1900,
        1250,
        1200,
        800,
      );
    });
  });

  group('contraindreCadre — erreurs', () {
    test('image de largeur nulle', () {
      expect(
        () => contraindreCadre(
          imageRef,
          rect(0, 0, 0, 2000),
          FormatCadre.troisDeux,
        ),
        throwsArgumentError,
      );
    });

    test('image de hauteur nulle', () {
      expect(
        () => contraindreCadre(
          imageRef,
          rect(0, 0, 3000, 0),
          FormatCadre.troisDeux,
        ),
        throwsArgumentError,
      );
    });

    test('cadre de largeur nulle', () {
      expect(
        () => contraindreCadre(
          rect(100, 100, 0, 100),
          imageRef,
          FormatCadre.troisDeux,
        ),
        throwsArgumentError,
      );
    });

    test('cadre de largeur négative (ramenée à 0 par Rectangle)', () {
      expect(
        () => contraindreCadre(
          rect(100, 100, -50, 100),
          imageRef,
          FormatCadre.troisDeux,
        ),
        throwsArgumentError,
      );
    });
  });

  group('pointsForts', () {
    test('cadre = image : 4 intersections des tiers, dans l\'ordre', () {
      final p = pointsForts(imageRef);
      expect(p, hasLength(4));
      attendrePoint(p[0], 1000, 666.67);
      attendrePoint(p[1], 2000, 666.67);
      attendrePoint(p[2], 1000, 1333.33);
      attendrePoint(p[3], 2000, 1333.33);
    });

    test('cadre décalé', () {
      final p = pointsForts(rect(900, 600, 1200, 800));
      attendrePoint(p[0], 1300, 866.67);
      attendrePoint(p[1], 1700, 866.67);
      attendrePoint(p[2], 1300, 1133.33);
      attendrePoint(p[3], 1700, 1133.33);
    });
  });

  group('distanceAuPointFort', () {
    test('sur un point fort : 0', () {
      expect(
        distanceAuPointFort(Point<double>(1000, 2000 / 3), imageRef),
        closeTo(0, 0.01),
      );
    });

    test('au centre : √(500² + 333,33²) ≈ 600,925', () {
      expect(
        distanceAuPointFort(const Point<double>(1500, 1000), imageRef),
        closeTo(600.925, 0.001),
      );
    });

    test('au coin : √(1000² + 666,67²) ≈ 1201,85', () {
      expect(
        distanceAuPointFort(Point<double>(0, 0), imageRef),
        closeTo(1201.85, 0.01),
      );
    });

    test('point hors du cadre : distance au point fort le plus proche', () {
      // (3000, 2000) → bas-droit (2000, 1333,33) : même distance qu'au coin.
      expect(
        distanceAuPointFort(Point<double>(3000, 2000), imageRef),
        closeTo(1201.85, 0.01),
      );
    });
  });

  group('pointFortAllume', () {
    // Cadre 1200 × 900 : diagonale 1500, seuil 75 ;
    // points forts (400, 300), (800, 300), (400, 600), (800, 600).
    final cadre = rect(0, 0, 1200, 900);

    test('allumé : d = 100 < 180,28 (5 % de 3605,55)', () {
      expect(pointFortAllume(Point<double>(1100, 2000 / 3), imageRef), 0);
    });

    test('juste sous le seuil : d = 74 < 75', () {
      expect(pointFortAllume(Point<double>(474, 300), cadre), 0);
    });

    test('exactement au seuil : d = 75, non allumé (inégalité stricte)', () {
      // 0,05 × 1 500 vaut exactement 75,0 en double.
      expect(seuilPointFort * diagonale(cadre), 75);
      expect(pointFortAllume(Point<double>(475, 300), cadre), isNull);
    });

    test('juste au-dessus du seuil : d = 76 > 75', () {
      expect(pointFortAllume(Point<double>(476, 300), cadre), isNull);
    });

    test('bon index : à 50 px de (800, 600) → bas-droit', () {
      expect(pointFortAllume(Point<double>(760, 630), cadre), 3);
    });

    test('index 1 et 2', () {
      expect(pointFortAllume(Point<double>(810, 290), cadre), 1);
      expect(pointFortAllume(Point<double>(390, 610), cadre), 2);
    });

    test('sujet centré : non allumé (d ≈ 600,93)', () {
      expect(pointFortAllume(Point<double>(1500, 1000), imageRef), isNull);
    });

    test('recadrage qui allume le sujet centré', () {
      // Cadre (300, 200, 1800, 1200) : bas-droit = (1500, 1000).
      final recadre = rect(300, 200, 1800, 1200);
      final sujet = Point<double>(1500, 1000);
      expect(pointFortAllume(sujet, recadre), 3);
      expect(distanceAuPointFort(sujet, recadre), closeTo(0, 0.01));
    });

    test('le seuil dépend du cadre, pas de l\'image', () {
      final point = Point<double>(1100, 600);
      // Cadre = image : d = √(100² + 66,67²) ≈ 120,19 < 180,28.
      expect(pointFortAllume(point, imageRef), 0);
      // Cadre (700, 400, 900, 600) : point fort (1000, 600), d = 100 ;
      // diagonale ≈ 1081,67, seuil ≈ 54,08.
      expect(pointFortAllume(point, rect(700, 400, 900, 600)), isNull);
    });

    test('cadre dégénéré (seuil 0) : jamais allumé, sans erreur', () {
      expect(pointFortAllume(Point<double>(0, 0), rect(0, 0, 0, 0)), isNull);
    });
  });

  group('toucheReussie', () {
    final interet = Point<double>(1500, 1000);

    test('à la limite : √(180² + 240²) = 300 → vrai', () {
      expect(toucheReussie(Point<double>(1680, 1240), interet, 300), isTrue);
    });

    test('manquée : √(200² + 240²) ≈ 312,41 → faux', () {
      expect(toucheReussie(Point<double>(1700, 1240), interet, 300), isFalse);
    });

    test('sur le point d\'intérêt, rayon nul → vrai', () {
      expect(toucheReussie(interet, interet, 0), isTrue);
    });

    test('rayon négatif → faux', () {
      expect(toucheReussie(interet, interet, -1), isFalse);
    });
  });

  group('SceneComposition', () {
    const scene = SceneComposition(
      id: 'substitution',
      largeur: 3000,
      hauteur: 2000,
      pointInteret: Point<double>(2000, 1333),
      attraits: {AttraitRegard.nettete, AttraitRegard.couleur},
      explication: 'Texte de substitution.',
    );

    test('rectangle de l\'image', () {
      attendreRectangle(scene.image, 0, 0, 3000, 2000);
    });

    test('rayon de touche : 10 % de 3605,551 ≈ 360,555', () {
      expect(scene.rayonTouche, closeTo(360.555, 0.001));
    });

    test('touche proche du point d\'intérêt réussie, touche lointaine non', () {
      expect(
        toucheReussie(
          Point<double>(2100, 1400),
          scene.pointInteret,
          scene.rayonTouche,
        ),
        isTrue,
      );
      expect(
        toucheReussie(
          Point<double>(500, 500),
          scene.pointInteret,
          scene.rayonTouche,
        ),
        isFalse,
      );
    });

    test('attraits conservés', () {
      expect(scene.attraits, contains(AttraitRegard.nettete));
      expect(scene.attraits, isNot(contains(AttraitRegard.lignes)));
    });
  });
}
