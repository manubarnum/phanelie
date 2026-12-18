import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/barre_outil.dart';
import 'package:phanelie/theme/couleurs.dart';
import 'package:phanelie/theme/styles.dart';
import 'package:phanelie/theme/theme.dart';

import 'aide_widgets.dart';

/// Écran d'outil ouvert par-dessus un écran d'accueil.
Widget appli({
  ThemeData? theme,
  double echelle = 1,
  required VoidCallback onReinitialiser,
}) => MaterialApp(
  theme: theme ?? themeJour,
  builder: (context, enfant) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(echelle)),
    child: enfant!,
  ),
  home: Builder(
    builder: (context) => Scaffold(
      body: TextButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => Scaffold(
              appBar: barreOutil(
                context,
                titre: 'Profondeur de champ',
                aideReinitialiser: 'Revenir aux réglages de départ',
                onReinitialiser: onReinitialiser,
              ),
            ),
          ),
        ),
        child: const Text('Ouvrir'),
      ),
    ),
  ),
);

void main() {
  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    testWidgets('thème $nom : titre Fraunces, trait de séparation', (
      tester,
    ) async {
      final c = theme.extension<CouleursPhanelie>()!;
      await tester.pumpWidget(appli(theme: theme, onReinitialiser: () {}));
      await tester.tap(find.text('Ouvrir'));
      await tester.pumpAndSettle();
      final titre = tester.widget<Text>(find.text('Profondeur de champ'));
      expect(titre.style!.fontFamily, policeTitres);
      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.backgroundColor, c.fond);
      expect(appBar.foregroundColor, c.textePrincipal);
    });
  }

  testWidgets('retour et réinitialisation', (tester) async {
    var remises = 0;
    await tester.pumpWidget(appli(onReinitialiser: () => remises++));
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Revenir aux réglages de départ'));
    expect(remises, 1);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(find.text('Ouvrir'), findsOneWidget);
  });

  testWidgets('zones tactiles ≥ 48 dp et titre lu comme en-tête', (
    tester,
  ) async {
    final poignee = tester.ensureSemantics();
    await tester.pumpWidget(appli(onReinitialiser: () {}));
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    expect(
      tester.getSemantics(find.text('Profondeur de champ')),
      matchesSemantics(
        label: 'Profondeur de champ',
        isHeader: true,
        namesRoute: true,
      ),
    );
    poignee.dispose();
  });

  testWidgets('texte agrandi ×2 : la barre s\'agrandit, rien ne déborde', (
    tester,
  ) async {
    petitEcran(tester);
    await tester.pumpWidget(appli(echelle: 2, onReinitialiser: () {}));
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(AppBar)).height,
      greaterThan(kToolbarHeight + 1),
    );
  });
}
