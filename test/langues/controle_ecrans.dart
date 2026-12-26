// Contrôle de tous les écrans dans une langue : ni débordement, ni mot coupé.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/outils/parcours/donnees_parcours.dart';
import 'package:phanelie/theme/theme.dart';

import '../commun/aide_widgets.dart';
import '../commun/donnees_reelles.dart';
import '../commun/ecrans.dart';
import 'defauts_affichage.dart';
import 'langue_fictive.dart';

/// Écran entier dans la hauteur, puis hauteur d'un téléphone : un tableau de
/// réglages ou une barre fixe peut n'y manquer de place qu'en bas.
const _hauteurs = [6000.0, 740.0];

/// Un test par écran, en 360 dp de large, à 100 % et 200 %, avec les vrais
/// textes de [langue] ; `null` : la langue fictive.
void controlerEcrans(Langue? langue) {
  final fictive = langue == null;
  final lue = langue ?? Langue.fr;
  final traduire = fictive ? jsonFictif : null;
  final fiches = fichesReelles(langue: lue, traduire: traduire);
  final parcours = DonneesParcours(
    etapes: etapesReelles(langue: lue, traduire: traduire),
    fiches: fiches,
  );
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (fictive) servirDonneesFictives();
    await chargerDonnees(langue: lue);
  });
  setUp(reinitialiser);

  final journal = Platform.environment['JOURNAL'];
  for (final MapEntry(key: nom, value: ecran) in ecrans(
    fiches,
    parcours,
  ).entries) {
    testWidgets(nom, (tester) async {
      await chargerPolices(tester);
      final semantique = tester.ensureSemantics();
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.devicePixelRatio = 1;
      final defauts = <String>[];

      for (final echelle in [1.0, 2.0]) {
        tester.platformDispatcher.textScaleFactorTestValue = echelle;
        for (final hauteur in _hauteurs) {
          // En hauteur réelle, seuls les débordements comptent.
          final entier = hauteur == _hauteurs.first;
          tester.view.physicalSize = Size(
            360,
            entier ? hauteur * echelle : hauteur,
          );
          await tester.pumpWidget(const SizedBox());
          final d = await debordements(() async {
            await tester.pumpWidget(
              fictive
                  ? AppliFictive(theme: themeJour, home: ecran())
                  : AppliTraduite(langue: lue, theme: themeJour, home: ecran()),
            );
            await stabiliser(tester);
          });
          defauts.addAll([
            for (final x in {...d, if (entier) ...textesCoupes(tester)})
              '×$echelle ${entier ? '' : '(740 dp) '}$x',
          ]);
          if (entier && echelle == 1 && fictive) {
            defauts.addAll([
              for (final t in textesSansRepere(tester))
                if (!sansRepereAdmis(t)) 'sans repère : $t',
              for (final t in insertionsSansRepere) 'inséré sans repère : $t',
            ]);
            insertionsSansRepere.clear();
          }
        }
      }
      semantique.dispose();
      if (journal != null) {
        File(journal).writeAsStringSync(
          [for (final d in defauts) '$nom | $d\n'].join(),
          mode: FileMode.append,
        );
      }
      expect(defauts, isEmpty, reason: defauts.join('\n'));
    });
  }
}
