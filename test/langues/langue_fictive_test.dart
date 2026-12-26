import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/langues/langues_proposees.dart';

import 'controle_ecrans.dart';
import 'langue_fictive.dart';

void main() {
  test('mots allongés de 40 %, repères, sigles et valeurs intacts', () {
    expect(fictif('Ouverture'), '[Oöuüveértuüre]');
    expect(fictif('85 mm'), '85 [mm]');
    expect(fictif('ISO 100'), '[ISO 100]');
    final t = TextesFictifs();
    expect(horsReperes(t.photoNumero(numero: '2', total: '9')), isEmpty);
    expect(t.devCourbeLue(points: 1), contains(' 1 poöiïnt '));
  });

  // Avec `LANGUE=fr` ou `LANGUE=en`, les vrais textes de cette langue ; ceux
  // des traductions sont contrôlés par `traductions_ecrans_test.dart`.
  final langue = langueDeCode(Platform.environment['LANGUE'], languesTraduites);
  controlerEcrans(langue);
}
