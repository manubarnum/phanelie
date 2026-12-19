import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/capteurs.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/profondeur_champ.dart';
import 'package:phanelie/outils/profondeur_champ/textes_profondeur_champ.dart';

const ins = '\u00A0';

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
  });

  test('distances : cm sous 1 m, puis 2, 1 ou 0 décimale', () {
    expect(libelleDistance(850), '85${ins}cm');
    expect(libelleDistance(999), '1${ins}m');
    expect(libelleDistance(2338), '2,34${ins}m');
    expect(libelleDistance(3000), '3${ins}m');
    expect(libelleDistance(10500), '10,5${ins}m');
    expect(libelleDistance(120000), '120${ins}m');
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

  test('aide : espace insécable avant les deux-points', () {
    expect(aideHyperfocale, contains('l’infini$ins: le réglage'));
  });
}
