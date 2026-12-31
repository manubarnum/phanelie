import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/fiches.dart';
import 'package:phanelie/calcul/identifiants.dart';
import 'package:phanelie/commun/carte_fiche_sujet.dart';
import 'package:phanelie/theme/couleurs.dart';
import 'package:phanelie/theme/styles.dart';

import 'aide_widgets.dart';
import 'donnees_reelles.dart';

void main() {
  final fiches = fichesReelles();
  FicheSujet fiche(FicheSujetId id) => fiches.firstWhere((f) => f.id == id);
  final portrait = fiche(FicheSujetId.portrait);

  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    testWidgets('thème $nom : titre, réglages clés en Mono, bouton principal', (
      tester,
    ) async {
      final c = theme.extension<CouleursPhanelie>()!;
      await tester.pumpWidget(
        enveloppe(
          CarteFicheSujet(fiche: portrait, onEssayer: () {}),
          theme: theme,
        ),
      );
      expect(
        tester.widget<Text>(find.text('Portrait')).style!.fontFamily,
        policeTitres,
      );
      final cles = tester.widget<Text>(find.text(reglagesCles(portrait)));
      expect(cles.style!.fontFamily, policeValeurs);
      final bouton = tester.widget<Material>(
        find.descendant(
          of: find.byType(FilledButton),
          matching: find.byType(Material),
        ),
      );
      expect(bouton.color, c.boutonFond);
    });
  }

  testWidgets('« Voir la fiche » ouvre la fiche', (tester) async {
    var ouverte = 0;
    await tester.pumpWidget(
      enveloppe(CarteFicheSujet(fiche: portrait, onEssayer: () => ouverte++)),
    );
    await tester.tap(find.text('Voir la fiche'));
    expect(ouverte, 1);
    expect(
      tester.getSize(find.byType(FilledButton)).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('toucher le titre ou les réglages ouvre aussi la fiche', (
    tester,
  ) async {
    var ouverte = 0;
    await tester.pumpWidget(
      enveloppe(CarteFicheSujet(fiche: portrait, onEssayer: () => ouverte++)),
    );
    await tester.tap(find.text('Portrait'));
    await tester.tap(find.text(reglagesCles(portrait)));
    expect(ouverte, 2);
  });

  testWidgets('TalkBack : réglages lus sans « point médian », bouton nommé', (
    tester,
  ) async {
    final poignee = tester.ensureSemantics();
    await tester.pumpWidget(
      enveloppe(CarteFicheSujet(fiche: portrait, onEssayer: () {})),
    );
    expect(
      find.bySemanticsLabel(
        'Réglages clés\u00A0: f/\u20602.8, 85\u00A0mm, 1/250',
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Voir la fiche Portrait'), findsOneWidget);
    // La carte touchable n'ajoute pas un second bouton pour TalkBack.
    expect(
      tester.getSemantics(find.text('Portrait')),
      isSemantics(hasTapAction: false),
    );
    expect(
      tester.getSemantics(find.text('Portrait')),
      matchesSemantics(label: 'Portrait', isHeader: true),
    );
    poignee.dispose();
  });

  testWidgets('étiquette « Défi photo », en toutes lettres, sur les seules '
      'fiches qui en ont un', (tester) async {
    final poignee = tester.ensureSemantics();
    expect(fiches.where((f) => f.defi != null), isNotEmpty);
    for (final f in fiches) {
      await tester.pumpWidget(
        enveloppe(CarteFicheSujet(fiche: f, onEssayer: () {})),
      );
      expect(
        find.bySemanticsLabel(RegExp('Défi photo')),
        f.defi == null ? findsNothing : findsOneWidget,
        reason: f.titre,
      );
    }
    poignee.dispose();
  });

  testWidgets('les 10 fiches, texte agrandi ×2 sur petit écran', (
    tester,
  ) async {
    petitEcran(tester);
    for (final f in fiches) {
      await tester.pumpWidget(
        enveloppe(CarteFicheSujet(fiche: f, onEssayer: () {}), echelle: 2),
      );
      expect(tester.takeException(), isNull, reason: f.titre);
    }
  });
}
