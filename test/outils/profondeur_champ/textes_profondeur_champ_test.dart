import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/capteurs.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/profondeur_champ.dart';
import 'package:phanelie/outils/profondeur_champ/textes_profondeur_champ.dart';

import '../../commun/aide_widgets.dart';

const ins = '\u00A0';

/// Gluon après la barre de « f/8 » : pas de retour à la ligne.
const gluon = '\u2060';

void main() {
  final pleinFormat = capteurParId(CapteurId.pleinFormat);
  final apsc = capteurParId(CapteurId.apscNikon);
  final n8 = nombreOuvertureExact(15);
  final h = hyperfocaleMm(50, n8, 0.030);

  test('focales', () {
    expect(libelleFocale(textes, 50), '50${ins}mm');
    expect(libelleFocale(textes, 2.6), '2,6${ins}mm');
    expect(libelleEquivalent(textes, 50, apsc), '≈${ins}75${ins}mm éq.');
    expect(libelleEquivalent(textes, 50, pleinFormat), isNull);
    // Module principal du téléphone : 4,8 × 5,4 = 25,92 mm, arrondi ; le
    // cran de 24 mm ne sert qu'au changement de format (décision D13).
    expect(
      libelleEquivalent(textes, 4.8, capteurParId(CapteurId.smartphone)),
      '≈${ins}26${ins}mm éq.',
    );
  });

  test('distances : cm sous 1 m, puis deux décimales au plus', () {
    expect(libelleDistance(textes, 850), '85${ins}cm');
    expect(libelleDistance(textes, 999), '1${ins}m');
    // 995 mm arrondit à 100 cm, mais 0,995 est stocké 0,99499… : « 0,99 m ».
    expect(libelleDistance(textes, 995), '1${ins}m');
    expect(libelleDistance(textes, 2338), '2,34${ins}m');
    expect(libelleDistance(textes, 3000), '3${ins}m');
    expect(libelleDistance(textes, 10466.7), '10,47${ins}m');
    expect(libelleDistance(textes, 10500), '10,5${ins}m');
    expect(libelleDistance(textes, 120000), '120${ins}m');
    // Dès 100 m, au mètre près : hyperfocale du 600 mm à f/1.4.
    expect(libelleDistance(textes, 150500), '151${ins}m');
    expect(libelleDistance(textes, 8485881), '8\u202F486${ins}m');
    expect(libelleDistance(textes, double.infinity), '∞');
  });

  test('zone nette : 50 mm, f/8, plein format, 3 m', () {
    final z = zoneNettete(50, n8, 0.030, 3000);
    expect(libelleZone(textes, z), 'Net de 2,34${ins}m à 4,19${ins}m');
    expect(libelleTotal(textes, z), '1,85${ins}m');
    expect(
      libelleRepartition(textes, z),
      '66${ins}cm devant · 1,19${ins}m derrière',
    );
  });

  test('mise au point à l\'hyperfocale : jusqu\'à l\'infini', () {
    final z = zoneNettete(50, n8, 0.030, h);
    expect(libelleZone(textes, z), 'Net de 5,23${ins}m à l’infini');
    expect(libelleTotal(textes, z), 'infinie');
    expect(libelleRepartition(textes, z), '5,23${ins}m devant');
  });

  test('petite profondeur : 50 mm, f/1.4, plein format, 40 cm', () {
    // Proche 397,64 mm, lointaine 402,39 mm : 4,75 mm au total, que
    // l'arrondi au centimètre affichait « 0 cm ».
    final z = zoneNettete(50, nombreOuvertureExact(0), 0.030, 400);
    expect(libelleZone(textes, z), 'Net sur 4,75${ins}mm autour de 40${ins}cm');
    expect(libelleTotal(textes, z), '4,75${ins}mm');
    expect(
      libelleRepartition(textes, z),
      '2,36${ins}mm devant · 2,39${ins}mm derrière',
    );
  });

  test('profondeur entre 1 et 10 cm : au millimètre près', () {
    // 50 mm, f/8, plein format, 50 cm : de 479,3 à 522,6 mm, 43,3 mm au total.
    final z = zoneNettete(50, n8, 0.030, 500);
    expect(libelleZone(textes, z), 'Net sur 4,3${ins}cm autour de 50${ins}cm');
    // Dès 10 cm, les deux limites se distinguent au centimètre.
    final z2 = zoneNettete(50, n8, 0.030, 900);
    expect(z2.totaleMm, greaterThan(100));
    expect(libelleZone(textes, z2), startsWith('Net de '));
  });

  test('aide : espace insécable avant les deux-points', () {
    expect(
      textes.hyperfocaleAide,
      'Avec la mise au point à l’hyperfocale, tout paraît net de la moitié '
      'de cette distance à l’infini$ins: un bon réglage de départ en paysage.',
    );
    expect(
      textes.macroAide,
      contains('en tient compte$ins: à compenser soi-même'),
    );
    expect(textes.macroAide, contains('flash ou une cellule à main.'));
    // Au changement de format, le grossissement est gardé : un petit
    // capteur affiche moins de profondeur (APS-C, 1:1, f/8 : 0,64 mm).
    expect(
      textes.macroAide,
      contains(
        'À grossissement égal, le cadre est plus serré sur un petit capteur, '
        'et la profondeur de champ plus faible.',
      ),
    );
  });

  test('hyperfocale et profondeur', () {
    expect(libelleHyperfocale(textes, h), 'Hyperfocale$ins: 10,47${ins}m');
    expect(
      libelleProfondeur(textes, zoneNettete(50, n8, 0.030, 3000)),
      'Profondeur de champ$ins: 1,85${ins}m · 66${ins}cm devant · '
      '1,19${ins}m derrière',
    );
  });

  test('macro : longueurs, grossissement, ouverture effective, perte', () {
    expect(libelleLongueur(textes, 0.96), '0,96${ins}mm');
    // Macro à f/8 : 1:5 → 14,4 mm, 1:8 → 34,6 mm, 1:4 → 9,6 mm.
    expect(libelleLongueur(textes, 14.4), '1,4${ins}cm');
    expect(libelleLongueur(textes, 34.56), '3,5${ins}cm');
    expect(libelleLongueur(textes, 9.6), '9,6${ins}mm');
    expect(libelleLongueur(textes, 52.8), '5,3${ins}cm');
    expect(libelleLongueur(textes, 90), '9${ins}cm');
    expect(libelleLongueur(textes, 660), '66${ins}cm');
    expect(grossissements.map(libelleGrossissement), [
      '1:10', '1:8', '1:5', '1:4', '1:3', '1:2', '1:1', //
    ]);
    expect(libelleOuvertureEffective(16), 'f/16');
    expect(libelleOuvertureEffective(8.8), 'f/9');
    expect(libelleOuvertureEffective(12), 'f/13');
    expect(libelleOuvertureEffective(45.25), 'f/45');
    expect(
      libellePerteLumiere(textes, 2),
      'Perte de lumière$ins: ≈${ins}2${ins}IL',
    );
    expect(
      libellePerteLumiere(textes, 1.17),
      'Perte de lumière$ins: ≈${ins}1,2${ins}IL',
    );
    expect(
      libelleProfondeurMacro(textes, 0.96),
      'Profondeur de champ$ins: 0,96${ins}mm',
    );
    expect(
      libelleOuvertureEffectiveComplete(textes, 16),
      'Ouverture effective$ins: f/${gluon}16',
    );
  });
}
