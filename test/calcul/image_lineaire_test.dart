import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/image_lineaire.dart';

/// Valeurs (r, v, b) du pixel (x, y).
List<double> pixel(ImageLineaire image, int x, int y) {
  final i = (y * image.largeur + x) * 3;
  return [image.donnees[i], image.donnees[i + 1], image.donnees[i + 2]];
}

void main() {
  group('Conteneur et images de substitution', () {
    test('versRgba8 borne et arrondit', () {
      final rgba = versRgba8(imageUniforme(1, 1, -0.2, 0.5, 1.7));
      // round(0,5 × 255) = round(127,5) = 128
      expect(rgba, equals([0, 128, 255, 255]));
    });

    test('imageDegrade : 0 à gauche, 1 à droite', () {
      final image = imageDegrade(5, 2);
      expect(pixel(image, 0, 0)[0], closeTo(0, 1e-6));
      expect(pixel(image, 2, 1)[1], closeTo(0.5, 1e-6));
      expect(pixel(image, 4, 1)[2], closeTo(1, 1e-6));
    });

    test('imageRayures : période 2 et période 4', () {
      final fines = imageRayures(4, 2, 2);
      expect(pixel(fines, 0, 0)[0], 1);
      expect(pixel(fines, 1, 0)[0], 0);
      expect(pixel(fines, 2, 1)[0], 1);
      expect(pixel(fines, 3, 1)[0], 0);
      final larges = imageRayures(8, 2, 4);
      expect([
        for (var x = 0; x < 8; x++) pixel(larges, x, 0)[0],
      ], equals([1, 1, 0, 0, 1, 1, 0, 0]));
      expect(() => imageRayures(4, 2, 1), throwsArgumentError);
    });

    test('dimensions ou tampon incohérents → ArgumentError', () {
      ImageLineaire creer(int l, int h, int valeurs) =>
          ImageLineaire(largeur: l, hauteur: h, donnees: Float32List(valeurs));
      expect(() => creer(2, 2, 11), throwsArgumentError);
      expect(() => creer(0, 2, 0), throwsArgumentError);
      expect(() => imageDepuisRgba8(Uint8List(15), 2, 2), throwsArgumentError);
    });

    test('imageDepuisRgba8 : octets ÷ 255, alpha ignoré', () {
      final image = imageDepuisRgba8(Uint8List.fromList([0, 51, 255, 7]), 1, 1);
      expect(image.donnees[0], 0);
      expect(image.donnees[1], closeTo(0.2, 1e-6));
      expect(image.donnees[2], 1);
    });
  });
}
