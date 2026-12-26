import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/collimateurs.dart';
import 'package:phanelie/calcul/developpement.dart' show histogramme;
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/image_lineaire.dart';
import 'package:phanelie/calcul/mesure_lumiere.dart';
import 'package:phanelie/calcul/raw.dart' show exposer;

/// Un sujet sombre (0,09) à droite d'un fond clair (0,72), en 210 × 140 px : il
/// couvre le cercle du spot au collimateur 5, pas au centre.
ImageLineaire imageSujet() {
  final image = imageUniforme(210, 140, 0.72, 0.72, 0.72);
  for (var y = 28; y < 112; y++) {
    image.donnees.fillRange((y * 210 + 126) * 3, (y * 210 + 182) * 3, 0.09);
  }
  return image;
}

PlanLuminance uni(double l) =>
    PlanLuminance.depuis(imageUniforme(210, 140, l, l, l));

void main() {
  final sujet = PlanLuminance.depuis(imageSujet());

  group('PlanLuminance', () {
    test('luminance Rec. 709 de chaque pixel, dans l\'ordre', () {
      final image = imageUniforme(7, 5, 0, 0, 0);
      image.donnees.setAll(0, [1, 0, 0, 0, 1, 0, 0, 0, 1]);
      final p = PlanLuminance.depuis(image);
      expect((p.largeur, p.hauteur, p.valeurs.length), (7, 5, 35));
      for (final (i, l) in [0.2126, 0.7152, 0.0722, 0.0].indexed) {
        expect(p.valeurs[i], closeTo(l, 1e-6));
      }
    });

    test('refuse une image trop petite ou une longueur incohérente', () {
      expect(() => PlanLuminance(6, 5, Float32List(30)), throwsArgumentError);
      expect(() => PlanLuminance(7, 4, Float32List(28)), throwsArgumentError);
      expect(() => PlanLuminance(7, 5, Float32List(34)), throwsArgumentError);
    });
  });

  test('image unie : elle devient gris moyen, quel que soit le mode', () {
    for (final (l, ecart) in [(0.18, 0), (0.72, -6), (0.045, 6)]) {
      for (final mode in ModeMesure.values) {
        for (final place in PlaceSpot.values) {
          for (var i = 0; i < collimateurs.length; i++) {
            final mesure = mesurer(uni(l), mode, i, place: place);
            expect(mesure, closeTo(l, 1e-6), reason: '$mode, $place, $i');
            expect(ecartMesure(mesure), ecart, reason: '$mode, $place, $i');
          }
        }
      }
    }
  });

  test('image noire : l\'écart reste fini', () {
    for (final mode in ModeMesure.values) {
      expect(ecartMesure(mesurer(uni(0), mode, 4)), 22, reason: '$mode');
    }
  });

  group('spot', () {
    test('le cercle fait 4 % du cadre, 9,2 % de sa largeur en 3:2', () {
      final r = rayonSpot(1500, 1000);
      expect(pi * r * r / (1500 * 1000), closeTo(partSpot, 1e-9));
      expect(r / 1500, closeTo(0.0921, 0.0001));
    });

    test('au centre : sur le fond, le sujet sort trop sombre', () {
      final l = mesurer(sujet, ModeMesure.spot, 5);
      expect(l, closeTo(0.72, 1e-6));
      expect(ecartMesure(l), -6);
      expect(etatSujet(0.09, -6), EtatSujet.tropSombre);
    });

    test('au centre : changer de collimateur ne change rien', () {
      for (var i = 0; i < collimateurs.length; i++) {
        final l = mesurer(sujet, ModeMesure.spot, i);
        expect(ecartMesure(l), -6, reason: '$i');
      }
    });

    test('sur le collimateur : le sujet est correct, le fond est brûlé', () {
      final l = mesurer(
        sujet,
        ModeMesure.spot,
        5,
        place: PlaceSpot.collimateur,
      );
      expect(l, closeTo(0.09, 1e-6));
      expect(ecartMesure(l), 3);
      expect(etatSujet(0.09, 3), EtatSujet.correct);
      expect(partsExtremes(imageSujet(), 3).brulee, closeTo(0.84, 1e-9));
    });

    test('dans un angle : seule compte la partie dans l\'image', () {
      for (final (x, y) in [(0.0, 0.0), (1.0, 0.0), (0.0, 1.0), (1.0, 1.0)]) {
        expect(mesureSpot(sujet, x, y), closeTo(0.72, 1e-6));
        // Sur la plus petite image possible, le pixel de l'angle.
        final petite = PlanLuminance.depuis(imageUniforme(7, 5, 1, 1, 1));
        expect(mesureSpot(petite, x, y), closeTo(1, 1e-6));
      }
    });
  });

  group('pondérée centrale', () {
    test('sujet hors du centre : le fond l\'emporte', () {
      final l = mesurer(sujet, ModeMesure.ponderee, 5);
      expect(l, closeTo(0.627, 0.002));
      expect(ecartMesure(l), -5);
    });

    test('le disque central compte pour les trois quarts', () {
      // Le disque et rien d'autre : diamètre d'un tiers de la largeur.
      final image = imageUniforme(210, 140, 0, 0, 0);
      for (var y = 0; y < 140; y++) {
        for (var x = 0; x < 210; x++) {
          if (Point(x + 0.5, y + 0.5).distanceTo(const Point(105, 70)) <= 35) {
            image.donnees.fillRange(
              (y * 210 + x) * 3,
              (y * 210 + x + 1) * 3,
              1,
            );
          }
        }
      }
      expect(mesurePonderee(PlanLuminance.depuis(image)), closeTo(0.75, 1e-6));
    });
  });

  group('évaluative', () {
    test('le collimateur posé sur le sujet éclaircit la photo', () {
      final centre = mesurer(sujet, ModeMesure.evaluative, 4);
      expect(centre, closeTo(0.567, 0.002));
      expect(ecartMesure(centre), -5);
      final droite = mesurer(sujet, ModeMesure.evaluative, 5);
      expect(droite, closeTo(0.401, 0.002));
      expect(ecartMesure(droite), -3);
    });

    test('chaque collimateur a sa zone', () {
      // Trente-cinq zones de luminances différentes, à moins de 1 IL.
      final image = imageUniforme(210, 140, 0, 0, 0);
      for (var y = 0; y < 140; y++) {
        for (var x = 0; x < 210; x++) {
          final zone = y ~/ 28 * zonesLargeur + x ~/ 30;
          image.donnees.fillRange(
            (y * 210 + x) * 3,
            (y * 210 + x + 1) * 3,
            0.2 + zone * 0.005,
          );
        }
      }
      final p = PlanLuminance.depuis(image);
      expect({
        for (var i = 0; i < collimateurs.length; i++)
          mesurer(p, ModeMesure.evaluative, i),
      }, hasLength(collimateurs.length));
    });

    test(
      'un soleil dans un coin : plafonné à 2 IL au-dessus de la médiane',
      () {
        final image = imageUniforme(210, 140, 0.18, 0.18, 0.18);
        for (var y = 0; y < 28; y++) {
          image.donnees.fillRange(y * 210 * 3, (y * 210 + 30) * 3, 16);
        }
        final l = mesurer(
          PlanLuminance.depuis(image),
          ModeMesure.evaluative,
          4,
        );
        expect(l, closeTo(0.18 * pow(2, 2 / 42), 0.001));
        expect(ecartMesure(l), 0);
      },
    );
  });

  test('cible : le sujet, le fond, ou les deux au bord du sujet', () {
    // Le sujet va de 0,6 à 0,87 de la largeur.
    Cible cible(double x, double rayon) =>
        cibleVisee(sujet, x, 0.5, rayon: rayon, seuil: 0.25);
    final cercle = rayonSpot(3, 2) / 3;
    for (final (i, point, spot) in [
      (3, Cible.fond, Cible.fond),
      (4, Cible.fond, Cible.fond),
      (5, Cible.sujet, Cible.sujet),
    ]) {
      expect(cible(collimateurs[i].x, 0.02), point, reason: '$i');
      expect(cible(collimateurs[i].x, cercle), spot, reason: '$i');
    }
    // Près du bord, le point est sur le fond, le cercle déborde sur le sujet.
    expect(cible(0.57, 0.02), Cible.fond);
    expect(cible(0.57, cercle), Cible.bord);
    expect(cible(0.6, 0.02), Cible.bord);
  });

  test('correction et exposition mémorisée', () {
    expect(ecartApplique(-6, correction: 6), 0);
    expect(ecartApplique(-6, memorisee: 3), 3);
    expect(ecartApplique(-6, memorisee: 3, correction: -1), 2);
  });

  test('vitesse en A / Av : 1/125 au départ, puis l\'écart ; butées', () {
    for (final (ecart, vitesse) in [
      (-5, '1/125'),
      (-2, '1/60'),
      (-6, '1/160'),
      (3, '1/20'),
    ]) {
      expect(vitesses[vitesseEnAv(ecart, -5)], vitesse, reason: '$ecart');
    }
    expect(vitesseEnAv(-16, 8), 0);
    expect(vitesseEnAv(40, -8), Reglage.vitesse.indexMax);
  });

  test('état du sujet : correct à 1 IL près du gris moyen', () {
    for (final (l, ecart, etat) in [
      (0.18, 0, EtatSujet.correct),
      (0.18, 3, EtatSujet.correct),
      (0.18, 4, EtatSujet.tropClair),
      (0.18, -3, EtatSujet.correct),
      (0.18, -4, EtatSujet.tropSombre),
      (0.72, -3, EtatSujet.correct),
      (0.72, -2, EtatSujet.tropClair),
      (0.0, 9, EtatSujet.tropSombre),
    ]) {
      expect(etatSujet(l, ecart), etat, reason: '$l, $ecart');
    }
  });

  group('parts sans détail', () {
    test('brûlé : un seul canal au blanc suffit', () {
      final rouge = imageUniforme(10, 10, 0.5, 0.1, 0.1);
      expect(partsExtremes(rouge, 2).brulee, 0);
      expect(partsExtremes(rouge, 3).brulee, 1);
    });

    test('bouché : la première classe de l\'histogramme', () {
      final degrade = imageDegrade(1000, 1);
      for (final ecart in [-9, -4, 0, 4, 9]) {
        final classes = histogramme(exposer(degrade, ecart)).luminance;
        final parts = partsExtremes(degrade, ecart);
        expect(classes.first, greaterThan(0));
        expect(parts.bouchee, classes.first / 1000, reason: '$ecart');
      }
    });
  });

  group('viser le sujet', () {
    const scene = SceneDecouverte(
      largeur: 1440,
      hauteur: 960,
      sujet: Point(720, 480),
      largeurCadre: 960,
      collimateurDepart: 5,
    );

    test('le collimateur choisi tombe sur le sujet', () {
      for (final (i, c) in collimateurs.indexed) {
        final cadre = scene.cadreSurSujet(i);
        expect(
          (cadre.width, cadre.height),
          (960, 640),
          reason: '(${c.x}, ${c.y})',
        );
        expect(
          cadre.left + c.x * cadre.width,
          closeTo(720, 1),
          reason: '(${c.x}, ${c.y})',
        );
        expect(
          cadre.top + c.y * cadre.height,
          closeTo(480, 1),
          reason: '(${c.x}, ${c.y})',
        );
      }
    });

    test('le cadre ne sort pas de la photo', () {
      const bord = SceneDecouverte(
        largeur: 1440,
        hauteur: 960,
        sujet: Point(100, 900),
        largeurCadre: 960,
        collimateurDepart: 5,
      );
      expect(
        bord.cadreSurSujet(collimateurCentral),
        const Rectangle<double>(0, 320, 960, 640),
      );
    });
  });

  test('Défi : la plage à un tiers d\'IL près, et le fichier tel quel', () {
    const scene = SceneMesure(
      id: SceneMesureId.neige,
      correctionDuFichier: 4,
      plageMin: 3,
      plageMax: 5,
    );
    expect(
      [
        for (var c = -9; c <= 9; c++)
          if (scene.accepte(c)) c,
      ],
      [2, 3, 4, 5, 6],
    );
    expect([scene.ecart(0), scene.ecart(4), scene.ecart(6)], [-4, 0, 2]);
  });

  test('Défi : la réponse, et ce que vaut chaque correction', () {
    const eclaircir = SceneMesure(
      id: SceneMesureId.neige,
      correctionDuFichier: 4,
      plageMin: 3,
      plageMax: 5,
    );
    const assombrir = SceneMesure(
      id: SceneMesureId.animalNoir,
      correctionDuFichier: -6,
      plageMin: -2,
      plageMax: -2,
    );
    expect((eclaircir.reponse, assombrir.reponse), (4, -2));

    const mauvais = VerdictCorrection.mauvaisSens;
    const peu = VerdictCorrection.tropPeu;
    const bonne = VerdictCorrection.bonne;
    const trop = VerdictCorrection.trop;
    expect(
      [for (var c = -9; c <= 9; c++) eclaircir.verdict(c)],
      [
        ...List.filled(9, mauvais), // −9 à −1
        ...[peu, peu], // 0 et +1
        ...List.filled(5, bonne), // +2 à +6
        ...[trop, trop, trop], // +7 à +9
      ],
    );
    expect(
      [for (var c = -9; c <= 9; c++) assombrir.verdict(c)],
      [
        ...List.filled(6, trop), // −9 à −4
        ...[bonne, bonne, bonne], // −3 à −1
        peu, // 0
        ...List.filled(9, mauvais), // +1 à +9
      ],
    );
  });
}
