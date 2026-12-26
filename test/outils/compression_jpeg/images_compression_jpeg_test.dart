import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/app/licences.dart';
import 'package:phanelie/calcul/compression_jpeg.dart';
import 'package:phanelie/outils/compression_jpeg/images_compression_jpeg.dart';

import '../../commun/aide_widgets.dart';

void main() {
  setUp(telephoneEnFrancais);
  TestWidgetsFlutterBinding.ensureInitialized();

  final chemins = [
    cheminScene,
    for (final n in NiveauCompression.values) cheminJpeg(n),
  ];

  test('les quatre images se lisent dans l’appli, en 160 × 160 px', () async {
    final images = await chargerImagesCompression();
    expect(images.jpeg.keys, NiveauCompression.values);
    for (final i in [images.scene, ...images.jpeg.values]) {
      expect((i.largeur, i.hauteur), (coteCompression, coteCompression));
    }
  });

  test('chaque fichier du dossier est utilisé et crédité dans '
      'LICENCE.md', () {
    expect(
      Directory(dossierCompression).listSync().map((f) => f.path),
      unorderedEquals(chemins),
    );
    final licence = File('assets/images/LICENCE.md').readAsStringSync();
    final p = photoSourceCompression;
    for (final c in chemins) {
      expect(
        licence,
        contains('| ${c.split('/').last} | ${p.auteur} | ${p.page} |'),
      );
    }
  });

  testWidgets('l’extrait est crédité dans la page « Licences »', (
    tester,
  ) async {
    LicenseRegistry.reset();
    addTearDown(LicenseRegistry.reset);
    declarerLicencesPhotos();
    final licences = await tester.runAsync(LicenseRegistry.licenses.toList);
    final ligne = licences!
        .expand((l) => l.paragraphs)
        .map((p) => p.text)
        .singleWhere((t) => t.contains('La compression JPEG'));
    expect(ligne, contains(photoSourceCompression.auteur));
    expect(ligne, contains(photoSourceCompression.page));
  });
}
