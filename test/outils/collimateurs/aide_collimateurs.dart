// Ouvrir l'écran « Collimateurs et mise au point » et s'en servir, dans les
// tests.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/collimateurs.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/calcul/prereglage.dart';
import 'package:phanelie/commun/viseur_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/ecran_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/photos_defi.dart';
import 'package:phanelie/outils/collimateurs/scenes_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/textes_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/vue_trois_plans.dart';

import '../../commun/aide_widgets.dart';

const ins = '\u00A0';

const mouvement = Prereglage(modeCollimateurs: ModeCollimateurs.mouvement);
const defi = Prereglage(modeCollimateurs: ModeCollimateurs.defi);

final viseur = find.byType(ViseurCollimateurs);

/// Le réglage du viseur, dans l'arbre lu par TalkBack.
final reglageViseur = find.semantics.byLabel(textes.viseurNom);

/// Ouvre l'écran, une fois les photos lues, sauf si [lire] est faux.
Future<void> ouvrir(
  WidgetTester tester, {
  Prereglage? prereglage,
  ThemeData? theme,
  Size taille = const Size(800, 3000),
  double echelle = 1,
  bool lire = true,
}) async {
  tester.view
    ..physicalSize = taille
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = echelle;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    AppliTest(
      theme: theme ?? themes['jour'],
      home: EcranCollimateurs(prereglage: prereglage),
    ),
  );
  if (lire) await lirePhotos(tester);
}

/// Laisse se lire les photos, hors du temps simulé.
Future<void> lirePhotos(WidgetTester tester) async {
  final contexte = tester.element(find.byType(EcranCollimateurs));
  await tester.runAsync(
    () => Future.wait([
      for (final photo in [photoBranche, ...photosDefi])
        for (final calque in photo.calques)
          precacheImage(AssetImage(calque), contexte),
    ]),
  );
  // La photo affichée, puis la suivante.
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

Future<void> changerMode(WidgetTester tester, ModeCollimateurs mode) async {
  await tester.tap(find.text(nomMode(textes, mode)));
  await tester.pump();
}

/// Place du collimateur [i] à l'écran.
Offset place(WidgetTester tester, int i) {
  final cadre = tester.getRect(viseur);
  final c = collimateurs[i];
  return cadre.topLeft + Offset(c.x * cadre.width, c.y * cadre.height);
}

Future<void> viser(WidgetTester tester, int i) async {
  await tester.tapAt(place(tester, i));
  await tester.pump();
}

/// Flou de chaque plan de l'image (en Mouvement, la loupe a les mêmes).
List<double> taches(WidgetTester tester) =>
    tester.widget<VueTroisPlans>(find.byType(VueTroisPlans).first).taches;
