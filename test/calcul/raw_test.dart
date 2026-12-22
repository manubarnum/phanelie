// Tests de l'outil 5 — Du capteur à l'image (RAW).

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/image_lineaire.dart';
import 'package:phanelie/calcul/raw.dart';

/// Valeurs (r, v, b) du pixel (x, y).
List<double> pixel(ImageLineaire image, int x, int y) {
  final i = (y * image.largeur + x) * 3;
  return [image.donnees[i], image.donnees[i + 1], image.donnees[i + 2]];
}

/// Mosaïque 4×4 de test : m(x, y) = (x + 4y) / 16.
Mosaique mosaiqueRampe() =>
    Mosaique(4, 4, Float32List.fromList([for (var k = 0; k < 16; k++) k / 16]));

ImageLineaire gris(double v, {int l = 2, int h = 2}) =>
    imageUniforme(l, h, v, v, v);

void main() {
  group('Courbe sRGB', () {
    test('T1 — sRGB → linéaire', () {
      // (0,555 / 1,055)^2,4 = 0,21404
      expect(srgbVersLineaire(0.5), closeTo(0.21404, 1e-5));
    });

    test('T2 — linéaire → sRGB', () {
      // 1,055 × 0,18^(1/2,4) − 0,055 = 0,46136
      expect(lineaireVersSrgb(0.18), closeTo(0.46136, 1e-5));
    });

    test('T3 — raccord et bornes', () {
      // 0,04045 / 12,92 = 0,0031308
      expect(srgbVersLineaire(0.04045), closeTo(0.0031308, 1e-7));
      expect(srgbVersLineaire(0), closeTo(0, 1e-7));
      expect(srgbVersLineaire(1), closeTo(1, 1e-7));
      expect(lineaireVersSrgb(0), closeTo(0, 1e-7));
      expect(lineaireVersSrgb(1), closeTo(1, 1e-7));
      // Entrée bornée à [0, 1].
      expect(lineaireVersSrgb(-0.5), closeTo(0, 1e-7));
      expect(lineaireVersSrgb(1.7), closeTo(1, 1e-7));
    });

    test('T4 — gamma ∘ linéarisation = identité sur les 256 codes', () {
      final rgba = Uint8List(256 * 4);
      for (var x = 0; x < 256; x++) {
        rgba[x * 4] = x;
        rgba[x * 4 + 1] = x;
        rgba[x * 4 + 2] = x;
        rgba[x * 4 + 3] = 255;
      }
      final retour = versRgba8(
        appliquerGamma(lineariser(imageDepuisRgba8(rgba, 256, 1))),
      );
      expect(retour, equals(rgba));
    });

    test('table sRGB : un niveau d’écart au plus, sans puissance', () {
      var ecarts = 0;
      for (var i = 0; i <= 100000; i++) {
        final l = i / 100000;
        final exact = (lineaireVersSrgb(l) * 255).round();
        final d = (octetSrgb(l) - exact).abs();
        expect(d, lessThanOrEqualTo(1), reason: 'l = $l');
        if (d > 0) ecarts++;
      }
      // Moins de 1 % des valeurs à un niveau d'écart.
      expect(ecarts, lessThan(1000));
      expect(octetSrgb(0), 0);
      expect(octetSrgb(1), 255);
      expect(octetSrgb(-0.2), 0);
      expect(octetSrgb(1.7), 255);
      // Même image que versRgba8(appliquerGamma(…)), à un niveau près.
      final image = ImageLineaire(
        largeur: 3,
        hauteur: 1,
        donnees: Float32List.fromList([
          0,
          0.002,
          0.01,
          0.18,
          0.5,
          0.9,
          1.4,
          1,
          -1,
        ]),
      );
      final attendu = versRgba8(appliquerGamma(image));
      final obtenu = versRgba8Srgb(image);
      for (var i = 0; i < attendu.length; i++) {
        expect((obtenu[i] - attendu[i]).abs(), lessThanOrEqualTo(1));
      }
    });

    test('T5 — dosage de gamma', () {
      final image = gris(0.18);
      expect(appliquerGamma(image, dosage: 0).donnees[0], closeTo(0.18, 1e-5));
      // (0,18 + 0,46136) / 2 = 0,32068
      expect(
        appliquerGamma(image, dosage: 0.5).donnees[0],
        closeTo(0.32068, 1e-5),
      );
      expect(appliquerGamma(image).donnees[0], closeTo(0.46136, 1e-5));
      expect(() => appliquerGamma(image, dosage: 1.5), throwsArgumentError);
      expect(() => appliquerGamma(image, dosage: -0.1), throwsArgumentError);
    });

    test('gamma sur des valeurs hors de [0, 1]', () {
      // sRGB(l) est bornée : 1,5 → 1 ; −0,1 → 0.
      expect(appliquerGamma(gris(1.5)).donnees[0], closeTo(1, 1e-6));
      expect(appliquerGamma(gris(-0.1)).donnees[0], closeTo(0, 1e-6));
      // Dosage 0,5 : 0,5 × 1,5 + 0,5 × 1 = 1,25.
      expect(
        appliquerGamma(gris(1.5), dosage: 0.5).donnees[0],
        closeTo(1.25, 1e-6),
      );
    });
  });

  group('Exposition et quantification', () {
    test('T6 — gainTiers', () {
      expect(gainTiers(3), closeTo(2, 1e-5));
      expect(gainTiers(4), closeTo(2.51984, 1e-5)); // 2^(4/3)
      expect(gainTiers(-6), closeTo(0.25, 1e-5));
      expect(gainTiers(0), closeTo(1, 1e-5));
    });

    test('exposer ne borne pas les valeurs', () {
      // 0,9 × 2 = 1,8 (> 1, conservé)
      expect(exposer(gris(0.9), 3).donnees[0], closeTo(1.8, 1e-6));
      expect(exposer(gris(0.9), 0).donnees[0], closeTo(0.9, 1e-6));
    });

    test('T7 — quantification à 8, 12 et 14 bits', () {
      final image = gris(0.1234);
      // round(0,1234 × 255) = 31 ; × 4095 → 505 ; × 16383 → 2022
      expect(quantifier(image, 8).donnees[0], closeTo(31 / 255, 1e-6));
      expect(quantifier(image, 12).donnees[0], closeTo(505 / 4095, 1e-6));
      expect(quantifier(image, 14).donnees[0], closeTo(2022 / 16383, 1e-6));
    });

    test('T8 — quantification, bornes', () {
      expect(quantifier(gris(-0.1), 8).donnees[0], closeTo(0, 1e-6));
      expect(quantifier(gris(1.5), 8).donnees[0], closeTo(1, 1e-6));
      // 0,4 × 255 = 102 exactement
      expect(quantifier(gris(0.4), 8).donnees[0], closeTo(0.4, 1e-6));
      // Blanc à 2 : 1,5 est conservé (au pas près), 2,3 est écrêté à 2.
      expect(
        quantifier(gris(1.5), 14, blanc: 2).donnees[0],
        closeTo(1.5, 2 / 16383),
      );
      expect(quantifier(gris(2.3), 14, blanc: 2).donnees[0], closeTo(2, 1e-6));
    });

    test('T9 — erreurs', () {
      expect(() => quantifier(gris(0.5), 10), throwsArgumentError);
      expect(() => quantifier(gris(0.5), 8, blanc: 0), throwsArgumentError);
    });
  });

  group('Matrice de Bayer', () {
    test('T10 — motif RGGB', () {
      expect(couleurBayer(0, 0), CouleurBayer.rouge);
      expect(couleurBayer(1, 0), CouleurBayer.vert);
      expect(couleurBayer(0, 1), CouleurBayer.vert);
      expect(couleurBayer(1, 1), CouleurBayer.bleu);
      expect(couleurBayer(2, 2), CouleurBayer.rouge);
    });

    test('T11 — répartition sur 256×256', () {
      final compte = {for (final c in CouleurBayer.values) c: 0};
      for (var y = 0; y < 256; y++) {
        for (var x = 0; x < 256; x++) {
          final c = couleurBayer(x, y);
          compte[c] = compte[c]! + 1;
        }
      }
      // 65 536 photosites : 25 % rouge, 50 % vert, 25 % bleu.
      expect(compte[CouleurBayer.rouge], 16384);
      expect(compte[CouleurBayer.vert], 32768);
      expect(compte[CouleurBayer.bleu], 16384);
    });

    test('T12 — mosaïque d\'une image uniforme 2×2', () {
      final m = mosaique(imageUniforme(2, 2, 0.1, 0.2, 0.3));
      expect(m.largeur, 2);
      expect(m.hauteur, 2);
      final attendu = [0.1, 0.2, 0.2, 0.3];
      for (var i = 0; i < 4; i++) {
        expect(m.valeurs[i], closeTo(attendu[i], 1e-6));
      }
    });

    test('vues gris et colorisée', () {
      final m = Mosaique(2, 2, Float32List.fromList([0.1, 0.2, 0.3, 0.4]));
      final vueGris = mosaiqueEnGris(m);
      for (final v in pixel(vueGris, 1, 1)) {
        expect(v, closeTo(0.4, 1e-6));
      }
      final couleur = mosaiqueColorisee(m);
      final attendus = {
        (0, 0): [0.1, 0.0, 0.0], // rouge
        (1, 0): [0.0, 0.2, 0.0], // vert
        (0, 1): [0.0, 0.3, 0.0], // vert
        (1, 1): [0.0, 0.0, 0.4], // bleu
      };
      attendus.forEach((position, rvb) {
        final p = pixel(couleur, position.$1, position.$2);
        for (var c = 0; c < 3; c++) {
          expect(p[c], closeTo(rvb[c], 1e-6));
        }
      });
    });

    test('Mosaique : longueur incohérente → erreur', () {
      expect(() => Mosaique(2, 2, Float32List(3)), throwsArgumentError);
    });
  });

  group('Dématriçage', () {
    test('T13 — image uniforme inchangée, deux méthodes', () {
      final m = mosaique(imageUniforme(8, 8, 0.2, 0.5, 0.8));
      for (final methode in Dematricage.values) {
        final image = dematricer(m, methode);
        for (var y = 0; y < 8; y++) {
          for (var x = 0; x < 8; x++) {
            final p = pixel(image, x, y);
            expect(p[0], closeTo(0.2, 1e-6));
            expect(p[1], closeTo(0.5, 1e-6));
            expect(p[2], closeTo(0.8, 1e-6));
          }
        }
      }
    });

    test('T14 — bilinéaire, intérieur', () {
      final p = pixel(
        dematricer(mosaiqueRampe(), Dematricage.bilineaire),
        1,
        1,
      );
      // R = (0+2+8+10)/4/16 ; V = (1+4+6+9)/4/16 ; B = 5/16 → 0,3125
      expect(p[0], closeTo(0.3125, 1e-6));
      expect(p[1], closeTo(0.3125, 1e-6));
      expect(p[2], closeTo(0.3125, 1e-6));
    });

    test('T15 — bilinéaire, coin (moyenne des voisins existants)', () {
      final p = pixel(
        dematricer(mosaiqueRampe(), Dematricage.bilineaire),
        0,
        0,
      );
      expect(p[0], closeTo(0, 1e-6));
      expect(p[1], closeTo(0.15625, 1e-6)); // (1 + 4) / 2 / 16
      expect(p[2], closeTo(0.3125, 1e-6)); // 5 / 16
    });

    test('T16 — fausses couleurs sur des rayures de période 2', () {
      final image = dematricer(
        mosaique(imageRayures(4, 4, 2)),
        Dematricage.bilineaire,
      );
      final p = pixel(image, 2, 2);
      // (1 ; 0,5 ; 0) au lieu de (1 ; 1 ; 1)
      expect(p[0], closeTo(1, 1e-6));
      expect(p[1], closeTo(0.5, 1e-6));
      expect(p[2], closeTo(0, 1e-6));
    });

    test('plus proche voisin sur un bloc 2×2', () {
      final m = Mosaique(2, 2, Float32List.fromList([0.1, 0.2, 0.3, 0.4]));
      final image = dematricer(m, Dematricage.plusProcheVoisin);
      // Rouge = 0,1 et bleu = 0,4 partout ; vert = photosite vert de la ligne.
      final vertAttendu = {(0, 0): 0.2, (1, 0): 0.2, (0, 1): 0.3, (1, 1): 0.3};
      vertAttendu.forEach((position, vert) {
        final p = pixel(image, position.$1, position.$2);
        expect(p[0], closeTo(0.1, 1e-6));
        expect(p[1], closeTo(vert, 1e-6));
        expect(p[2], closeTo(0.4, 1e-6));
      });
    });

    test('T17 — multiplicateurs, dimensions', () {
      final image = appliquerMultiplicateurs(
        imageUniforme(2, 2, 0.2, 0.4, 0.1),
        (r: 2.0, g: 1.0, b: 0.5),
      );
      final p = pixel(image, 1, 1);
      expect(p[0], closeTo(0.4, 1e-6));
      expect(p[1], closeTo(0.4, 1e-6));
      expect(p[2], closeTo(0.05, 1e-6));
      // Sans écrêtage : 0,8 × 2 = 1,6.
      expect(
        appliquerMultiplicateurs(gris(0.8), (
          r: 2.0,
          g: 1.0,
          b: 1.0,
        )).donnees[0],
        closeTo(1.6, 1e-6),
      );
      // Dimension impaire ou < 2 → erreur.
      expect(() => mosaique(gris(0.5, l: 3, h: 4)), throwsArgumentError);
      expect(() => mosaique(gris(0.5, l: 4, h: 3)), throwsArgumentError);
      expect(
        () =>
            dematricer(Mosaique(3, 4, Float32List(12)), Dematricage.bilineaire),
        throwsArgumentError,
      );
      expect(
        () => dematricer(
          Mosaique(1, 1, Float32List(1)),
          Dematricage.plusProcheVoisin,
        ),
        throwsArgumentError,
      );
    });

    test('plus proche voisin au-delà du premier bloc', () {
      final image = dematricer(mosaiqueRampe(), Dematricage.plusProcheVoisin);
      // m(x, y) = (x + 4y) / 16.
      // (2,2) rouge, bloc (2,2) : R = m(2,2) ; V = m(3,2) ; B = m(3,3).
      final a = pixel(image, 2, 2);
      expect(a[0], closeTo(10 / 16, 1e-6));
      expect(a[1], closeTo(11 / 16, 1e-6));
      expect(a[2], closeTo(15 / 16, 1e-6));
      // (3,1) bleu, bloc (2,0) : R = m(2,0) ; V = m(2,1) ; B = m(3,1).
      final b = pixel(image, 3, 1);
      expect(b[0], closeTo(2 / 16, 1e-6));
      expect(b[1], closeTo(6 / 16, 1e-6));
      expect(b[2], closeTo(7 / 16, 1e-6));
      // (1,2) vert, bloc (0,2) : R = m(0,2) ; V = m(1,2) ; B = m(1,3).
      final c = pixel(image, 1, 2);
      expect(c[0], closeTo(8 / 16, 1e-6));
      expect(c[1], closeTo(9 / 16, 1e-6));
      expect(c[2], closeTo(13 / 16, 1e-6));
    });

    test('bilinéaire sur un photosite vert (bord et intérieur)', () {
      final image = dematricer(mosaiqueRampe(), Dematricage.bilineaire);
      // (1,0), bord haut : R = (0 + 2) / 2 / 16 ; V = 1/16 ; B = 5/16 (seul).
      final bord = pixel(image, 1, 0);
      expect(bord[0], closeTo(0.0625, 1e-6));
      expect(bord[1], closeTo(0.0625, 1e-6));
      expect(bord[2], closeTo(0.3125, 1e-6));
      // (2,1) : R = (2 + 10) / 2 / 16 ; V = 6/16 ; B = (5 + 7) / 2 / 16.
      final interieur = pixel(image, 2, 1);
      expect(interieur[0], closeTo(0.375, 1e-6));
      expect(interieur[1], closeTo(0.375, 1e-6));
      expect(interieur[2], closeTo(0.375, 1e-6));
    });
  });

  group('Bruit', () {
    test('T18 — reproductible, nul à écart-type 0, moyenne conservée', () {
      final image = gris(0.5, l: 256, h: 256);
      final a = ajouterBruit(image, ecartType: 0.01, graine: 7);
      final b = ajouterBruit(image, ecartType: 0.01, graine: 7);
      expect(a.donnees, equals(b.donnees));

      final autre = ajouterBruit(image, ecartType: 0.01, graine: 8);
      expect(autre.donnees, isNot(equals(a.donnees)));

      final sansBruit = ajouterBruit(image, ecartType: 0);
      expect(sansBruit.donnees, equals(image.donnees));

      final bruitee = ajouterBruit(image, ecartType: 0.01);
      var somme = 0.0;
      for (final v in bruitee.donnees) {
        somme += v;
      }
      final moyenne = somme / bruitee.donnees.length;
      expect(moyenne, closeTo(0.5, 1e-3));

      // Cas ajouté : l'écart-type mesuré est proche de celui demandé.
      var carres = 0.0;
      for (final v in bruitee.donnees) {
        carres += (v - moyenne) * (v - moyenne);
      }
      final ecartType = math.sqrt(carres / bruitee.donnees.length);
      expect(ecartType, closeTo(0.01, 1e-3));

      expect(() => ajouterBruit(image, ecartType: -1), throwsArgumentError);
    });
  });

  group('RAW contre JPEG', () {
    test('margeRawTiers = 1 IL', () {
      expect(margeRawTiers, 3);
      expect(gainTiers(margeRawTiers), closeTo(2, 1e-9));
    });

    test('T19 — RAW : nuage récupéré', () {
      // 0,6 × 2,51984 = 1,5119 < 2 → revient à 0,6000 après −4 tiers.
      final raw = simulerRaw(gris(0.6), 4);
      expect(raw.donnees[0], closeTo(1.5119, 2e-4));
      expect(exposer(raw, -4).donnees[0], closeTo(0.6, 1e-4));
    });

    test('T20 — RAW : au-delà de la marge', () {
      // 0,9 × 2,51984 = 2,268 > 2 → écrêté à 2 ; 2 × 0,39685 = 0,7937.
      final raw = simulerRaw(gris(0.9), 4);
      expect(raw.donnees[0], closeTo(2, 1e-6));
      expect(exposer(raw, -4).donnees[0], closeTo(0.7937, 1e-4));
    });

    test('T21 — JPEG écrêté : détail perdu', () {
      // Les deux valeurs sont écrêtées à 1 ; 1 × 2^(−4/3) = 0,39685.
      final a = exposer(simulerJpeg(gris(0.6), 4), -4).donnees[0];
      final b = exposer(simulerJpeg(gris(0.9), 4), -4).donnees[0];
      expect(a, closeTo(0.39685, 1e-4));
      expect(b, closeTo(0.39685, 1e-4));
      expect(a, closeTo(b, 1e-9));
    });

    test('T22 — ombres remontées de +2 IL', () {
      // Scène 0,2 à −6 tiers : 0,05.
      // JPEG : sRGB(0,05) = 0,24780 → code round(63,19) = 63
      //        → linéaire ≈ 0,04970 → × 4 ≈ 0,1988.
      final jpeg = exposer(simulerJpeg(gris(0.2), -6), 6).donnees[0];
      expect(jpeg, closeTo(0.1988, 5e-4));
      // RAW : round(0,05 / 2 × 16383) = 410 → 410 / 16383 × 2 × 4 = 0,2002.
      final raw = exposer(simulerRaw(gris(0.2), -6), 6).donnees[0];
      expect(raw, closeTo(410 / 16383 * 2 * 4, 1e-4));
      // Le RAW est plus proche de la scène que le JPEG.
      expect((raw - 0.2).abs(), lessThan((jpeg - 0.2).abs()));
    });

    test('T23 — postérisation du JPEG sous-exposé', () {
      final scene = imageDegrade(256, 1);
      Set<double> distinctes(ImageLineaire image) => {
        for (var i = 0; i < image.donnees.length; i += 3) image.donnees[i],
      };
      // JPEG : codes 0 à round(0,53710 × 255) = 137 → au plus 138 valeurs.
      final jpeg = distinctes(simulerJpeg(scene, -6));
      expect(jpeg.length, lessThanOrEqualTo(138));
      expect(jpeg.length, greaterThan(100));
      // RAW : écart entre voisins 0,25/255 ≈ 8 pas de 2/16383 → 256 valeurs.
      expect(distinctes(simulerRaw(scene, -6)).length, 256);
    });

    test('bruit : même graine → même résultat ; JPEG borné à [0, 1]', () {
      final scene = gris(0.95, l: 8, h: 8);
      final a = simulerRaw(scene, -6, bruit: 0.002);
      final b = simulerRaw(scene, -6, bruit: 0.002);
      expect(a.donnees, equals(b.donnees));
      final jpeg = simulerJpeg(scene, 4, bruit: 0.05);
      for (final v in jpeg.donnees) {
        expect(v, inInclusiveRange(0, 1));
      }
    });
  });

  group('courbeTonale', () {
    test('gris moyen 18 % : 46 sans courbe, 118 avec (sur 255)', () {
      expect((courbeTonale(0.18, 0) * 255).round(), 46);
      expect((courbeTonale(0.18, 1) * 255).round(), 118);
      expect(courbeTonale(0.18, 1), closeTo(lineaireVersSrgb(0.18), 1e-12));
    });

    test('dosage hors de [0, 1] refusé', () {
      expect(() => courbeTonale(0.5, 1.1), throwsArgumentError);
    });
  });

  group('pages de l’écran', () {
    test('photosites : gris écrêté, saturés hachurés', () {
      final scene = imageUniforme(4, 4, 0.4, 0.4, 0.4);
      final ok = photositesGris(scene, 0);
      expect(ok.donnees[0], closeTo(0.4, 1e-6));
      expect(partSatureeGris(scene, 0), 0);
      // Saturation au blanc du RAW (2), comme à la page 6 (E1) : +6 tiers
      // (1,6) dépasse le blanc de l'écran sans saturer ; +7 tiers (2,016)
      // sature.
      expect(partSatureeGris(scene, 3), 0);
      expect(partSatureeGris(scene, 6), 0);
      expect(partSatureeGris(scene, 7), 1);
      final blanc = photositesGris(scene, 6);
      expect(blanc.donnees.sublist(0, 3), [1, 1, 1]); // blanc, sans hachures
      final sature = photositesGris(scene, 7);
      // (0,0) rayure rouge, (2,0) rayure blanche.
      expect(sature.donnees.sublist(0, 3), [1, 0, 0]);
      expect(sature.donnees.sublist(6, 9), [1, 1, 1]);
      final brut = photositesGris(scene, 7, marquer: false);
      expect(brut.donnees.sublist(0, 3), [1, 1, 1]);
    });

    test('dégradé des ombres : paliers selon les bits', () {
      int paliers(int bits) => degradeOmbres(bits).donnees.toSet().length;
      expect(paliers(8), lessThanOrEqualTo(5));
      expect(paliers(12), greaterThan(50));
      expect(paliers(14), greaterThan(200));
      final d = degradeOmbres(14).donnees;
      expect(d.first, 0);
      // Dernier code des ombres sur 14 bits : 255 (plafond).
      expect(d.last, closeTo(255 / 16383 * 64, 1e-6));
    });

    test('dégradé des ombres : autant de paliers que de niveaux annoncés, '
        'pour chaque codage', () {
      for (final n in NiveauxOmbres.values) {
        final d = n.degrade(largeur: 20001);
        final valeurs = {for (var p = 0; p < d.largeur; p++) d.donnees[p * 3]};
        expect(valeurs, hasLength(n.niveaux), reason: n.name);
      }
    });

    test('dégradé des ombres d’un JPEG : 8 bits avec courbe, bien plus de '
        'niveaux que sans courbe (§ 3)', () {
      final d = degradeOmbresJpeg(largeur: 20001).donnees;
      expect(d.toSet(), hasLength(34));
      expect(d.first, 0);
      expect(d.last, closeTo(1, 0.03));
      expect(NiveauxOmbres.jpeg.degrade(largeur: 20001).donnees, d);
      expect(
        NiveauxOmbres.sansCourbe8.degrade().donnees,
        degradeOmbres(8).donnees,
      );
      // Codes dont la valeur tombe dans les ombres (le 1/64 le plus sombre).
      expect(
        [for (final n in NiveauxOmbres.values) n.niveaux],
        [4, 34, 64, 256],
      );
    });

    test('capteur brut verdâtre, balance qui le compense', () {
      final scene = imageUniforme(4, 4, 0.5, 0.5, 0.5);
      final brut = dematricer(capterBrut(scene), Dematricage.bilineaire);
      expect(brut.donnees[1], greaterThan(brut.donnees[0]));
      expect(brut.donnees[1], greaterThan(brut.donnees[2]));
      final corrige = appliquerMultiplicateurs(
        brut,
        multiplicateursBalance(lumiereExtraitsK),
      );
      for (final v in corrige.donnees) {
        expect(v, closeTo(0.5, 1e-6));
      }
      // Réglage plus bas que la lumière : bleuit.
      final m = multiplicateursBalance(3200);
      expect(
        m.b * sensibiliteCapteur.b,
        greaterThan(m.r * sensibiliteCapteur.r),
      );
    });

    test('prises de la page 6', () {
      expect(tiersPrise(CasRawJpeg.hautesLumieres), 4);
      expect(tiersPrise(CasRawJpeg.ombres), -6);
      // Nuage à 0,6 : récupéré en RAW, aplat en JPEG.
      final nuage = imageUniforme(2, 2, 0.6, 0.6, 0.6);
      final raw = developperPrise(
        nuage,
        CasRawJpeg.hautesLumieres,
        FormatFichier.raw,
        -4,
      );
      final jpeg = developperPrise(
        nuage,
        CasRawJpeg.hautesLumieres,
        FormatFichier.jpeg,
        -4,
      );
      expect(raw.donnees[0], closeTo(0.6, 0.01));
      expect(jpeg.donnees[0], closeTo(0.39685, 0.01));
    });

    test('part écrêtée : RAW au-delà de 2, JPEG au-delà de 1', () {
      final scene = imageDegrade(100, 1); // 0 à 1
      // +4 tiers (× 2,52) : JPEG écrête au-dessus de 0,397, RAW de 0,794.
      expect(
        partEcretee(scene, CasRawJpeg.hautesLumieres, FormatFichier.jpeg),
        closeTo(0.6, 0.02),
      );
      expect(
        partEcretee(scene, CasRawJpeg.hautesLumieres, FormatFichier.raw),
        closeTo(0.2, 0.02),
      );
      expect(partEcretee(scene, CasRawJpeg.ombres, FormatFichier.jpeg), 0);
    });
  });
}
