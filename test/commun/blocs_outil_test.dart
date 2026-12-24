import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/blocs_outil.dart';

import 'aide_widgets.dart';

void main() {
  testWidgets('résultat : TalkBack annonce le message seul ; l’aide se lit à '
      'part', (tester) async {
    final semantique = tester.ensureSemantics();
    await tester.pumpWidget(
      enveloppe(
        const CarteResultat('Le message.', reussi: false, aide: 'L’aide.'),
      ),
    );
    expect(
      tester.getSemantics(find.text('Le message.')),
      isSemantics(label: 'Le message.', isLiveRegion: true),
    );
    expect(
      tester.getSemantics(find.text('L’aide.')),
      isSemantics(label: 'L’aide.', isLiveRegion: false),
    );
    semantique.dispose();
  });

  testWidgets('résultat : une icône selon la réussite, jamais la couleur '
      'seule', (tester) async {
    for (final (reussi, icone) in [
      (true, Icons.check_circle),
      (false, Icons.info_outline),
    ]) {
      await tester.pumpWidget(
        enveloppe(CarteResultat('Le message.', reussi: reussi)),
      );
      expect(tester.widget<Icon>(find.byType(Icon)).icon, icone);
    }
  });

  testWidgets('pastilles : le groupe est nommé, le choix est renvoyé', (
    tester,
  ) async {
    final semantique = tester.ensureSemantics();
    final choix = <int>[];
    await tester.pumpWidget(
      enveloppe(
        ChoixPastilles(
          titre: 'Le groupe',
          valeurs: const [1, 2],
          nom: (n) => 'choix $n',
          choisie: 1,
          onChoix: choix.add,
        ),
      ),
    );
    expect(find.semantics.byLabel('Le groupe'), findsOne);
    await tester.tap(find.text('choix 2'));
    expect(choix, [2]);
    semantique.dispose();
  });
}
