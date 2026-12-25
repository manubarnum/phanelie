import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/prereglage.dart';
import 'package:phanelie/commun/bouton_essayer_photo.dart';
import 'package:phanelie/commun/cles_preferences.dart';
import 'package:phanelie/commun/message_limite.dart';
import 'package:phanelie/outils/exposition/ecran_exposition.dart';
import 'package:phanelie/outils/exposition/preferences_exposition.dart';
import 'package:phanelie/outils/exposition/vignette_exposition.dart';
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
      home: EcranExposition(prereglage: prereglage, web: web),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> toucher(WidgetTester tester, String aide) async {
  await tester.tap(find.byTooltip(aide));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PreferencesExposition.instance.reinitialiser();
  });

  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    testWidgets('départ f/8, 1/125 s, ISO 100 ($nom)', (tester) async {
      await ouvrir(tester, theme: theme);
      expect(find.text('f/8'), findsOneWidget);
      expect(find.text('1/125${ins}s'), findsOneWidget);
      expect(find.text('ISO${ins}100'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Équivalence : ouvrir d\'1 IL accélère la vitesse', (
    tester,
  ) async {
    await ouvrir(tester);
    await toucher(tester, 'Plus de lumière$ins: Ouverture');
    expect(find.text('f/5.6'), findsOneWidget);
    expect(find.text('1/250${ins}s'), findsOneWidget);
    expect(find.textContaining('f/${gluon}8 → f/${gluon}5.6'), findsOneWidget);
  });

  testWidgets('Équivalence : butée refusée avec le message de limite', (
    tester,
  ) async {
    await ouvrir(tester, prereglage: const Prereglage(ouverture: 24));
    await toucher(tester, 'Plus de lumière$ins: Vitesse');
    expect(find.byType(MessageLimite), findsOneWidget);
    expect(find.text('1/125${ins}s'), findsOneWidget);
  });

  testWidgets('Libre : la jauge montre l\'écart avec la référence', (
    tester,
  ) async {
    await ouvrir(tester);
    await tester.tap(find.text('Libre').first);
    await tester.pumpAndSettle();
    await toucher(tester, 'Plus de lumière$ins: ISO');
    expect(find.text('ISO${ins}200'), findsOneWidget);
    expect(find.text('Surexposée de 1${ins}IL'), findsOneWidget);
    await tester.tap(find.text('Définir comme référence'));
    await tester.pumpAndSettle();
    expect(find.text('Exposition correcte'), findsOneWidget);
  });

  testWidgets('Libre : la référence du préréglage survit à un aller-retour', (
    tester,
  ) async {
    await ouvrir(
      tester,
      prereglage: const Prereglage(
        mode: ModeExposition.libre,
        ouverture: 18,
        reference: Exposition(15, 15, 0),
      ),
    );
    expect(find.text('Sous-exposée de 1${ins}IL'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Équivalence').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Libre').first);
    await tester.pumpAndSettle();
    expect(find.text('Sous-exposée de 1${ins}IL'), findsOneWidget);
  });

  testWidgets('filtre ND8 compensé par la vitesse', (tester) async {
    await ouvrir(tester);
    await tester.tap(find.text('ND8'));
    await tester.pumpAndSettle();
    expect(find.text('1/15${ins}s'), findsOneWidget);
    expect(find.textContaining('Sans filtre → ND8'), findsOneWidget);
  });

  testWidgets('filtre libre en butée : « Aucun » reste choisi', (tester) async {
    // 30 s, ISO verrouillé : la vitesse ne peut pas compenser le filtre.
    await ouvrir(tester, prereglage: const Prereglage(vitesse: 51));
    // Les pastilles du filtre suivent celles du mode : « Libre » est la
    // dernière.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Libre').last);
    await tester.pumpAndSettle();
    expect(find.byType(MessageLimite), findsOneWidget);
    bool choisie(String nom) => tester
        .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, nom).last)
        .selected;
    expect(choisie('Aucun'), isTrue);
    expect(choisie('Libre'), isFalse);
  });

  testWidgets('filtre libre : pastille choisie, 1 IL compensé', (tester) async {
    await ouvrir(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Libre').last);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Libre').last)
          .selected,
      isTrue,
    );
    expect(find.text('1/60${ins}s'), findsOneWidget);
  });

  testWidgets('préréglage au tiers : pas de 1/3 pour la séance seulement', (
    tester,
  ) async {
    await ouvrir(tester, prereglage: const Prereglage(ouverture: 16));
    expect(find.text('f/9'), findsOneWidget);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(ClesPreferences.expositionPas), isNull);
    expect(PreferencesExposition.instance.pas.value, Pas.unIL);
  });

  testWidgets('retour au pas de 1 IL : réglages arrondis, choix mémorisé', (
    tester,
  ) async {
    await ouvrir(tester, prereglage: const Prereglage(ouverture: 16));
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(find.text('f/8'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(ClesPreferences.expositionPas), 'unIL');
  });

  testWidgets('réinitialiser rétablit le pas de 1/3 du préréglage', (
    tester,
  ) async {
    await ouvrir(tester, prereglage: const Prereglage(ouverture: 16));
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(find.text('f/8'), findsOneWidget);
    await toucher(tester, 'Revenir aux réglages de départ');
    expect(find.text('f/9'), findsOneWidget);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );
    // Pas de séance seulement : la préférence mémorisée reste à 1 IL.
    expect(PreferencesExposition.instance.pas.value, Pas.unIL);
  });

  // Retour au pas de 1 IL en mode Libre : l'écart de la jauge reste au plus
  // près (E7). Référence en IL entier (cas de la revue), puis hors IL entier.
  for (final (reference, avant) in [
    (const Exposition(15, 15, 0), 'Sous-exposée de 1/3${ins}IL'),
    (const Exposition(17, 15, 0), 'Surexposée de 1/3${ins}IL'),
  ]) {
    testWidgets('Libre, retour au pas de 1 IL : jauge au plus près '
        '(référence $reference)', (tester) async {
      await ouvrir(
        tester,
        prereglage: Prereglage(
          mode: ModeExposition.libre,
          ouverture: 16,
          reference: reference,
        ),
      );
      expect(find.text(avant), findsOneWidget);
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(find.text('Exposition correcte'), findsOneWidget);
    });
  }

  testWidgets('vignette : le paysage flouté dépasse du cadre, sinon la page se '
      'voit au bord dans un navigateur', (tester) async {
    await ouvrir(tester);
    final vignette = find.byType(VignetteExposition);
    Rect dans(Type t) => tester.getRect(
      find.descendant(of: vignette, matching: find.byType(t)).first,
    );
    expect(
      dans(ImageFiltered),
      dans(ClipRRect).inflate(VignetteExposition.fondPerdu),
    );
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
        theme: themes['jour'],
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: const EcranExposition(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
