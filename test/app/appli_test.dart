import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/app/appli.dart';
import 'package:phanelie/app/licences.dart';
import 'package:phanelie/theme/couleurs.dart';
import 'package:phanelie/theme/styles.dart';

void main() {
  CouleursPhanelie couleurs(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(Scaffold)))
          .extension<CouleursPhanelie>()!;

  testWidgets('le thème suit le réglage du téléphone', (tester) async {
    final reglages = tester.platformDispatcher;
    addTearDown(reglages.clearPlatformBrightnessTestValue);

    reglages.platformBrightnessTestValue = Brightness.light;
    await tester.pumpWidget(const AppliPhanelie());
    expect(couleurs(tester).fond, CouleursPhanelie.jour.fond);

    reglages.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(couleurs(tester).fond, CouleursPhanelie.nuit.fond);
  });

  testWidgets('petit écran et texte agrandi deux fois : aucun débordement', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(const AppliPhanelie());
    await tester.scrollUntilVisible(find.text('Licences'), 200);
    expect(tester.takeException(), isNull);
  });

  testWidgets('les licences des quatre polices sont déclarées', (tester) async {
    LicenseRegistry.reset();
    addTearDown(LicenseRegistry.reset);
    declarerLicencesPolices();

    final licences = await tester.runAsync(LicenseRegistry.licenses.toList);
    expect(licences!.expand((l) => l.packages), [
      policeTitres,
      policeTextes,
      policeValeurs,
      policeAnnotations,
    ]);
    for (final licence in licences) {
      expect(
        licence.paragraphs.map((p) => p.text).join(' '),
        contains('SIL OPEN FONT LICENSE'),
      );
    }
  });
}
