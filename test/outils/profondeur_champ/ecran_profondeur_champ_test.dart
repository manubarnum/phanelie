import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/capteurs.dart';
import 'package:phanelie/calcul/prereglage.dart';
import 'package:phanelie/commun/bouton_essayer_photo.dart';
import 'package:phanelie/commun/cles_preferences.dart';
import 'package:phanelie/outils/profondeur_champ/ecran_profondeur_champ.dart';
import 'package:phanelie/outils/profondeur_champ/preferences_profondeur_champ.dart';
import 'package:phanelie/outils/profondeur_champ/schema_profil.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../commun/aide_widgets.dart';

const ins = '\u00A0';

/// Gluon après la barre de « f/8 » : pas de retour à la ligne.
const gluon = '\u2060';

Future<void> ouvrir(
  WidgetTester tester, {
  Prereglage? prereglage,
  ThemeData? theme,
  bool web = false,
}) async {
  tester.view
    ..physicalSize = const Size(800, 2600)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? themes['jour'],
      home: EcranProfondeurChamp(prereglage: prereglage, web: web),
    ),
  );
  await tester.pumpAndSettle();
}

/// Boutons de texte désactivés : peu contrastés, ils ne doivent pas porter
/// d'information.
Finder boutonsDesactives() =>
    find.byWidgetPredicate((w) => w is TextButton && w.onPressed == null);

Future<String?> formatMemorise() async =>
    (await SharedPreferences.getInstance()).getString(
      ClesPreferences.profondeurChampCapteur,
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PreferencesProfondeurChamp.instance.reinitialiser();
  });

  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    testWidgets('départ : APS-C, 50 mm, f/8, 3 m ($nom)', (tester) async {
      await ouvrir(tester, theme: theme);
      expect(find.text('50${ins}mm'), findsOneWidget);
      expect(find.text('≈${ins}75${ins}mm éq.'), findsOneWidget);
      expect(find.text('f/8'), findsOneWidget);
      expect(find.text('3${ins}m'), findsOneWidget);
      expect(find.byType(SchemaProfil), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('zone nette : olive le jour, olive clair la nuit', (
    tester,
  ) async {
    Color couleurZone() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((p) => p.painter)
        .whereType<PeintreSchemaProfil>()
        .single
        .zone;
    await ouvrir(tester, theme: themes['jour']);
    expect(couleurZone(), const Color(0xFF4B5A22));
    await ouvrir(tester, theme: themes['nuit']);
    expect(couleurZone(), const Color(0xFF6A7E30));
  });

  testWidgets('format mémorisé lu au départ', (tester) async {
    SharedPreferences.setMockInitialValues({
      ClesPreferences.profondeurChampCapteur: 'smartphone',
    });
    await ouvrir(tester);
    expect(find.text('4,8${ins}mm'), findsOneWidget);
  });

  testWidgets('préréglage : plein format, 50 mm, f/8, 3 m (cas 2)', (
    tester,
  ) async {
    await ouvrir(tester, prereglage: const Prereglage());
    expect(find.text('Net de 2,34${ins}m à 4,19${ins}m'), findsOneWidget);
    expect(find.text('Hyperfocale$ins: 10,47${ins}m'), findsOneWidget);
    await tester.tap(find.text('Micro 4/3'));
    await tester.pumpAndSettle();
    expect(await formatMemorise(), isNull);
  });

  testWidgets('« Y faire le point » : 24 mm f/11 en plein format', (
    tester,
  ) async {
    await ouvrir(
      tester,
      prereglage: const Prereglage(focaleEqMm: 24, ouverture: 18),
    );
    expect(boutonsDesactives(), findsNothing);
    await tester.tap(find.text('Y faire le point'));
    await tester.pumpAndSettle();
    expect(find.text('Net de 86${ins}cm à l’infini'), findsOneWidget);
    // Un texte d'état lisible, pas un bouton désactivé.
    expect(find.text('Net jusqu’à l’infini'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.text('Y faire le point'), findsNothing);
    expect(boutonsDesactives(), findsNothing);
  });

  testWidgets('E11 : hyperfocale sous la distance minimale, point fait', (
    tester,
  ) async {
    // 2,6 mm à f/8 sur téléphone : H ≈ 15 cm < 25 cm.
    await ouvrir(
      tester,
      prereglage: const Prereglage(
        capteur: CapteurId.smartphone,
        focaleEqMm: 14,
      ),
    );
    expect(find.text('2,6${ins}mm'), findsOneWidget);
    expect(find.text('Net jusqu’à l’infini'), findsOneWidget);
    expect(boutonsDesactives(), findsNothing);
  });

  testWidgets('changement de format : même cadrage, choix mémorisé', (
    tester,
  ) async {
    await ouvrir(tester);
    await tester.tap(find.text('Plein format'));
    await tester.pumpAndSettle();
    // 50 mm × 1,5 = 75 mm → cran le plus proche : 70 mm.
    expect(find.text('70${ins}mm'), findsOneWidget);
    expect(await formatMemorise(), 'pleinFormat');
  });

  testWidgets('format hors pastilles (D12) : pastille temporaire', (
    tester,
  ) async {
    await ouvrir(
      tester,
      prereglage: const Prereglage(capteur: CapteurId.unPouce),
    );
    expect(find.text('1 pouce'), findsOneWidget);
    await tester.tap(find.text('APS-C'));
    await tester.pumpAndSettle();
    expect(find.text('1 pouce'), findsOneWidget);
    expect(await formatMemorise(), isNull);
  });

  for (final focale in [0.0, -24.0, double.infinity]) {
    testWidgets('préréglage invalide focaleEqMm: $focale → 50 mm', (
      tester,
    ) async {
      await ouvrir(tester, prereglage: Prereglage(focaleEqMm: focale));
      expect(tester.takeException(), isNull);
      expect(find.text('50${ins}mm'), findsOneWidget);
    });
  }

  testWidgets('macro 1:1 à f/8 en plein format', (tester) async {
    await ouvrir(tester, prereglage: const Prereglage(grossissement: 1));
    expect(find.text('Profondeur de champ$ins: 0,96${ins}mm'), findsOneWidget);
    expect(find.text('Ouverture effective$ins: f/${gluon}16'), findsOneWidget);
    expect(find.text('Perte de lumière$ins: ≈${ins}2${ins}IL'), findsOneWidget);
    expect(find.byType(SchemaProfil), findsNothing);
    await tester.tap(find.text('Mode macro'));
    await tester.pumpAndSettle();
    expect(find.byType(SchemaProfil), findsOneWidget);
  });

  testWidgets('macro : le grossissement reste au changement de format', (
    tester,
  ) async {
    await ouvrir(tester, prereglage: const Prereglage(grossissement: 1));
    await tester.tap(find.text('APS-C'));
    await tester.pumpAndSettle();
    // 1:1 gardé : 2 × 8 × 0,020 × 2 = 0,64 mm, moins qu'en plein format.
    expect(find.text('1:1'), findsWidgets);
    expect(find.text('Profondeur de champ$ins: 0,64${ins}mm'), findsOneWidget);
  });

  testWidgets('bouton vers la Prise de vue sous Android, pas sur le web', (
    tester,
  ) async {
    await ouvrir(tester);
    expect(find.byType(BoutonEssayerPhoto), findsOneWidget);
    await ouvrir(tester, web: true);
    expect(find.byType(BoutonEssayerPhoto), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('petit écran, texte ×2 : aucun débordement', (tester) async {
    petitEcran(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: themes['nuit'],
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: const EcranProfondeurChamp(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('aucun TextPainter laissé sans dispose() (schéma)', (
    tester,
  ) async {
    final vivants = suivreTextPainters();
    await ouvrir(tester);
    await tester.pumpWidget(const SizedBox());
    expect(vivants, isEmpty);
  });
}
