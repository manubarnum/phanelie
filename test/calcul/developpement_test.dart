import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/developpement.dart';
import 'package:phanelie/calcul/image_lineaire.dart';

ImageLineaire img(int l, int h, List<double> Function(int x, int y) pixel) {
  final d = Float32List(l * h * 3);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < l; x++) {
      d.setAll((y * l + x) * 3, pixel(x, y));
    }
  }
  return ImageLineaire(largeur: l, hauteur: h, donnees: d);
}

ImageLineaire gris(int l, int h, double v) => img(l, h, (_, _) => [v, v, v]);

List<double> px(ImageLineaire i, int x, int y) {
  final p = (y * i.largeur + x) * 3;
  return i.donnees.sublist(p, p + 3);
}

void attenduUniforme(ImageLineaire i, double v, [double tol = 1e-5]) {
  for (final x in i.donnees) {
    expect(x, closeTo(v, tol));
  }
}

const r0 = ReglagesDeveloppement.neutres;

void main() {
  group('Réglages', () {
    test('T1 — réglages neutres : image identique, aucune étape', () {
      final alea = Random(7);
      final src = img(
        6,
        4,
        (_, _) => [
          alea.nextDouble() * 2, // dont des valeurs > 1
          alea.nextDouble() * 2,
          alea.nextDouble() * 2,
        ],
      );
      final etapes = <EtapeDeveloppement>[];
      final res = developper(src, r0, surEtape: etapes.add);
      expect(res.largeur, 6);
      expect(res.hauteur, 4);
      expect(res.donnees, orderedEquals(src.donnees));
      expect(etapes, isEmpty);
    });

    test('cadre plein = neutre', () {
      final r = r0.copieAvec(cadre: const Rectangle<double>(0, 0, 1, 1));
      expect(r.estNeutre(EtapeDeveloppement.recadrage), isTrue);
    });

    test('égalité et copieAvec', () {
      expect(const ReglagesDeveloppement(), r0);
      expect(const ReglagesDeveloppement().hashCode, r0.hashCode);
      expect(r0.copieAvec(expositionTiers: 3), isNot(r0));
      expect(r0.copieAvec(expositionTiers: 3).expositionTiers, 3);
      final cadre = r0.copieAvec(
        cadre: const Rectangle<double>(0, 0, 0.5, 0.5),
      );
      expect(cadre.cadre, isNotNull);
      expect(cadre.copieAvec(sansCadre: true), r0);
      expect(
        r0.copieAvec(
          tsl: {BandeTeinte.rouge: const ReglageTsl(saturation: -1)},
        ),
        r0.copieAvec(
          tsl: {BandeTeinte.rouge: const ReglageTsl(saturation: -1)},
        ),
      );
    });
  });

  group('Exposition', () {
    double expose(double v, int tiers) => px(
      developper(gris(1, 1, v), r0.copieAvec(expositionTiers: tiers)),
      0,
      0,
    )[0];

    test('T2 — +1 IL double les valeurs linéaires', () {
      expect(gainExposition(3), closeTo(2, 1e-12));
      expect(expose(0.2, 3), closeTo(0.4, 1e-5));
    });
    test('T3 — +1/3 IL', () {
      expect(gainExposition(1), closeTo(1.259921, 1e-6));
      expect(expose(0.2, 1), closeTo(0.251984, 1e-5));
    });
    test('T4 — −2 IL (butée)', () {
      expect(gainExposition(-6), closeTo(0.25, 1e-12));
      expect(expose(0.8, -6), closeTo(0.2, 1e-5));
    });
    test('T5 — +2 IL sans écrêtage', () {
      expect(expose(0.5, 6), closeTo(2.0, 1e-5));
    });
    test('T6 — hors bornes', () {
      expect(gainExposition(0), 1);
      expect(() => gainExposition(7), throwsArgumentError);
      expect(() => gainExposition(-7), throwsArgumentError);
      expect(
        () => developper(gris(1, 1, 0.2), r0.copieAvec(expositionTiers: 7)),
        throwsArgumentError,
      );
    });
  });

  group('Balance des blancs et saturation', () {
    test('T7 — saturation 0 : niveaux de gris', () {
      final res = developper(
        img(1, 1, (_, _) => [0.8, 0.4, 0.2]),
        r0.copieAvec(saturation: 0),
      );
      // 0,2126 × 0,8 + 0,7152 × 0,4 + 0,0722 × 0,2 = 0,4706
      for (final v in px(res, 0, 0)) {
        expect(v, closeTo(0.4706, 1e-5));
      }
    });
    test('T8 — réglage = scène : inchangée', () {
      final src = img(1, 1, (_, _) => [0.3, 0.2, 0.1]);
      final a = developper(src, r0, sceneK: 5500);
      final b = developper(src, r0.copieAvec(temperatureK: 3200), sceneK: 3200);
      for (var c = 0; c < 3; c++) {
        expect(px(a, 0, 0)[c], closeTo(src.donnees[c], 1e-6));
        expect(px(b, 0, 0)[c], closeTo(src.donnees[c], 1e-6));
      }
    });
    test('T9 — réglage plus bas que la scène : bleuit', () {
      final p = px(
        developper(
          gris(1, 1, 0.2),
          r0.copieAvec(temperatureK: 3200),
          sceneK: 5500,
        ),
        0,
        0,
      );
      expect(p[2], greaterThan(p[0]));
    });
    test('T10 — réglage plus haut que la scène : orange', () {
      final p = px(
        developper(
          gris(1, 1, 0.2),
          r0.copieAvec(temperatureK: 5500),
          sceneK: 3200,
        ),
        0,
        0,
      );
      expect(p[0], greaterThan(p[2]));
    });
  });

  group('Géométrie et objectif', () {
    test('T11 — recadrage', () {
      final src = img(8, 8, (x, y) {
        final v = (x + 8 * y) / 64;
        return [v, v, v];
      });
      final res = developper(
        src,
        r0.copieAvec(cadre: const Rectangle<double>(0.25, 0.25, 0.5, 0.5)),
      );
      expect(res.largeur, 4);
      expect(res.hauteur, 4);
      expect(px(res, 0, 0)[0], closeTo(0.28125, 1e-6)); // (2 + 16) / 64
      expect(px(res, 3, 3)[0], closeTo(45 / 64, 1e-6)); // source (5, 5)
    });
    test('T12 — cadre invalide', () {
      final src = gris(8, 8, 0.3);
      for (final c in const [
        Rectangle<double>(0.2, 0.2, 0, 0.5), // largeur nulle
        Rectangle<double>(0.6, 0, 0.5, 1), // déborde à droite
        Rectangle<double>(-0.1, 0, 0.5, 0.5), // déborde à gauche
        Rectangle<double>(0, 0.6, 1, 0.5), // déborde en bas
      ]) {
        expect(
          () => developper(src, r0.copieAvec(cadre: c)),
          throwsArgumentError,
        );
      }
    });
    test('T13 — vignetage 0,5', () {
      final res = developper(gris(5, 5, 0.4), r0.copieAvec(vignetage: 0.5));
      expect(px(res, 2, 2)[0], closeTo(0.4, 1e-5)); // centre, r = 0
      expect(px(res, 2, 0)[0], closeTo(0.5, 1e-5)); // r² = 4/8 → × 1,25
      expect(px(res, 0, 0)[0], closeTo(0.6, 1e-5)); // coin, r = 1 → × 1,5
    });
    test('aucun bord étiré : redressement et distorsion agrandissent (E5)', () {
      // Rampe horizontale de 60 × 40 : valeur x / 59.
      final rampe = img(60, 40, (x, _) => [x / 59, x / 59, x / 59]);
      final penchee = developper(rampe, r0.copieAvec(angleDeg: 10));
      // Avant : coin lu hors de la photo, ramené au bord (0 et 0).
      expect(px(penchee, 0, 0)[0], closeTo(0.0593, 1e-4));
      expect(px(penchee, 1, 0)[0], closeTo(0.0727, 1e-4));
      final distordue = developper(rampe, r0.copieAvec(distorsion: 0.3));
      // Avant : 0 et 1 (bords étirés).
      expect(px(distordue, 0, 0)[0], closeTo(0.0471, 1e-4));
      expect(px(distordue, 59, 0)[0], closeTo(0.9529, 1e-4));
      // Distorsion négative : rien ne sort, rien n'est agrandi.
      final barillet = developper(rampe, r0.copieAvec(distorsion: -0.3));
      expect(px(barillet, 30, 20)[0], closeTo(30 / 59, 1e-5));
    });

    test('T14 — distorsion et rotation d\'une image uniforme', () {
      final src = gris(8, 6, 0.3);
      attenduUniforme(developper(src, r0.copieAvec(distorsion: 0.2)), 0.3);
      attenduUniforme(developper(src, r0.copieAvec(distorsion: -0.2)), 0.3);
      attenduUniforme(developper(src, r0.copieAvec(angleDeg: 5)), 0.3);
    });
  });

  group('Tonalités', () {
    test('T15 — niveaux', () {
      expect(niveaux(0.3, 0.1, 0.9), closeTo(0.25, 1e-9)); // 0,2 / 0,8
      expect(niveaux(0.1, 0.1, 0.9), closeTo(0, 1e-9));
      expect(niveaux(0.95, 0.1, 0.9), closeTo(1, 1e-9));
    });
    test('T16 — niveaux invalides', () {
      expect(() => niveaux(0.5, 0.5, 0.5), throwsArgumentError);
      expect(() => niveaux(0.5, 0.9, 0.1), throwsArgumentError);
      expect(
        () => developper(gris(1, 1, 0.2), r0.copieAvec(noir: 0.6, blanc: 0.4)),
        throwsArgumentError,
      );
    });
    test('T17 — courbe identité', () {
      final f = courbeTonalites(courbeIdentite);
      for (var i = 0; i <= 256; i++) {
        expect(f(i / 256), closeTo(i / 256, 1e-9));
      }
    });
    test('T18 — courbe à 3 points', () {
      final f = courbeTonalites(const [
        Point(0.0, 0.0),
        Point(0.5, 0.7),
        Point(1.0, 1.0),
      ]);
      expect(f(0), closeTo(0, 1e-9));
      expect(f(0.5), closeTo(0.7, 1e-9));
      expect(f(1), closeTo(1, 1e-9));
      var precedent = f(0);
      for (var i = 1; i <= 256; i++) {
        final v = f(i / 256);
        expect(v, inInclusiveRange(0, 1));
        expect(v, greaterThanOrEqualTo(precedent - 1e-12));
        precedent = v;
      }
      expect(
        () => courbeTonalites(const [Point(0.0, 0.0)]),
        throwsArgumentError,
      );
      expect(
        () => courbeTonalites(const [
          Point(0.0, 0.0),
          Point(0.5, 0.5),
          Point(0.5, 1.0),
        ]),
        throwsArgumentError,
      );
      expect(
        () => courbeTonalites(const [Point(1.0, 1.0), Point(0.0, 0.0)]),
        throwsArgumentError,
      );
    });
    test('contraste : points fixes, identité à 0, S au-delà', () {
      expect(courbeContraste(0.3, 0), 0.3);
      for (final c in [-1.0, 0.5, 1.0]) {
        expect(courbeContraste(0, c), closeTo(0, 1e-12));
        expect(courbeContraste(0.5, c), closeTo(0.5, 1e-12));
        expect(courbeContraste(1, c), closeTo(1, 1e-12));
      }
      // contraste +1 : exposant 2 → 0,5 × (2 × 0,25)² = 0,125 ; symétrique : 0,875
      expect(courbeContraste(0.25, 1), closeTo(0.125, 1e-12));
      expect(courbeContraste(0.75, 1), closeTo(0.875, 1e-12));
    });
    test('T19 — hautes lumières et ombres', () {
      double applique(double v, {double hl = 0, double ombres = 0}) => px(
        developper(
          gris(1, 1, v),
          r0.copieAvec(hautesLumieres: hl, ombres: ombres),
        ),
        0,
        0,
      )[0];
      expect(applique(2.0, hl: -1), closeTo(1.0, 1e-5)); // t = 1 → gain 2^−1
      expect(applique(1.0, ombres: 1), closeTo(1.0, 1e-5)); // t = 1 → gain 2^0
      expect(applique(0.05, ombres: 1), greaterThan(0.05));
      expect(applique(0.05, hl: -1), lessThan(0.05 + 1e-6));
    });
  });

  group('Couleurs fines et détail', () {
    test('T20 — TSL et vibrance', () {
      final r = r0.copieAvec(
        tsl: {BandeTeinte.rouge: const ReglageTsl(saturation: -1)},
      );
      final rouge = px(developper(img(1, 1, (_, _) => [1, 0, 0]), r), 0, 0);
      expect(rouge[0], closeTo(0.2126, 1e-5));
      expect(rouge[1], closeTo(rouge[0], 1e-5));
      expect(rouge[2], closeTo(rouge[0], 1e-5));
      final bleu = px(developper(img(1, 1, (_, _) => [0, 0, 1]), r), 0, 0);
      expect(bleu[0], closeTo(0, 1e-5));
      expect(bleu[1], closeTo(0, 1e-5));
      expect(bleu[2], closeTo(1, 1e-5));
      attenduUniforme(
        developper(gris(2, 2, 0.5), r0.copieAvec(vibrance: 1)),
        0.5,
      );
    });
    test('TSL : teinte et luminance sans effet sur un gris', () {
      final r = r0.copieAvec(
        tsl: {
          for (final b in BandeTeinte.values)
            b: const ReglageTsl(teinte: 1, luminance: 1),
        },
      );
      attenduUniforme(developper(gris(2, 2, 0.4), r), 0.4);
    });
    test('T21 — netteté et bruit', () {
      attenduUniforme(
        developper(gris(6, 6, 0.3), r0.copieAvec(nettete: 1, bruit: 1)),
        0.3,
      );

      // Marche 0,2 / 0,8 avec un bruit de ±0,02 à graine fixe.
      final alea = Random(1);
      final src = img(16, 8, (x, _) {
        final v = (x < 8 ? 0.2 : 0.8) + (alea.nextDouble() - 0.5) * 0.04;
        return [v, v, v];
      });
      final res = developper(src, r0.copieAvec(bruit: 1));
      double variance(ImageLineaire i, int x0) {
        final v = [
          for (var y = 0; y < 8; y++)
            for (var x = x0; x < x0 + 8; x++) px(i, x, y)[0],
        ];
        final m = v.reduce((a, b) => a + b) / v.length;
        return v.map((e) => (e - m) * (e - m)).reduce((a, b) => a + b) /
            v.length;
      }

      expect(variance(res, 0), lessThan(variance(src, 0)));
      expect(variance(res, 8), lessThan(variance(src, 8)));
      for (var y = 0; y < 8; y++) {
        expect(px(res, 8, y)[0] - px(res, 7, y)[0], greaterThanOrEqualTo(0.5));
      }
    });
  });

  group('Histogramme', () {
    test('T22 — image uniforme : une seule barre', () {
      // 1,055 × 0,18^(1/2,4) − 0,055 = 0,46136 ; × 255 = 117,65 → classe 118
      final h = histogramme(gris(4, 4, 0.18));
      for (final canal in [h.luminance, h.rouge, h.vert, h.bleu]) {
        expect(canal.length, 256);
        expect(canal[118], 16);
        expect(canal.reduce((a, b) => a + b), 16);
      }
    });
    test('T23 — extrêmes', () {
      final h = histogramme(
        img(2, 1, (x, _) => x == 0 ? [0, 0, 0] : [2, 2, 2]),
      );
      for (final canal in [h.luminance, h.rouge, h.vert, h.bleu]) {
        expect(canal[0], 1);
        expect(canal[255], 1);
        expect(canal.reduce((a, b) => a + b), 2);
      }
    });
  });

  group('Chaîne', () {
    test('T24 — ordre des étapes', () {
      final r = r0.copieAvec(
        angleDeg: 1,
        vignetage: 0.1,
        temperatureK: 4000,
        expositionTiers: 1,
        ombres: 0.2,
        contraste: 0.2,
        saturation: 1.2,
        nettete: 0.5,
      );
      final etapes = <EtapeDeveloppement>[];
      developper(gris(6, 6, 0.3), r, surEtape: etapes.add);
      expect(etapes, EtapeDeveloppement.values);
    });
    test('seules les étapes non neutres sont signalées', () {
      final etapes = <EtapeDeveloppement>[];
      developper(
        gris(2, 2, 0.3),
        r0.copieAvec(expositionTiers: 1, saturation: 0),
        surEtape: etapes.add,
      );
      expect(etapes, [
        EtapeDeveloppement.exposition,
        EtapeDeveloppement.couleurs,
      ]);
    });
    test('T25 — matrice de l\'aperçu direct', () {
      const identite = <double>[
        1, 0, 0, 0, 0, //
        0, 1, 0, 0, 0, //
        0, 0, 1, 0, 0, //
        0, 0, 0, 1, 0, //
      ];
      void attendu(List<double> m, List<double> ref) {
        expect(m.length, 20);
        for (var i = 0; i < 20; i++) {
          expect(m[i], closeTo(ref[i], 1e-6), reason: 'indice $i');
        }
      }

      attendu(matriceApercuDirect(r0), identite);
      attendu(matriceApercuDirect(r0.copieAvec(expositionTiers: 3)), const [
        2, 0, 0, 0, 0, //
        0, 2, 0, 0, 0, //
        0, 0, 2, 0, 0, //
        0, 0, 0, 1, 0, //
      ]);
      attendu(matriceApercuDirect(r0.copieAvec(saturation: 0)), const [
        0.2126, 0.7152, 0.0722, 0, 0, //
        0.2126, 0.7152, 0.0722, 0, 0, //
        0.2126, 0.7152, 0.0722, 0, 0, //
        0, 0, 0, 1, 0, //
      ]);
      expect(
        () => matriceApercuDirect(r0.copieAvec(expositionTiers: 7)),
        throwsArgumentError,
      );
    });
  });

  group('Sens du redressement, netteté et tonalités', () {
    test('redressement de 90° : sens horaire à l\'écran', () {
      // 3×3 : seul le pixel (2, 1), milieu du bord droit, vaut 1.
      final src = img(3, 3, (x, y) => x == 2 && y == 1 ? [1, 1, 1] : [0, 0, 0]);
      final res = developper(src, r0.copieAvec(angleDeg: 90));
      expect(px(res, 1, 2)[0], closeTo(1, 1e-5)); // milieu du bord bas
      expect(px(res, 2, 1)[0], closeTo(0, 1e-5));
    });

    test('netteté 1 sur une marche 0,2 / 0,8', () {
      final src = img(
        16,
        8,
        (x, _) => x < 8 ? [0.2, 0.2, 0.2] : [0.8, 0.8, 0.8],
      );
      final res = developper(src, r0.copieAvec(nettete: 1));
      expect(px(res, 0, 4)[0], closeTo(0.2, 1e-5)); // aplat inchangé
      // x = 7 : flou = (6 × 0,2 + 3 × 0,8) / 9 = 0,4 → 0,2 + (0,2 − 0,4) = 0
      expect(px(res, 7, 4)[0], closeTo(0.0, 1e-5));
      // x = 8 : flou = (3 × 0,2 + 6 × 0,8) / 9 = 0,6 → 0,8 + (0,8 − 0,6) = 1
      expect(px(res, 8, 4)[0], closeTo(1.0, 1e-5));
    });

    test('tonalités dans la chaîne : écrêtage à 1, milieu fixe', () {
      final r = r0.copieAvec(contraste: 1);
      double applique(double v) => px(developper(gris(1, 1, v), r), 0, 0)[0];
      expect(applique(2.0), closeTo(1.0, 1e-5)); // borné avant la courbe
      expect(applique(0), closeTo(0, 1e-5));
      // sRGB 0,5 ↔ linéaire ((0,5 + 0,055) / 1,055)^2,4 = 0,214041 ; f(0,5) = 0,5
      expect(applique(0.214041), closeTo(0.214041, 1e-5));
    });
  });
}
