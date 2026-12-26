import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/fiches.dart';
import 'package:phanelie/calcul/identifiants.dart';
import 'package:phanelie/calcul/mesure_lumiere.dart';
import 'package:phanelie/outils/mesure_lumiere/scenes_mesure.dart';

import '../../commun/aide_widgets.dart';

/// [texte] avec des espaces ordinaires.
String espaces(String texte) => texte.replaceAll(RegExp('[\u00A0\u202F]'), ' ');

void main() {
  final fiches = fichesDepuisJson(
    File('assets/donnees/fiches_sujets.json').readAsStringSync(),
  );

  /// Texte de la fiche [sujet] sur « [titre] » : un piège ou une variante.
  String conseil(FicheSujetId sujet, String titre) {
    final fiche = fiches.singleWhere((f) => f.id == sujet);
    return [
      ...fiche.pieges,
      ...fiche.variantes,
    ].where((c) => c.titre.contains(titre)).map((c) => c.texte).single;
  }

  test('une photo par scène, dans l’ordre', () {
    expect([for (final d in defisMesure) d.scene.id], SceneMesureId.values);
  });

  // Les corrections conseillées sont celles des fiches « Par sujet », en
  // tiers d'IL : [de] à [a].
  for (final (id, sujet, titre, correction, de, a) in [
    (
      SceneMesureId.neige,
      FicheSujetId.paysage,
      'Neige',
      '+1 à +1 2/3 IL',
      3,
      5,
    ),
    (
      SceneMesureId.animalNoir,
      FicheSujetId.animaux,
      'noir',
      '−2/3 IL pour un animal noir',
      -2,
      -2,
    ),
    (
      SceneMesureId.contreJour,
      FicheSujetId.portrait,
      'Contre-jour',
      '+2/3 à +2 IL',
      2,
      6,
    ),
  ]) {
    test('${id.name} : même correction que la fiche ${sujet.name}', () {
      final defi = defisMesure.singleWhere((d) => d.scene.id == id);
      final scene = defi.scene;
      expect(espaces(conseil(sujet, titre)), contains(correction));
      expect(
        espaces(defi.explication(textes)),
        contains(correction.replaceFirst(' pour un animal noir', '')),
      );
      expect(scene.plageMin, inInclusiveRange(de, a));
      expect(scene.plageMax, inInclusiveRange(de, a));
      expect(scene.accepte(scene.reponse), isTrue);
      expect(scene.accepte(0), isFalse);
      // La photo telle qu'elle est dans le fichier.
      expect(scene.ecart(scene.correctionDuFichier), 0);
    });
  }

  test('un effet pour chaque verdict, à placer au milieu d’une phrase', () {
    for (final defi in defisMesure) {
      expect(defi.effets.keys, unorderedEquals(VerdictCorrection.values));
      for (final effet in defi.effets.values.map((e) => e(textes))) {
        expect(effet[0], effet[0].toLowerCase());
        expect(effet, isNot(endsWith('.')));
      }
    }
  });
}
