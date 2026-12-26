import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/app/lien_outil.dart';
import 'package:phanelie/calcul/identifiants.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/calcul/prereglage.dart';
import 'package:phanelie/commun/a_savoir.dart';
import 'package:phanelie/outils/collimateurs/ecran_collimateurs.dart';

import '../commun/aide_widgets.dart';

const mouvement = Prereglage(modeCollimateurs: ModeCollimateurs.mouvement);

void main() {
  testWidgets('ouvre l’outil avec son préréglage', (tester) async {
    await tester.pumpWidget(
      enveloppe(
        const LienOutil(
          OutilId.collimateurs,
          texte: 'AF continu ?',
          prereglage: mouvement,
        ),
      ),
    );
    await tester.tap(find.text('AF continu ?'));
    await tester.pumpAndSettle();
    final ecran = tester.widget<EcranCollimateurs>(
      find.byType(EcranCollimateurs),
    );
    expect(ecran.prereglage, same(mouvement));
  });

  testWidgets('version web : le lien vers la Prise de vue disparaît, pas les '
      'autres', (tester) async {
    for (final web in [false, true]) {
      for (final outil in OutilId.values) {
        await tester.pumpWidget(
          enveloppe(LienOutil(outil, texte: 'lien', web: web)),
        );
        expect(
          find.text('lien'),
          web && outil == OutilId.priseDeVue ? findsNothing : findsOneWidget,
          reason: '${outil.name}, web : $web',
        );
      }
    }
  });

  testWidgets('« Voir aussi » : titre lu comme tel, zones tactiles ≥ 48 dp, '
      '320 dp et texte ×2 sans débordement', (tester) async {
    final semantique = tester.ensureSemantics();
    tester.view
      ..physicalSize = const Size(320, 4000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppliTest(
        theme: themes['jour'],
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 4000),
              textScaler: TextScaler.linear(2),
            ),
            child: Builder(
              builder: (context) => ListView(
                children: blocsVoirAussi(context, [
                  for (final o in OutilId.values)
                    (outil: o, apport: 'ce qu’on y trouve', prereglage: null),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
    expect(
      tester.getSemantics(find.text(titreVoirAussi)),
      isSemantics(label: titreVoirAussi, isHeader: true),
    );
    expect(find.text('Exposition\u00A0: ce qu’on y trouve'), findsOneWidget);
    expect(find.byType(TextButton), findsNWidgets(OutilId.values.length));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    expect(tester.takeException(), isNull);
    semantique.dispose();
  });
}
