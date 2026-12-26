import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/langues/langues_proposees.dart';

import '../commun/aide_widgets.dart' show localeFrancaise;

void main() {
  Langue afficher(
    List<String> appareil, {
    String? adresse,
    Langue? choix,
    List<Langue> disponibles = const [Langue.fr, Langue.en, Langue.de],
  }) => langueAAfficher(
    adresse: adresse,
    choix: choix,
    appareil: [for (final code in appareil) Locale(code)],
    disponibles: disponibles,
  );

  test('adresse, puis choix, puis appareil', () {
    expect(afficher(['fr'], adresse: 'de', choix: Langue.en), Langue.de);
    expect(afficher(['fr'], adresse: 'DE-at'), Langue.de);
    expect(afficher(['fr'], choix: Langue.en), Langue.en);
    expect(afficher(['de', 'fr']), Langue.de);
  });

  test('langue absente : la suivante du téléphone, sinon l’anglais', () {
    expect(afficher(['it', 'de']), Langue.de);
    expect(afficher(['it']), Langue.en);
    expect(afficher([]), Langue.en);
    expect(afficher(['fr'], adresse: 'xx'), Langue.fr);
    expect(afficher(['de'], choix: Langue.it), Langue.de);
  });

  test('sans anglais, le français', () {
    expect(afficher(['de'], disponibles: const [Langue.fr]), Langue.fr);
  });

  test('langue des tests d’écran : celle de l’appli en français', () {
    expect(localeDe(Langue.fr), localeFrancaise);
    expect(languesTraduites, contains(Langue.fr));
  });
}
