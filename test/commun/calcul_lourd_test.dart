import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/calcul_lourd.dart';

int _double(int n) => n * 2;

void main() {
  testWidgets('web : deux images sont dessinées avant le calcul', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox());
    int? resultat;
    calculerSansFiger(_double, 21, web: true).then((r) => resultat = r);
    // Le temps réel laisserait l'isolate répondre s'il était déjà parti.
    Future<void> laisserRepondre() => tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    await laisserRepondre();
    await tester.idle();
    expect(resultat, isNull);
    await tester.pump();
    await laisserRepondre();
    await tester.idle();
    expect(resultat, 42);
  });

  test('Android : le calcul part sans attendre d’image', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    expect(await calculerSansFiger(_double, 21, web: false), 42);
  });

  group('PauseGeste', () {
    const long = Duration(milliseconds: 151);

    Future<bool> attend(WidgetTester tester, PauseGeste pause) async {
      var fini = false;
      pause.attendre().then((_) => fini = true);
      await tester.pump();
      final attendu = !fini;
      await tester.pump(PauseGeste.repos);
      expect(fini, isTrue);
      return attendu;
    }

    testWidgets('web : seulement après un calcul long', (tester) async {
      final pause = PauseGeste(web: true);
      expect(await attend(tester, pause), isFalse);
      pause.noterCalcul(PauseGeste.seuil);
      expect(await attend(tester, pause), isFalse);
      pause.noterCalcul(long);
      expect(await attend(tester, pause), isTrue);
    });

    testWidgets('Android : jamais', (tester) async {
      final pause = PauseGeste(web: false)..noterCalcul(long);
      expect(await attend(tester, pause), isFalse);
    });

    testWidgets('un nouveau réglage prolonge l’attente', (tester) async {
      final pause = PauseGeste(web: true)..noterCalcul(long);
      var fini = false;
      pause.attendre().then((_) => fini = true);
      await tester.pump(PauseGeste.repos ~/ 2);
      pause.noterReglage();
      await tester.pump(PauseGeste.repos ~/ 2);
      expect(fini, isFalse);
      await tester.pump(PauseGeste.repos);
      expect(fini, isTrue);
    });
  });
}
