import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/format_nombres.dart';

void main() {
  test('formaterEntier : espace fine insécable dès 1 000', () {
    expect(formaterEntier(0), '0');
    expect(formaterEntier(999), '999');
    expect(formaterEntier(1000), '1 000');
    expect(formaterEntier(25600), '25 600');
    expect(formaterEntier(1234567), '1 234 567');
    expect(formaterEntier(-100), '−100');
    expect(formaterEntier(-1600), '−1 600');
  });

  test('formaterOuverture : point décimal, une décimale au plus', () {
    expect(formaterOuverture(1.8), 'f/1.8');
    expect(formaterOuverture(5.6), 'f/5.6');
    expect(formaterOuverture(8), 'f/8');
    expect(formaterOuverture(22), 'f/22');
    expect(formaterOuverture(7.96), 'f/8');
  });

  test('formaterDecimal : virgule, zéros inutiles retirés', () {
    expect(formaterDecimal(2.5), '2,5');
    expect(formaterDecimal(3), '3');
    expect(formaterDecimal(3.04), '3');
    expect(formaterDecimal(2.345, decimales: 2), '2,35');
    expect(formaterDecimal(2.30, decimales: 2), '2,3');
    expect(formaterDecimal(46.83, decimales: 0), '47');
  });

  test('formaterDecimal : milliers et signe moins', () {
    expect(formaterDecimal(1250.5), '1\u202F250,5');
    expect(formaterDecimal(999.96), '1\u202F000');
    expect(formaterDecimal(-0.7), '\u22120,7');
    expect(formaterDecimal(-0.04), '0');
  });

  test(
    'formaterDecimal : valeur non finie ou décimales négatives refusées',
    () {
      expect(() => formaterDecimal(double.nan), throwsArgumentError);
      expect(() => formaterDecimal(double.infinity), throwsArgumentError);
      expect(() => formaterDecimal(1, decimales: -1), throwsArgumentError);
    },
  );
}
