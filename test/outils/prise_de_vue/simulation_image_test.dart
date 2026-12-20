import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:phanelie/calcul/traitement_image.dart';
import 'package:phanelie/outils/prise_de_vue/simulation_image.dart';

ImageRgb unie(int l, int h, int valeur) =>
    ImageRgb(l, h, Uint8List(l * h * 3)..fillRange(0, l * h * 3, valeur));

void main() {
  test('aller-retour avec le paquet image', () {
    final a = ImageRgb(2, 1, Uint8List.fromList([1, 2, 3, 4, 5, 6]));
    final b = depuisImage(versImage(a));
    expect(b.largeur, 2);
    expect(b.octets, a.octets);
  });

  test('réduction au plus grand côté', () {
    final paysage = reduire(unie(400, 300, 50), 100);
    expect((paysage.largeur, paysage.hauteur), (100, 75));
    final portrait = reduire(unie(300, 400, 50), 100);
    expect((portrait.largeur, portrait.hauteur), (75, 100));
    final petite = unie(80, 60, 50);
    expect(identical(reduire(petite, 100), petite), isTrue);
  });

  test('photo redressée selon son EXIF', () {
    final photo = img.Image(width: 40, height: 20);
    photo.exif.imageIfd.orientation = 6; // tournée d'un quart de tour
    final jpeg = img.encodeJpg(photo);
    final rgb = decoderPhoto(jpeg);
    expect((rgb.largeur, rgb.hauteur), (20, 40));
    final reduite = decoderPhoto(jpeg, cote: 10);
    expect((reduite.largeur, reduite.hauteur), (5, 10));
  });

  test('JPEG illisible', () {
    expect(
      () => decoderPhoto(Uint8List.fromList([1, 2, 3])),
      throwsFormatException,
    );
  });

  test('même cadre à 2 % près (E12)', () {
    expect(memeCadre(400, 300, 800, 600), isTrue);
    expect(memeCadre(404, 300, 400, 300), isTrue);
    expect(memeCadre(1920, 1080, 4000, 3000), isFalse);
    expect(memeCadre(1080, 1440, 3000, 4000), isTrue);
  });

  group('rendu', () {
    ImageRgb relire(Uint8List bmp) => depuisImage(img.decodeBmp(bmp)!);

    test('sans effet : image inchangée, base intacte', () {
      final base = unie(4, 4, 100);
      final r = relire(rendreSimulation(base, jpeg: false));
      expect(r.octets, base.octets);
    });

    test('gain 2 : valeurs plus claires, base intacte', () {
      final base = unie(4, 4, 100);
      final r = relire(rendreSimulation(base, gain: 2, jpeg: false));
      expect(r.octets.first, greaterThan(100));
      expect(base.octets.first, 100);
    });

    test('flou nul (rayon < 1 px) puis gain : base intacte', () {
      // flouterArrierePlan renvoie alors la base elle-même : le gain,
      // appliqué sur place, ne doit pas la toucher.
      final base = unie(4, 4, 100);
      final masque = MasqueSujet(4, 4, Float32List(16));
      final r = relire(
        rendreSimulation(
          base,
          masque: masque,
          rayon: 0.01,
          gain: 2,
          jpeg: false,
        ),
      );
      expect(r.octets.first, greaterThan(100));
      expect(base.octets.every((o) => o == 100), isTrue);
    });

    test('grain : image modifiée', () {
      final base = unie(8, 8, 128);
      final r = relire(rendreSimulation(base, grain: 0.1, jpeg: false));
      expect(r.octets.toSet().length, greaterThan(1));
    });

    test('JPEG décodable', () {
      final jpeg = rendreSimulation(unie(8, 8, 128), jpeg: true);
      expect(img.decodeJpg(jpeg), isNotNull);
    });
  });
}
