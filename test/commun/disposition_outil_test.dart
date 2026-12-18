import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/disposition_outil.dart';
import 'package:phanelie/theme/theme.dart';

import 'aide_widgets.dart';

Widget bloc(String nom) => SizedBox(height: 300, child: Text(nom));

Widget ecran({ThemeData? theme, double echelle = 1}) => MaterialApp(
  theme: theme ?? themeJour,
  builder: (context, enfant) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(echelle)),
    child: enfant!,
  ),
  home: Scaffold(
    body: DispositionOutil(
      gauche: [bloc('Jauge')],
      droite: [bloc('Ouverture'), bloc('Vitesse'), bloc('ISO')],
    ),
  ),
);

void taille(WidgetTester tester, Size s) {
  tester.view.physicalSize = s;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    testWidgets('thème $nom : portrait, une seule colonne qui défile', (
      tester,
    ) async {
      taille(tester, const Size(360, 640));
      await tester.pumpWidget(ecran(theme: theme));
      expect(find.byType(ListView), findsOneWidget);
      // Les réglages suivent la jauge, en dessous.
      expect(
        tester.getTopLeft(find.text('Ouverture')).dy,
        greaterThan(tester.getTopLeft(find.text('Jauge')).dy),
      );
      await tester.scrollUntilVisible(find.text('ISO'), 200);
      expect(find.text('ISO'), findsOneWidget);
    });
  }

  testWidgets('paysage large : deux colonnes côte à côte', (tester) async {
    taille(tester, const Size(900, 400));
    await tester.pumpWidget(ecran());
    expect(find.byType(ListView), findsNWidgets(2));
    expect(
      tester.getTopLeft(find.text('Ouverture')).dx,
      greaterThanOrEqualTo(450),
    );
    expect(tester.getTopLeft(find.text('Jauge')).dx, lessThan(450));
  });

  testWidgets('tablette en portrait (largeur ≥ 600) : une colonne', (
    tester,
  ) async {
    taille(tester, const Size(800, 1200));
    await tester.pumpWidget(ecran());
    expect(find.byType(ListView), findsOneWidget);
  });

  testWidgets('paysage étroit (< 600) : une colonne', (tester) async {
    taille(tester, const Size(560, 320));
    await tester.pumpWidget(ecran());
    expect(find.byType(ListView), findsOneWidget);
  });

  testWidgets('texte agrandi ×2 sur petit écran : aucun débordement', (
    tester,
  ) async {
    petitEcran(tester);
    await tester.pumpWidget(ecran(echelle: 2));
    expect(tester.takeException(), isNull);
  });
}
