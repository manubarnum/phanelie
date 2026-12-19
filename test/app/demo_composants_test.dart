import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/app/appli.dart';
import 'package:phanelie/commun/jauge_il.dart';
import 'package:phanelie/commun/message_limite.dart';
import 'package:phanelie/theme/couleurs.dart';

Future<void> ouvrirDemo(WidgetTester tester) async {
  await tester.pumpWidget(const AppliPhanelie());
  await tester.scrollUntilVisible(find.text('Composants (debug)'), 100);
  await tester.ensureVisible(find.text('Composants (debug)'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Composants (debug)'));
  await tester.pumpAndSettle();
}

Color fondPage(WidgetTester tester) =>
    tester.widget<Scaffold>(find.byType(Scaffold).last).backgroundColor!;

void main() {
  testWidgets('accessible en debug, jour puis nuit, sans erreur', (
    tester,
  ) async {
    await ouvrirDemo(tester);
    expect(find.byType(JaugeIL), findsOneWidget);
    await tester.tap(find.text('Nuit'));
    await tester.pumpAndSettle();
    expect(fondPage(tester), CouleursPhanelie.nuit.fond);
    await tester.tap(find.text('Jour'));
    await tester.pumpAndSettle();
    expect(fondPage(tester), CouleursPhanelie.jour.fond);
    await tester.tap(find.text('×2'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('en butée, le message de limite apparaît', (tester) async {
    await ouvrirDemo(tester);
    expect(find.byType(MessageLimite), findsNothing);
    await tester.ensureVisible(find.byTooltip('Plus sensible'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sensibilité\u00A0: déverrouiller'));
    await tester.pump();
    final plus = find.byTooltip('Plus sensible');
    for (var i = 0; i < 24; i++) {
      await tester.tap(plus);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.byType(MessageLimite, skipOffstage: false), findsOneWidget);
    expect(
      find.textContaining('Surexposée de 8', skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('téléphone en portrait, texte ×2 : aucun débordement', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await ouvrirDemo(tester);
    await tester.tap(find.text('×2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nuit'));
    await tester.pumpAndSettle();
    await tester.fling(
      find.byType(ListView).last,
      const Offset(0, -3000),
      3000,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
