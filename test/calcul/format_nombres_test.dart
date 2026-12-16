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
}
