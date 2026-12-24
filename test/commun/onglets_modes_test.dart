import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/onglets_modes.dart';

import 'aide_widgets.dart';

const modes = ['Découverte', 'Mouvement', 'Défi'];

Future<List<String>> poser(
  WidgetTester tester, {
  double largeur = 328,
  double echelle = 1,
}) async {
  tester.platformDispatcher.textScaleFactorTestValue = echelle;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final choix = <String>[];
  await tester.pumpWidget(
    enveloppe(
      Center(
        child: SizedBox(
          width: largeur,
          child: OngletsModes(
            modes: modes,
            nom: (m) => m,
            choisi: 'Mouvement',
            onChoix: choix.add,
          ),
        ),
      ),
    ),
  );
  return choix;
}

void main() {
  testWidgets('toucher un autre mode le choisit ; le mode choisi est annoncé', (
    tester,
  ) async {
    final semantique = tester.ensureSemantics();
    final choix = await poser(tester);
    await tester.tap(find.text('Défi'));
    await tester.tap(find.text('Mouvement'));
    expect(choix, ['Défi']);
    for (final m in modes) {
      expect(
        tester.getSemantics(find.text(m)),
        isSemantics(
          label: m,
          isSelected: m == 'Mouvement',
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
        reason: m,
      );
    }
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    semantique.dispose();
  });

  testWidgets('trois noms sur une ligne à 320 dp, même en texte ×2', (
    tester,
  ) async {
    await poser(tester, largeur: 288, echelle: 2);
    final cadre = tester.getRect(find.byType(OngletsModes<String>));
    for (final (i, m) in modes.indexed) {
      final texte = tester.getRect(find.text(m));
      final segment = Rect.fromLTWH(
        cadre.left + i * 96,
        cadre.top,
        96,
        cadre.height,
      );
      expect(segment.contains(texte.topLeft), isTrue, reason: m);
      expect(segment.contains(texte.bottomRight), isTrue, reason: m);
      expect(
        tester.getSize(find.text(m)).height,
        tester.getSize(find.text('Défi')).height,
        reason: '$m : une seule ligne',
      );
    }
    expect(tester.takeException(), isNull);
  });
}
