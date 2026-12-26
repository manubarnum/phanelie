import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/avant_apres.dart';

import 'aide_widgets.dart';

/// Largeur de la comparaison, en dp.
const double largeur = 300;

Future<void> poser(WidgetTester tester) => tester.pumpWidget(
  enveloppe(
    Center(
      child: SizedBox(
        width: largeur,
        child: AvantApres(
          description: 'essai',
          avant: Container(color: Colors.red),
          apres: Container(color: Colors.blue),
        ),
      ),
    ),
  ),
);

/// Le réglage du séparateur, dans l'arbre lu par TalkBack.
SemanticsNode reglage() =>
    find.semantics.byLabel(textes.avantApresSeparateur).evaluate().single;

void main() {
  final zone = find.byType(AvantApres);

  testWidgets('étiquettes, séparateur au doigt et appui long', (tester) async {
    final semantique = tester.ensureSemantics();
    await poser(tester);
    expect(find.text('Avant'), findsOneWidget);
    expect(find.text('Après'), findsOneWidget);
    expect(reglage().value, '50 % avant');

    await tester.tapAt(tester.getTopLeft(zone) + const Offset(largeur / 4, 50));
    await tester.pump();
    expect(reglage().value, '25 % avant');

    final geste = await tester.startGesture(tester.getCenter(zone));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    expect(find.text('Après'), findsNothing);
    await geste.up();
    await tester.pump();
    expect(find.text('Après'), findsOneWidget);
    semantique.dispose();
  });

  testWidgets('TalkBack : images décrites à part, séparateur réglé par pas de '
      '10 %, sans autre geste', (tester) async {
    final semantique = tester.ensureSemantics();
    await poser(tester);
    expect(
      tester.getSemantics(zone),
      isSemantics(
        isImage: true,
        isSlider: false,
        label: 'Avant / après\u00A0: essai',
        value: '',
      ),
    );
    expect(
      reglage(),
      isSemantics(
        isSlider: true,
        label: 'Séparateur',
        value: '50 % avant',
        increasedValue: '60 % avant',
        decreasedValue: '40 % avant',
      ),
    );

    final separateur = find.semantics.byLabel(textes.avantApresSeparateur);
    tester.semantics.increase(separateur);
    await tester.pump();
    expect(reglage().value, '60 % avant');
    tester.semantics.decrease(separateur);
    await tester.pump();
    tester.semantics.decrease(separateur);
    await tester.pump();
    expect(reglage().value, '40 % avant');

    // Ni appui, qui le remettrait au milieu, ni défilement : sur Android,
    // TalkBack le préfère au réglage, et le séparateur resterait bloqué.
    final donnees = reglage().getSemanticsData();
    expect(
      SemanticsAction.values.where(donnees.hasAction),
      unorderedEquals([SemanticsAction.increase, SemanticsAction.decrease]),
    );
    semantique.dispose();
  });
}
