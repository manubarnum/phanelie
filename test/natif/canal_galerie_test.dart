import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/prise_de_vue.dart';
import 'package:phanelie/natif/canal_galerie.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messager =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void repondre(MethodChannel canal, Object? Function(MethodCall) reponse) {
    messager.setMockMethodCallHandler(canal, (appel) async => reponse(appel));
    addTearDown(() => messager.setMockMethodCallHandler(canal, null));
  }

  group('galerie', () {
    final octets = Uint8List.fromList([1, 2, 3]);

    test('enregistrée : octets et nom transmis', () async {
      MethodCall? recu;
      repondre(canalGalerie, (appel) {
        recu = appel;
        return null;
      });
      expect(
        await enregistrerDansGalerie(octets, 'a.jpg'),
        ResultatEnregistrement.enregistre,
      );
      expect(recu!.method, 'enregistrer');
      expect(recu!.arguments, {'octets': octets, 'nom': 'a.jpg'});
    });

    test('ancien Android', () async {
      repondre(
        canalGalerie,
        (_) => throw PlatformException(code: 'ANCIEN_ANDROID'),
      );
      expect(
        await enregistrerDansGalerie(octets, 'a.jpg'),
        ResultatEnregistrement.ancienAndroid,
      );
    });

    test('échec, ou sans code natif', () async {
      repondre(canalGalerie, (_) => throw PlatformException(code: 'ECHEC'));
      expect(
        await enregistrerDansGalerie(octets, 'a.jpg'),
        ResultatEnregistrement.echec,
      );
      messager.setMockMethodCallHandler(canalGalerie, null);
      expect(
        await enregistrerDansGalerie(octets, 'a.jpg'),
        ResultatEnregistrement.echec,
      );
    });

    test('nom de fichier daté', () {
      expect(
        nomFichierSimulation(DateTime(2026, 12, 9, 7, 5, 3)),
        'Phanelie_simulation_20261209_070503.jpg',
      );
      expect(
        nomFichierPhoto(DateTime(2026, 12, 9, 7, 5, 3)),
        'Phanelie_photo_20261209_070503.jpg',
      );
    });
  });
}
