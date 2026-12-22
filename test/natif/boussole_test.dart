import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/boussole.dart';
import 'package:phanelie/natif/boussole.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sans code natif : une lecture indisponible (E15)', () async {
    final lecture = await lecturesBoussole().first;
    expect(lecture.disponible, isFalse);
  });

  test('événements du canal lus en lectures', () async {
    final messager =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messager.setMockStreamHandler(
      canalBoussole,
      MockStreamHandler.inline(
        onListen: (_, sortie) {
          sortie.success({'disponible': true, 'cap': 370.5, 'precision': 1});
        },
      ),
    );
    addTearDown(() => messager.setMockStreamHandler(canalBoussole, null));
    final lecture = await lecturesBoussole().first;
    expect(lecture.disponible, isTrue);
    expect(lecture.cap, closeTo(10.5, 1e-9));
    expect(lecture.aEtalonner, isTrue);
  });

  test('le lieu est transmis à l’écoute, pour la déclinaison '
      '(décision 27)', () async {
    final messager =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final appels = <MethodCall>[];
    messager.setMockMethodCallHandler(const MethodChannel(nomCanalBoussole), (
      appel,
    ) async {
      appels.add(appel);
      return null;
    });
    addTearDown(
      () => messager.setMockMethodCallHandler(
        const MethodChannel(nomCanalBoussole),
        null,
      ),
    );
    // Saint-Denis de La Réunion : déclinaison de −19°.
    final abonnement = lecturesBoussole(
      latitude: -20.88,
      longitude: 55.45,
    ).listen((_) {});
    await pumpEventQueue();
    expect(appels.single.method, 'listen');
    expect(appels.single.arguments, {'latitude': -20.88, 'longitude': 55.45});
    await abonnement.cancel();
    expect(appels.last.method, 'cancel');
  });

  test('erreur du canal : lecture indisponible', () async {
    final messager =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messager.setMockStreamHandler(
      canalBoussole,
      MockStreamHandler.inline(
        onListen: (_, sortie) => sortie.error(code: 'capteur'),
      ),
    );
    addTearDown(() => messager.setMockStreamHandler(canalBoussole, null));
    expect((await lecturesBoussole().first).disponible, isFalse);
  });

  test(
    'événement après la fin du flux : ignoré, sans exception (E9)',
    () async {
      final messager =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      // « listen » et « cancel » acceptés, comme par le code natif.
      messager.setMockMethodCallHandler(
        const MethodChannel(nomCanalBoussole),
        (_) async => null,
      );
      addTearDown(
        () => messager.setMockMethodCallHandler(
          const MethodChannel(nomCanalBoussole),
          null,
        ),
      );
      final lectures = <LectureBoussole>[];
      lecturesBoussole().listen(lectures.add);
      await pumpEventQueue();
      // Fin du flux (message null) puis un événement déjà en file, sans
      // attendre entre les deux : le second arrive sur un flux fermé.
      const codec = StandardMethodCodec();
      final fin = messager.handlePlatformMessage(nomCanalBoussole, null, null);
      final tardif = messager.handlePlatformMessage(
        nomCanalBoussole,
        codec.encodeSuccessEnvelope({
          'disponible': true,
          'cap': 10.0,
          'precision': 3,
        }),
        null,
      );
      await fin;
      await tardif;
      expect(lectures, isEmpty);
    },
  );
}
