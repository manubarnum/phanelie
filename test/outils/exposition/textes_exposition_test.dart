import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/outils/exposition/textes_exposition.dart';

const ins = '\u00A0';
const fine = '\u202F';
const moins = '\u2212';

void main() {
  test('noms et valeurs des réglages', () {
    expect(Reglage.values.map(nomReglage), ['Ouverture', 'Vitesse', 'ISO']);
    expect(libelleReglage(Reglage.ouverture, 12), 'f/5.6');
    expect(libelleReglage(Reglage.vitesse, 15), '1/125${ins}s');
    expect(libelleReglage(Reglage.iso, 12), 'ISO${ins}1${fine}600');
  });

  test('quantiteIL ignore le signe', () {
    expect(quantiteIL(-4), '1${ins}IL${ins}1/3');
    expect(quantiteIL(0), '0${ins}IL');
  });

  test('ecartIL : signe typographique', () {
    expect(ecartIL(3), '+1${ins}IL');
    expect(ecartIL(-2), '${moins}2/3${ins}IL');
    expect(ecartIL(-4), '${moins}1${ins}IL${ins}1/3');
    expect(ecartIL(0), '0${ins}IL');
  });

  test('profondeur : faible jusqu\'à f/2.8, moyenne jusqu\'à f/8', () {
    expect(legendeProfondeur(0), 'faible');
    expect(legendeProfondeur(6), 'faible'); // f/2.8
    expect(legendeProfondeur(7), 'moyenne'); // f/3.2
    expect(legendeProfondeur(15), 'moyenne'); // f/8
    expect(legendeProfondeur(16), 'grande'); // f/9
  });

  test('mouvement : figé jusqu\'à 1/500, filé à partir de mi-traînée', () {
    expect(legendeMouvement(0), 'figé');
    expect(legendeMouvement(9), 'figé'); // 1/500
    expect(legendeMouvement(10), 'léger flou'); // 1/400
    expect(legendeMouvement(21), 'léger flou'); // 1/30 : 0,5
    expect(legendeMouvement(22), 'filé');
    expect(legendeMouvement(51), 'filé');
  });

  test('grain : faible jusqu\'à ISO 400, visible jusqu\'à ISO 3 200', () {
    expect(legendeGrain(6), 'faible'); // ISO 400
    expect(legendeGrain(7), 'visible');
    expect(legendeGrain(15), 'visible'); // ISO 3 200
    expect(legendeGrain(16), 'fort');
  });

  test('mode du reflex', () {
    expect(
      libelleModeReflex(ModeReflex.prioriteOuverture),
      '≈${ins}mode A / Av (priorité ouverture)',
    );
    expect(libelleModeReflex(ModeReflex.manuelIsoAuto), contains('ISO auto'));
    expect(libelleModeReflex(null), contains('A, S ou M'));
    for (final m in ModeExposition.values) {
      expect(aideModeReflex(m), isNotEmpty);
    }
  });
}
