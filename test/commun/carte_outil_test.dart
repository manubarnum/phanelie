import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/annotation_carnet.dart';
import 'package:phanelie/commun/carte_outil.dart';
import 'package:phanelie/theme/couleurs.dart';
import 'package:phanelie/theme/styles.dart';

import 'aide_widgets.dart';

const _description = 'La zone de netteté selon l’ouverture et la focale.';

CarteOutil carte({
  bool bientot = false,
  bool reserveAndroid = false,
  VoidCallback? onOuvrir,
}) => CarteOutil(
  icone: Icons.center_focus_strong_outlined,
  titre: 'Profondeur de champ',
  description: _description,
  bientot: bientot,
  reserveAndroid: reserveAndroid,
  onOuvrir: onOuvrir,
);

void main() {
  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    testWidgets('thème $nom : titre Fraunces, description, icône', (
      tester,
    ) async {
      final c = theme.extension<CouleursPhanelie>()!;
      await tester.pumpWidget(enveloppe(carte(onOuvrir: () {}), theme: theme));
      final titre = tester.widget<Text>(find.text('Profondeur de champ'));
      expect(titre.style!.fontFamily, policeTitres);
      expect(find.text(_description), findsOneWidget);
      expect(tester.widget<Icon>(find.byType(Icon)).color, c.textePrincipal);
      expect(find.byType(AnnotationCarnet), findsNothing);
    });
  }

  testWidgets('toucher la carte ouvre l\'outil', (tester) async {
    var ouvert = 0;
    await tester.pumpWidget(enveloppe(carte(onOuvrir: () => ouvert++)));
    await tester.tap(find.byType(CarteOutil));
    expect(ouvert, 1);
  });

  testWidgets('outil à venir : « Bientôt », ne s\'ouvre pas', (tester) async {
    final poignee = tester.ensureSemantics();
    var ouvert = 0;
    await tester.pumpWidget(
      enveloppe(carte(bientot: true, onOuvrir: () => ouvert++)),
    );
    expect(find.text('Bientôt'), findsOneWidget);
    await tester.tap(find.byType(CarteOutil));
    expect(ouvert, 0);
    expect(
      tester.getSemantics(find.byType(CarteOutil)),
      matchesSemantics(
        label: 'Profondeur de champ, bientôt disponible',
        hint: _description,
        isButton: true,
        hasEnabledState: true,
      ),
    );
    poignee.dispose();
  });

  testWidgets('outil réservé à Android (web) : le dit, même à la place de '
      '« Bientôt », et ne s\'ouvre pas', (tester) async {
    final poignee = tester.ensureSemantics();
    var ouvert = 0;
    await tester.pumpWidget(
      enveloppe(
        carte(bientot: true, reserveAndroid: true, onOuvrir: () => ouvert++),
      ),
    );
    expect(find.text('Dans l’appli Android'), findsOneWidget);
    expect(find.text('Bientôt'), findsNothing);
    await tester.tap(find.byType(CarteOutil));
    expect(ouvert, 0);
    expect(
      tester.getSemantics(find.byType(CarteOutil)),
      matchesSemantics(
        label: 'Profondeur de champ, dans l’appli Android',
        hint: _description,
        isButton: true,
        hasEnabledState: true,
      ),
    );
    poignee.dispose();
  });

  testWidgets('TalkBack : un bouton avec titre et description', (tester) async {
    final poignee = tester.ensureSemantics();
    await tester.pumpWidget(enveloppe(carte(onOuvrir: () {})));
    expect(
      tester.getSemantics(find.byType(CarteOutil)),
      matchesSemantics(
        label: 'Profondeur de champ',
        hint: _description,
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    poignee.dispose();
  });

  testWidgets('texte agrandi ×2 sur petit écran : aucun débordement', (
    tester,
  ) async {
    petitEcran(tester);
    for (final c in [carte(bientot: true), carte(reserveAndroid: true)]) {
      await tester.pumpWidget(enveloppe(c, echelle: 2));
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(CarteOutil)).height,
        greaterThanOrEqualTo(48),
      );
    }
  });
}
