import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/capteurs.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/profondeur_champ.dart';
import 'package:phanelie/outils/profondeur_champ/textes_profondeur_champ.dart';

const ins = '\u00A0';

/// Gluon après la barre de « f/8 » : pas de retour à la ligne.
const gluon = '\u2060';

void main() {
  final pleinFormat = capteurParId(CapteurId.pleinFormat);
  final apsc = capteurParId(CapteurId.apscNikon);
  final n8 = nombreOuvertureExact(15);
  final h = hyperfocaleMm(50, n8, 0.030);

  test('focales', () {
    expect(libelleFocale(50), '50${ins}mm');
    expect(libelleFocale(2.6), '2,6${ins}mm');
    expect(libelleEquivalent(50, apsc), '≈${ins}75${ins}mm éq.');
    expect(libelleEquivalent(50, pleinFormat), isNull);
    // Module principal du téléphone : 4,8 × 5,4 = 25,92 mm, arrondi ; le
    // cran de 24 mm ne sert qu'au changement de format (décision D13).
    expect(
      libelleEquivalent(4.8, capteurParId(CapteurId.smartphone)),
      '≈${ins}26${ins}mm éq.',
    );
  });

  test('distances : cm sous 1 m, puis deux décimales au plus', () {
    expect(libelleDistance(850), '85${ins}cm');
    expect(libelleDistance(999), '1${ins}m');
    // 995 mm arrondit à 100 cm, mais 0,995 est stocké 0,99499… : « 0,99 m ».
    expect(libelleDistance(995), '1${ins}m');
    expect(libelleDistance(2338), '2,34${ins}m');
    expect(libelleDistance(3000), '3${ins}m');
    expect(libelleDistance(10466.7), '10,47${ins}m');
    expect(libelleDistance(10500), '10,5${ins}m');
    expect(libelleDistance(120000), '120${ins}m');
    // Dès 100 m, au mètre près : hyperfocale du 600 mm à f/1.4.
    expect(libelleDistance(150500), '151${ins}m');
    expect(libelleDistance(8485881), '8\u202F486${ins}m');
    expect(libelleDistance(double.infinity), '∞');
  });

  test('zone nette : 50 mm, f/8, plein format, 3 m', () {
    final z = zoneNettete(50, n8, 0.030, 3000);
    expect(libelleZone(z), 'Net de 2,34${ins}m à 4,19${ins}m');
    expect(libelleTotal(z), '1,85${ins}m');
    expect(libelleRepartition(z), '66${ins}cm devant · 1,19${ins}m derrière');
  });

  test('mise au point à l\'hyperfocale : jusqu\'à l\'infini', () {
    final z = zoneNettete(50, n8, 0.030, h);
    expect(libelleZone(z), 'Net de 5,23${ins}m à l’infini');
    expect(libelleTotal(z), 'infinie');
    expect(libelleRepartition(z), '5,23${ins}m devant');
  });

  test('petite profondeur : 50 mm, f/1.4, plein format, 40 cm', () {
    // Proche 397,64 mm, lointaine 402,39 mm : 4,75 mm au total, que
    // l'arrondi au centimètre affichait « 0 cm ».
    final z = zoneNettete(50, nombreOuvertureExact(0), 0.030, 400);
    expect(libelleZone(z), 'Net sur 4,75${ins}mm autour de 40${ins}cm');
    expect(libelleTotal(z), '4,75${ins}mm');
    expect(
      libelleRepartition(z),
      '2,36${ins}mm devant · 2,39${ins}mm derrière',
    );
  });

  test('profondeur entre 1 et 10 cm : au millimètre près', () {
    // 50 mm, f/8, plein format, 50 cm : de 479,3 à 522,6 mm, 43,3 mm au total.
    final z = zoneNettete(50, n8, 0.030, 500);
    expect(libelleZone(z), 'Net sur 4,3${ins}cm autour de 50${ins}cm');
    // Dès 10 cm, les deux limites se distinguent au centimètre.
    final z2 = zoneNettete(50, n8, 0.030, 900);
    expect(z2.totaleMm, greaterThan(100));
    expect(libelleZone(z2), startsWith('Net de '));
  });

  test('aide : espace insécable avant les deux-points', () {
    expect(
      aideHyperfocale,
      'Avec la mise au point à l’hyperfocale, tout paraît net de la moitié '
      'de cette distance à l’infini$ins: un bon réglage de départ en paysage.',
    );
    expect(aideMacro, contains('en tient compte$ins: à compenser soi-même'));
    expect(aideMacro, contains('flash ou une cellule à main.'));
    // Au changement de format, le grossissement est gardé : un petit
    // capteur affiche moins de profondeur (APS-C, 1:1, f/8 : 0,64 mm).
    expect(
      aideMacro,
      contains(
        'À grossissement égal, le cadre est plus serré sur un petit capteur, '
        'et la profondeur de champ plus faible.',
      ),
    );
  });

  test('hyperfocale et profondeur', () {
    expect(libelleHyperfocale(h), 'Hyperfocale$ins: 10,47${ins}m');
    expect(
      libelleProfondeur(zoneNettete(50, n8, 0.030, 3000)),
      'Profondeur de champ$ins: 1,85${ins}m · 66${ins}cm devant · '
      '1,19${ins}m derrière',
    );
  });

  test('macro : longueurs, grossissement, ouverture effective, perte', () {
    expect(libelleLongueur(0.96), '0,96${ins}mm');
    // Macro à f/8 : 1:5 → 14,4 mm, 1:8 → 34,6 mm, 1:4 → 9,6 mm.
    expect(libelleLongueur(14.4), '1,4${ins}cm');
    expect(libelleLongueur(34.56), '3,5${ins}cm');
    expect(libelleLongueur(9.6), '9,6${ins}mm');
    expect(libelleLongueur(52.8), '5,3${ins}cm');
    expect(libelleLongueur(90), '9${ins}cm');
    expect(libelleLongueur(660), '66${ins}cm');
    expect(grossissements.map(libelleGrossissement), [
      '1:10', '1:8', '1:5', '1:4', '1:3', '1:2', '1:1', //
    ]);
    expect(libelleOuvertureEffective(16), 'f/16');
    expect(libelleOuvertureEffective(8.8), 'f/9');
    expect(libelleOuvertureEffective(12), 'f/13');
    expect(libelleOuvertureEffective(45.25), 'f/45');
    expect(libellePerteLumiere(2), 'Perte de lumière$ins: ≈${ins}2${ins}IL');
    expect(
      libellePerteLumiere(1.17),
      'Perte de lumière$ins: ≈${ins}1,2${ins}IL',
    );
    expect(
      libelleProfondeurMacro(0.96),
      'Profondeur de champ$ins: 0,96${ins}mm',
    );
    expect(
      libelleOuvertureEffectiveComplete(16),
      'Ouverture effective$ins: f/${gluon}16',
    );
  });
}
