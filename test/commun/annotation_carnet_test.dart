import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/annotation_carnet.dart';
import 'package:phanelie/theme/couleurs.dart';
import 'package:phanelie/theme/styles.dart';

import 'aide_widgets.dart';

void main() {
  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    testWidgets('thème $nom : Caveat ≥ 24 sp, couleur accent', (tester) async {
      final c = theme.extension<CouleursPhanelie>()!;
      await tester.pumpWidget(
        enveloppe(
          const AnnotationCarnet('−1 IL ici…', fleche: FlecheAnnotation.droite),
          theme: theme,
        ),
      );
      final style = tester.widget<Text>(find.text('−1 IL ici…')).style!;
      expect(style.fontFamily, policeAnnotations);
      expect(style.fontSize, greaterThanOrEqualTo(24));
      expect(style.color, c.accent);
      final fleche = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(AnnotationCarnet),
          matching: find.byType(CustomPaint),
        ),
      );
      expect((fleche.painter! as PeintreFlecheAnnotation).couleur, c.accent);
    });
  }

  testWidgets('flèche dans les quatre directions, ou aucune', (tester) async {
    for (final direction in FlecheAnnotation.values) {
      await tester.pumpWidget(
        enveloppe(AnnotationCarnet('+1 IL là', fleche: direction)),
      );
      expect(tester.takeException(), isNull);
      final dessins = find.descendant(
        of: find.byType(AnnotationCarnet),
        matching: find.byType(CustomPaint),
      );
      expect(
        dessins,
        direction == FlecheAnnotation.aucune ? findsNothing : findsOneWidget,
      );
    }
  });

  testWidgets('ignorée par TalkBack (information redondante)', (tester) async {
    final poignee = tester.ensureSemantics();
    await tester.pumpWidget(enveloppe(const AnnotationCarnet('Bientôt')));
    expect(find.bySemanticsLabel('Bientôt'), findsNothing);
    poignee.dispose();
  });

  test('six mots au plus', () {
    expect(AnnotationCarnet.compterMots('  −1 IL  ici…  '), 3);
    expect(AnnotationCarnet.compterMots('un deux trois quatre cinq six'), 6);
  });

  testWidgets('plus de six mots : erreur en mode debug', (tester) async {
    await tester.pumpWidget(
      enveloppe(const AnnotationCarnet('un deux trois quatre cinq six sept')),
    );
    expect(tester.takeException(), isAssertionError);
  });

  testWidgets('suit la taille de texte du système', (tester) async {
    petitEcran(tester);
    await tester.pumpWidget(
      enveloppe(
        const AnnotationCarnet('net ici', fleche: FlecheAnnotation.gauche),
        echelle: 2,
      ),
    );
    expect(tester.takeException(), isNull);
    final hauteur = tester.getSize(find.text('net ici')).height;
    await tester.pumpWidget(
      enveloppe(
        const AnnotationCarnet('net ici', fleche: FlecheAnnotation.gauche),
      ),
    );
    expect(hauteur, greaterThan(tester.getSize(find.text('net ici')).height));
  });

  testWidgets('texte long ×2 sur petit écran : se replie, pour chaque flèche', (
    tester,
  ) async {
    petitEcran(tester);
    for (final f in FlecheAnnotation.values) {
      await tester.pumpWidget(
        enveloppe(
          AnnotationCarnet('Écart simplifié, pour la démonstration', fleche: f),
          echelle: 2,
        ),
      );
      expect(tester.takeException(), isNull, reason: f.name);
    }
  });
}
