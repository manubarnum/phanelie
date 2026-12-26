import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/message_limite.dart';
import 'package:phanelie/theme/couleurs.dart';

import 'aide_widgets.dart';

void main() {
  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    testWidgets('thème $nom : cadenas, bordure « limite » et texte', (
      tester,
    ) async {
      await tester.pumpWidget(enveloppe(const MessageLimite(), theme: theme));
      final c = theme.extension<CouleursPhanelie>()!;
      expect(find.text(textes.limiteAtteinte), findsOneWidget);
      final icone = tester.widget<Icon>(find.byIcon(Icons.lock));
      expect(icone.color, c.etatLimite);
      final boite = tester.widget<Container>(
        find.descendant(
          of: find.byType(MessageLimite),
          matching: find.byType(Container),
        ),
      );
      final bordure = (boite.decoration! as BoxDecoration).border! as Border;
      expect(bordure.top.color, c.etatLimite);
    });
  }

  testWidgets('TalkBack : annoncé dès son apparition', (tester) async {
    final poignee = tester.ensureSemantics();
    await tester.pumpWidget(enveloppe(const MessageLimite()));
    expect(
      tester.getSemantics(find.byType(MessageLimite)),
      matchesSemantics(label: textes.limiteAtteinte, isLiveRegion: true),
    );
    poignee.dispose();
  });

  testWidgets('texte agrandi ×2 sur petit écran : aucun débordement', (
    tester,
  ) async {
    petitEcran(tester);
    await tester.pumpWidget(enveloppe(const MessageLimite(), echelle: 2));
    expect(tester.takeException(), isNull);
  });
}
