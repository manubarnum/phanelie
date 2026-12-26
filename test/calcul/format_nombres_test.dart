import 'dart:io';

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

  test('milliers et décimales : la règle de chaque langue', () {
    const attendus = {
      Langue.fr: ('1\u202F600', '51\u202F200', '1\u202F250,5', '2,5'),
      Langue.en: ('1,600', '51,200', '1,250.5', '2.5'),
      Langue.de: ('1600', '51\u202F200', '1250,5', '2,5'),
      Langue.nl: ('1.600', '51.200', '1.250,5', '2,5'),
      Langue.es: ('1600', '51\u202F200', '1250,5', '2,5'),
      Langue.it: ('1.600', '51.200', '1.250,5', '2,5'),
    };
    for (final l in Langue.values) {
      expect(
        (
          formaterEntier(1600, langue: l),
          formaterEntier(51200, langue: l),
          formaterDecimal(1250.5, langue: l),
          formaterDecimal(2.5, langue: l),
        ),
        attendus[l],
        reason: l.name,
      );
      expect(formaterEntier(999, langue: l), '999');
      expect(formaterEntier(-100, langue: l), '\u2212100');
    }
  });

  test('formaterReglage : séparateur en français seulement', () {
    for (final l in Langue.values) {
      expect(
        formaterReglage(25600, langue: l),
        l == Langue.fr ? '25\u202F600' : '25600',
        reason: l.name,
      );
    }
  });

  test('formaterDecimal : décimales fixes', () {
    expect(formaterDecimal(48.9, decimales: 2, fixe: true), '48,90');
    expect(
      formaterDecimal(3, decimales: 2, fixe: true, langue: Langue.en),
      '3.00',
    );
    expect(formaterDecimal(-0.004, decimales: 2, fixe: true), '0,00');
  });

  test('aucun nombre décimal mis en forme ailleurs', () {
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.endsWith('format_nombres.dart')) continue;
      expect(
        f.readAsStringSync(),
        isNot(contains('toStringAsFixed')),
        reason: f.path,
      );
    }
  });
}
