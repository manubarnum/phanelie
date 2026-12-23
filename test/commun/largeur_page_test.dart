import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/app/appli.dart';
import 'package:phanelie/app/ecran_a_propos.dart';
import 'package:phanelie/app/ecran_demarrage.dart';
import 'package:phanelie/app/textes_accueil.dart';
import 'package:phanelie/commun/largeur_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'aide_widgets.dart';

void fenetre(WidgetTester tester, double largeur, [double hauteur = 1080]) {
  tester.view
    ..physicalSize = Size(largeur, hauteur)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('marges de lecture : inchangées sur un téléphone, texte de '
      '720 dp au plus et centré au-delà', (tester) async {
    late EdgeInsets simples, interieures;
    Future<void> mesurer(double largeur) async {
      fenetre(tester, largeur);
      await tester.pumpWidget(
        enveloppe(
          Builder(
            builder: (context) {
              simples = margesLecture(context, const EdgeInsets.all(16));
              interieures = margesLecture(
                context,
                const EdgeInsets.only(top: 16, bottom: 32),
                interieur: 16,
              );
              return const SizedBox();
            },
          ),
        ),
      );
    }

    for (final largeur in [320.0, 412.0, 752.0]) {
      await mesurer(largeur);
      expect(simples, const EdgeInsets.all(16), reason: '$largeur');
      expect(interieures, const EdgeInsets.only(top: 16, bottom: 32));
    }
    await mesurer(1200);
    expect(simples, const EdgeInsets.fromLTRB(240, 16, 240, 16));
    expect(interieures, const EdgeInsets.fromLTRB(224, 16, 224, 32));
  });

  testWidgets('version web : appli centrée, 1 200 dp au plus ; '
      'redimensionner garde l’écran ouvert', (tester) async {
    SharedPreferences.setMockInitialValues({});
    fenetre(tester, 1920);
    await tester.pumpWidget(const AppliPhanelie(web: true));
    await tester.pumpAndSettle();
    final navigateur = find.byType(Navigator);
    expect(tester.getRect(navigateur), const Rect.fromLTWH(360, 0, 1200, 1080));
    final portes = find.byType(EcranPortes);
    expect(MediaQuery.sizeOf(tester.element(portes)), const Size(1200, 1080));
    final etat = tester.state(navigateur);

    tester.view.physicalSize = const Size(400, 800);
    await tester.pumpAndSettle();
    expect(tester.getRect(navigateur), const Rect.fromLTWH(0, 0, 400, 800));
    expect(tester.state(navigateur), same(etat));
  });

  testWidgets('Android : toute la largeur, sans cadre', (tester) async {
    SharedPreferences.setMockInitialValues({});
    fenetre(tester, 1920);
    await tester.pumpWidget(const AppliPhanelie(web: false));
    await tester.pumpAndSettle();
    expect(find.byType(CadreGrandEcran), findsNothing);
    expect(tester.getSize(find.byType(Navigator)).width, 1920);
  });

  testWidgets('À propos sur un écran large : lignes de 720 dp', (tester) async {
    fenetre(tester, 1200, 2000);
    await tester.pumpWidget(
      MaterialApp(theme: themes['jour'], home: const EcranAPropos()),
    );
    await tester.pumpAndSettle();
    final r = tester.getRect(find.text(paragraphesAPropos().first));
    expect(r.left, 240);
    expect(r.right, lessThanOrEqualTo(960));
  });
}
