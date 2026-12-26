import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/outils/parcours/donnees_parcours.dart';
import 'package:phanelie/theme/theme.dart';

import '../commun/aide_widgets.dart';
import '../commun/donnees_reelles.dart';
import '../commun/ecrans.dart';
import 'defauts_affichage.dart';
import 'langue_fictive.dart';

/// Textes sans repère, et pourquoi c'est normal.
final _admis = [
  // Accueil : outil de développement, absent de l'appli publiée.
  RegExp(r'^Composants \(debug\)$'),
  // Page « Licences » : textes de Flutter, qui a ses propres traductions, et
  // crédits, écrits dans la langue de l'appli sans `BuildContext`.
  RegExp(
    r'^(Licences|Phanélie|Powered by Flutter|\d+ licences?|Photos d’illustration)$',
  ),
  // Repère de la comparaison : une part et un sigle, puis le texte traduit.
  RegExp(r'^\d+ % (RAW|JPEG)$'),
  RegExp(r'^RAW / JPEG : \['),
  // Commune du lieu par défaut.
  RegExp(r'^(Gournay-en-Bray|76220 · Seine-Maritime)$'),
];

bool _estAdmis(String texte) => texte
    .replaceAll(RegExp('[\u00a0\u202f]'), ' ')
    .split('\n')
    .every((ligne) => _admis.any((a) => a.hasMatch(ligne)));

/// Écran entier dans la hauteur, puis hauteur d'un téléphone : un tableau de
/// réglages ou une barre fixe peut n'y manquer de place qu'en bas.
const _hauteurs = [6000.0, 740.0];

void main() {
  test('mots allongés de 40 %, repères, sigles et valeurs intacts', () {
    expect(fictif('Ouverture'), '[Oöuüveértuüre]');
    expect(fictif('85 mm'), '85 [mm]');
    expect(fictif('ISO 100'), '[ISO 100]');
    final t = TextesFictifs();
    expect(horsReperes(t.photoNumero(numero: '2', total: '9')), isEmpty);
    expect(t.devCourbeLue(points: 1), contains(' 1 poöiïnt '));
  });

  final francais = Platform.environment['FRANCAIS'] != null;
  final traduire = francais ? null : jsonFictif;
  final fiches = fichesReelles(traduire: traduire);
  final parcours = DonneesParcours(
    etapes: etapesReelles(traduire: traduire),
    fiches: fiches,
  );
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (!francais) servirDonneesFictives();
    await chargerDonnees();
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
              francais
                  ? AppliTest(theme: themeJour, home: ecran())
                  : AppliFictive(theme: themeJour, home: ecran()),
            );
            await stabiliser(tester);
          });
          defauts.addAll([
            for (final x in {...d, if (entier) ...textesCoupes(tester)})
              '×$echelle ${entier ? '' : '(740 dp) '}$x',
          ]);
          if (entier && echelle == 1 && !francais) {
            defauts.addAll([
              for (final t in textesSansRepere(tester))
                if (!_estAdmis(t)) 'sans repère : $t',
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
