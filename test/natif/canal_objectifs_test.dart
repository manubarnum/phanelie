import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/natif/canal_objectifs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messager =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void repondre(Object? Function(MethodCall) reponse) {
    messager.setMockMethodCallHandler(
      canalObjectifs,
      (appel) async => reponse(appel),
    );
    addTearDown(() => messager.setMockMethodCallHandler(canalObjectifs, null));
  }

  test('liste lue et convertie', () async {
    repondre((appel) {
      expect(appel.method, 'lister');
      return [
        {
          'id': '0',
          'sens': 'arriere',
          'focales': [6.0],
          'largeur': 9.6,
          'hauteur': 7.2,
          'logique': false,
        },
      ];
    });
    final objectifs = await lireObjectifs();
    expect(objectifs, hasLength(1));
    expect(objectifs.single.focaleMm, 6.0);
  });

  test('erreur ou sans code natif : liste vide', () async {
    expect(await lireObjectifs(), isEmpty);
    repondre((_) => throw PlatformException(code: 'ECHEC'));
    expect(await lireObjectifs(), isEmpty);
  });
}
