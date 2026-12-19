import 'package:flutter_test/flutter_test.dart';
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
}
