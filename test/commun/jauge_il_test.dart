import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/jauge_il.dart';
import 'package:phanelie/langues/textes_calcul.dart';
import 'package:phanelie/theme/couleurs.dart';
import 'package:phanelie/theme/theme.dart';

import 'aide_widgets.dart';

final dessin = find.descendant(
  of: find.byType(JaugeIL),
  matching: find.byType(CustomPaint),
);

PeintreJaugeIL peintre(WidgetTester tester) =>
    tester.widget<CustomPaint>(dessin).painter! as PeintreJaugeIL;

void main() {
  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    testWidgets('thème $nom : icône, libellé et couleur d\'état', (
      tester,
    ) async {
      final c = theme.extension<CouleursPhanelie>()!;
      for (final (ecart, icone, couleur) in [
        (0, Icons.check_circle_outline, c.etatCorrecte),
        (-2, Icons.remove_circle_outline, c.etatSousExposee),
        (4, Icons.add_circle_outline, c.etatSurexposee),
      ]) {
        await tester.pumpWidget(
          enveloppe(JaugeIL(ecartTiers: ecart), theme: theme),
        );
        await tester.pumpAndSettle();
        expect(find.text(libelleEcart(textes, ecart)), findsOneWidget);
        expect(tester.widget<Icon>(find.byIcon(icone)).color, couleur);
        final texte = tester.widget<Text>(
          find.text(libelleEcart(textes, ecart)),
        );
        expect(texte.style!.color, couleur);
        expect(peintre(tester).accent, c.accent);
      }
    });
  }

  testWidgets('libellé donné : texte neutre, sans icône ni couleur d’état', (
    tester,
  ) async {
    final semantique = tester.ensureSemantics();
    await tester.pumpWidget(
      enveloppe(const JaugeIL(ecartTiers: 4, libelle: 'Correction')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Icon), findsNothing);
    expect(find.text(libelleEcart(textes, 4)), findsNothing);
    final c = themeJour.extension<CouleursPhanelie>()!;
    final texte = tester.widget<Text>(find.text('Correction'));
    expect(texte.style!.color, c.textePrincipal);
    expect(
      tester.getSemantics(find.byType(JaugeIL)),
      isSemantics(label: 'Jauge d’exposition', value: 'Correction'),
    );
    // La règle ne change pas.
    expect(peintre(tester).position, 4);
    semantique.dispose();
  });

  testWidgets('au-delà de ±3 IL : butée avec flèche, valeur exacte', (
    tester,
  ) async {
    await tester.pumpWidget(enveloppe(const JaugeIL(ecartTiers: 12)));
    await tester.pumpAndSettle();
    expect(peintre(tester).position, 9);
    expect(peintre(tester).butee, 1);
    expect(find.text('Surexposée de 4\u00A0IL'), findsOneWidget);

    await tester.pumpWidget(enveloppe(const JaugeIL(ecartTiers: -10)));
    await tester.pumpAndSettle();
    expect(peintre(tester).position, -9);
    expect(peintre(tester).butee, -1);
    expect(find.text('Sous-exposée de 3\u00A0IL\u00A01/3'), findsOneWidget);

    await tester.pumpWidget(enveloppe(const JaugeIL(ecartTiers: 9)));
    await tester.pumpAndSettle();
    expect(peintre(tester).butee, 0);
  });

  testWidgets('aiguille animée en 200 ms', (tester) async {
    await tester.pumpWidget(enveloppe(const JaugeIL(ecartTiers: 0)));
    await tester.pumpWidget(enveloppe(const JaugeIL(ecartTiers: 6)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(peintre(tester).position, inExclusiveRange(0, 6));
    await tester.pump(const Duration(milliseconds: 150));
    expect(peintre(tester).position, 6);
  });

  testWidgets('« réduire les animations » : aiguille déplacée aussitôt', (
    tester,
  ) async {
    await tester.pumpWidget(
      enveloppe(const JaugeIL(ecartTiers: 0), reduireAnimations: true),
    );
    await tester.pumpWidget(
      enveloppe(const JaugeIL(ecartTiers: 6), reduireAnimations: true),
    );
    await tester.pump();
    expect(peintre(tester).position, 6);
  });

  testWidgets('TalkBack : nom et état lus ensemble', (tester) async {
    final poignee = tester.ensureSemantics();
    await tester.pumpWidget(enveloppe(const JaugeIL(ecartTiers: -2)));
    expect(
      tester.getSemantics(find.byType(JaugeIL)),
      matchesSemantics(
        label: 'Jauge d’exposition',
        value: 'Sous-exposée de 2/3\u00A0IL',
      ),
    );
    poignee.dispose();
  });

  testWidgets('chiffres de la règle à la taille de texte du système', (
    tester,
  ) async {
    await tester.pumpWidget(enveloppe(const JaugeIL(ecartTiers: 0)));
    final normale = tester.getSize(dessin).height;
    petitEcran(tester);
    await tester.pumpWidget(
      enveloppe(const JaugeIL(ecartTiers: 0), echelle: 2),
    );
    expect(tester.takeException(), isNull);
    expect(peintre(tester).echelleTexte, const TextScaler.linear(2));
    expect(tester.getSize(dessin).height, greaterThan(normale));
  });

  testWidgets('aucun TextPainter laissé sans dispose()', (tester) async {
    final vivants = suivreTextPainters();
    await tester.pumpWidget(enveloppe(const JaugeIL(ecartTiers: 0)));
    // Aiguille animée : plusieurs images, donc plusieurs passages dans paint.
    await tester.pumpWidget(enveloppe(const JaugeIL(ecartTiers: 6)));
    await tester.pumpAndSettle();
    expect(peintre(tester).position, 6);
    await tester.pumpWidget(const SizedBox());
    expect(vivants, isEmpty);
  });
}
