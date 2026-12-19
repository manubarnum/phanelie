import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:phanelie/outils/prise_de_vue/exif_photo.dart';

/// Petite photo JPEG portant les EXIF d'un téléphone.
Uint8List jpegAvecExif({bool reglages = true, bool principal = false}) {
  final photo = img.Image(width: 8, height: 8);
  final ifd = principal ? photo.exif.imageIfd : photo.exif.exifIfd;
  if (reglages) {
    ifd['FNumber'] = img.IfdValueRational(18, 10);
    ifd['ExposureTime'] = img.IfdValueRational(1, 125);
    ifd['ISOSpeed'] = img.IfdValueShort(250);
  }
  photo.exif.imageIfd['Make'] = 'Fabricant';
  return img.encodeJpg(photo);
}

void main() {
  test('lit ouverture, durée et ISO', () {
    final r = reglagesDepuisJpeg(jpegAvecExif())!;
    expect(r.ouverture, closeTo(1.8, 1e-9));
    expect(r.dureeS, closeTo(1 / 125, 1e-9));
    expect(r.iso, 250);
  });

  test('réglages dans le répertoire principal', () {
    expect(reglagesDepuisJpeg(jpegAvecExif(principal: true)), isNotNull);
  });

  test('EXIF sans réglages : null', () {
    expect(reglagesDepuisJpeg(jpegAvecExif(reglages: false)), isNull);
  });

  test('pas un JPEG : null', () {
    expect(reglagesDepuisJpeg(Uint8List.fromList([1, 2, 3])), isNull);
  });
}
