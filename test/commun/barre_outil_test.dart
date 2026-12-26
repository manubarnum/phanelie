import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/identifiants.dart';
import 'package:phanelie/commun/barre_outil.dart';
import 'package:phanelie/langues/textes_calcul.dart';
import 'package:phanelie/theme/couleurs.dart';
import 'package:phanelie/theme/styles.dart';
import 'package:phanelie/theme/theme.dart';

import 'aide_widgets.dart';

/// Écran d'outil ouvert par-dessus un écran d'accueil.
Widget appli({
  ThemeData? theme,
  double echelle = 1,
  String titre = 'Profondeur de champ',
  required VoidCallback onReinitialiser,
}) => AppliTest(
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
                titre: titre,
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

  for (final echelle in [1.0, 2.0]) {
    testWidgets('les treize noms d’outils à 360 dp, texte ×$echelle : titre '
        'entier, jamais coupé', (tester) async {
      tester.view
        ..physicalSize = const Size(360, 640)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      expect(outils, hasLength(13));
      for (final outil in outils) {
        final nom = nomOutil(textes, outil.id);
        // Appli neuve à chaque outil : la page ouverte au tour précédent
        // resterait au-dessus.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          appli(titre: nom, echelle: echelle, onReinitialiser: () {}),
        );
        await tester.tap(find.text('Ouvrir'));
        await tester.pumpAndSettle();
        final titre = find.text(nom);
        // Tout le texte, sur une ligne, sans points de suspension…
        final ligne = tester.renderObject<RenderParagraph>(titre);
        expect(ligne.didExceedMaxLines, isFalse, reason: nom);
        expect(
          ligne.size.width,
          greaterThanOrEqualTo(
            ligne.getMaxIntrinsicWidth(double.infinity) - 0.01,
          ),
          reason: nom,
        );
        // … affiché entre le bouton retour et « Réinitialiser ».
        final place = tester.getRect(titre);
        expect(
          place.left,
          greaterThanOrEqualTo(tester.getRect(find.byTooltip('Retour')).right),
          reason: nom,
        );
        expect(
          place.right,
          lessThanOrEqualTo(
            tester
                .getRect(find.byTooltip('Revenir aux réglages de départ'))
                .left,
          ),
          reason: nom,
        );
        expect(tester.takeException(), isNull, reason: nom);
      }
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
