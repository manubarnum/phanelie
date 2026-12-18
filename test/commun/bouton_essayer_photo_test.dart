import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/bouton_essayer_photo.dart';
import 'package:phanelie/theme/couleurs.dart';

import 'aide_widgets.dart';

void main() {
  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    testWidgets('thème $nom : bouton secondaire avec icône et libellé', (
      tester,
    ) async {
      final c = theme.extension<CouleursPhanelie>()!;
      await tester.pumpWidget(
        enveloppe(BoutonEssayerPhoto(onEssayer: () {}), theme: theme),
      );
      expect(find.byIcon(Icons.photo_camera_outlined), findsOneWidget);
      expect(find.text(BoutonEssayerPhoto.libelle), findsOneWidget);
      final texte = tester.widget<RichText>(
        find.descendant(
          of: find.text(BoutonEssayerPhoto.libelle),
          matching: find.byType(RichText),
        ),
      );
      expect(texte.text.style!.color, isNot(c.fond));
    });
  }

  testWidgets('toucher ouvre la Prise de vue', (tester) async {
    var ouvert = 0;
    await tester.pumpWidget(
      enveloppe(BoutonEssayerPhoto(onEssayer: () => ouvert++)),
    );
    await tester.tap(find.text(BoutonEssayerPhoto.libelle));
    expect(ouvert, 1);
  });

  testWidgets('TalkBack et zone tactile ≥ 48 dp', (tester) async {
    final poignee = tester.ensureSemantics();
    await tester.pumpWidget(enveloppe(BoutonEssayerPhoto(onEssayer: () {})));
    expect(
      tester.getSemantics(find.byType(OutlinedButton)),
      matchesSemantics(
        label: BoutonEssayerPhoto.libelle,
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    poignee.dispose();
  });

  testWidgets('désactivé sans action', (tester) async {
    await tester.pumpWidget(
      enveloppe(const BoutonEssayerPhoto(onEssayer: null)),
    );
    expect(
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).enabled,
      isFalse,
    );
  });

  testWidgets('texte agrandi ×2 sur petit écran : aucun débordement', (
    tester,
  ) async {
    petitEcran(tester);
    await tester.pumpWidget(
      enveloppe(BoutonEssayerPhoto(onEssayer: () {}), echelle: 2),
    );
    expect(tester.takeException(), isNull);
  });
}
