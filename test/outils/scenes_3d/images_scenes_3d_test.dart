import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/app/licences.dart';
import 'package:phanelie/calcul/scenes_3d.dart';
import 'package:phanelie/outils/scenes_3d/images_scenes_3d.dart';

import '../../commun/aide_widgets.dart';

/// Dimensions d'un WebP simple (avec perte, sans métadonnées ni
/// transparence) : un seul bloc, « VP8 ».
(int, int) dimensionsWebp(Uint8List o) {
  String texte(int debut) => String.fromCharCodes(o, debut, debut + 4);
  final d = ByteData.sublistView(o);
  expect((texte(0), texte(8), texte(12)), ('RIFF', 'WEBP', 'VP8 '));
  final bloc = d.getUint32(16, Endian.little);
  expect(20 + bloc + bloc % 2, o.length, reason: 'bloc en trop');
  return (
    d.getUint16(26, Endian.little) & 0x3FFF,
    d.getUint16(28, Endian.little) & 0x3FFF,
  );
}

void main() {
  setUp(telephoneEnFrancais);

  for (final scene in SceneId.values) {
    test('${scene.name} : une image de 1 440 × 960 px par réglage, moins de '
        '2,5 Mo en tout, sans métadonnées', () async {
      final chemins = [
        for (final point in SujetScene.values)
          for (final o in ouverturesScene) cheminScene(scene, point, o),
      ];
      expect(chemins, hasLength(24));
      expect(
        Directory(dossierScene(scene)).listSync().map((f) => f.path),
        unorderedEquals(chemins),
      );
      var total = 0;
      for (final chemin in chemins) {
        // Lue comme par l'appli : le dossier est déclaré dans pubspec.yaml.
        final octets = Uint8List.sublistView(await rootBundle.load(chemin));
        expect(dimensionsWebp(octets), (1440, 960), reason: chemin);
        total += octets.length;
      }
      expect(total, lessThan(2.5e6));
    });
  }

  test('auteurs crédités dans LICENCE.md et SOURCES.md', () {
    final licence = File('assets/images/LICENCE.md').readAsStringSync();
    final sources = File('design/scenes/SOURCES.md').readAsStringSync();
    expect(creditsScenes, hasLength(5));
    for (final c in creditsScenes) {
      expect(licence, contains('| ${c.auteur} | ${c.page} |'));
      expect(sources, contains('| `${c.fichier}` |'));
      expect(sources, contains('| ${c.auteur} |'));
    }
  });

  testWidgets('auteurs crédités dans la page « Licences », à part des '
      'photos', (tester) async {
    LicenseRegistry.reset();
    addTearDown(LicenseRegistry.reset);
    declarerCreditsScenes();
    final licences = await tester.runAsync(LicenseRegistry.licenses.toList);
    expect(licences!.single.packages, ['Image de synthèse']);
    expect(licences.single.paragraphs.map((p) => p.text), [
      textes.sceneCredits,
      for (final c in creditsScenes) '${c.auteur} — ${c.page}',
    ]);
  });
}
