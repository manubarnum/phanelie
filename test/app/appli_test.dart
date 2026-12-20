import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/app/appli.dart';
import 'package:phanelie/app/licences.dart';
import 'package:phanelie/app/preferences_appli.dart';
import 'package:phanelie/commun/cles_preferences.dart';
import 'package:phanelie/theme/couleurs.dart';
import 'package:phanelie/theme/styles.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PreferencesAppli.instance.reinitialiser();
  });

  CouleursPhanelie couleurs(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(Scaffold).first))
          .extension<CouleursPhanelie>()!;

  testWidgets('par défaut, le thème suit le réglage du téléphone', (
    tester,
  ) async {
    final reglages = tester.platformDispatcher;
    addTearDown(reglages.clearPlatformBrightnessTestValue);

    reglages.platformBrightnessTestValue = Brightness.light;
    await tester.pumpWidget(const AppliPhanelie());
    await tester.pumpAndSettle();
    expect(couleurs(tester).fond, CouleursPhanelie.jour.fond);

    reglages.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(couleurs(tester).fond, CouleursPhanelie.nuit.fond);
  });

  testWidgets('le thème choisi est relu et prime sur le téléphone', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      ClesPreferences.themeChoix: 'nuit',
    });
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(const AppliPhanelie());
    await tester.pumpAndSettle();
    expect(couleurs(tester).fond, CouleursPhanelie.nuit.fond);
  });

  testWidgets('la licence MIT de l’appli est déclarée, copyright compris', (
    tester,
  ) async {
    LicenseRegistry.reset();
    addTearDown(LicenseRegistry.reset);
    declarerLicenceAppli();

    final licences = await tester.runAsync(LicenseRegistry.licenses.toList);
    expect(licences!.expand((l) => l.packages), ['Phanélie']);
    final texte = licences.single.paragraphs.map((p) => p.text).join('\n');
    expect(texte, contains('MIT License'));
    // Les mentions du fichier LICENSE du dépôt, telles quelles.
    final mentions = File('LICENSE')
        .readAsLinesSync()
        .where((l) => l.startsWith('Copyright'))
        .toList();
    expect(mentions, isNotEmpty);
    for (final mention in mentions) {
      expect(texte, contains(mention));
    }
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
