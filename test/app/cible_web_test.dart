import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Bibliothèques sans équivalent dans un navigateur : un seul import suffit à
/// empêcher la version web de compiler ou de fonctionner.
final RegExp _absentesDuWeb = RegExp(
  r'^(dart:(io|isolate|ffi)|package:(camera|share_plus|google_mlkit\w*)/.*)$',
);

final RegExp _directive = RegExp(
  '''^\\s*(?:import|export|part)\\s+['"]([^'"]+)['"]([^;]*);''',
  multiLine: true,
);

final RegExp _brancheWeb = RegExp(
  '''if\\s*\\(\\s*dart\\.library\\.js_interop\\s*\\)\\s*['"]([^'"]+)['"]''',
);

typedef _Imports = ({Set<String> fichiers, List<String> interdits});

/// Fichiers de l'appli atteints depuis lib/main.dart, en prenant la branche
/// [web] (ou Android) des imports conditionnels, et leurs imports interdits.
_Imports _suivre({required bool web}) {
  final fichiers = <String>{};
  final interdits = <String>[];
  final aLire = [Uri.parse('lib/main.dart')];
  while (aLire.isNotEmpty) {
    final fichier = aLire.removeLast();
    if (!fichiers.add(fichier.path)) continue;
    final source = File(fichier.path).readAsStringSync();
    for (final d in _directive.allMatches(source)) {
      final conditionnel = _brancheWeb.firstMatch(d[2]!)?[1];
      final cible = web && conditionnel != null ? conditionnel : d[1]!;
      if (_absentesDuWeb.hasMatch(cible)) {
        interdits.add('${fichier.path} : $cible');
      } else if (cible.startsWith('package:phanelie/')) {
        aLire.add(Uri.parse(cible.replaceFirst('package:phanelie/', 'lib/')));
      } else if (!cible.contains(':')) {
        aLire.add(fichier.resolve(cible));
      }
    }
  }
  return (fichiers: fichiers, interdits: interdits);
}

void main() {
  test('version web : aucun import absent des navigateurs', () {
    final (:fichiers, :interdits) = _suivre(web: true);
    expect(
      interdits,
      isEmpty,
      reason:
          'Donner à ces fichiers une version web, par un import '
          'conditionnel : if (dart.library.js_interop)',
    );
    expect(
      fichiers,
      containsAll([
        'lib/outils/prise_de_vue/ecran_prise_de_vue_web.dart',
        'lib/outils/heure_doree/recherche_communes_web.dart',
      ]),
    );
  });

  test('version Android : appareil photo, ML Kit et réseau gardés', () {
    // Prouve aussi que le contrôle ci-dessus voit bien ces imports.
    final (:fichiers, :interdits) = _suivre(web: false);
    expect(
      fichiers,
      containsAll([
        'lib/outils/prise_de_vue/ecran_prise_de_vue.dart',
        'lib/outils/heure_doree/recherche_communes_io.dart',
      ]),
    );
    expect(fichiers.where((f) => f.endsWith('_web.dart')), isEmpty);
    for (final bibliotheque in [
      'dart:io',
      'dart:isolate',
      'package:camera/camera.dart',
      'package:share_plus/share_plus.dart',
      'package:google_mlkit_subject_segmentation/'
          'google_mlkit_subject_segmentation.dart',
    ]) {
      expect(interdits, contains(endsWith(' : $bibliotheque')));
    }
  });
}
