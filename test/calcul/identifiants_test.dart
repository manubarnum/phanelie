import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/identifiants.dart';

void main() {
  test('chaque outil figure une seule fois dans la liste', () {
    expect(outils.map((o) => o.id), unorderedEquals(OutilId.values));
  });

  test('Collimateurs et mise au point : sur le terrain, avant la Prise de '
      'vue', () {
    final ids = [
      for (final o in outils)
        if (o.rubrique == RubriqueId.surLeTerrain) o.id,
    ];
    expect(ids, [
      OutilId.heureDoree,
      OutilId.composition,
      OutilId.collimateurs,
      OutilId.priseDeVue,
    ]);
  });

  test('La compression JPEG ouvre la Post-production, avant Développer un '
      'RAW', () {
    final ids = [
      for (final o in outils)
        if (o.rubrique == RubriqueId.postProduction) o.id,
    ];
    expect(ids, [
      OutilId.compressionJpeg,
      OutilId.developpement,
      OutilId.retouche,
    ]);
  });

  test('les outils d\'une même rubrique se suivent', () {
    final rubriques = <RubriqueId>[];
    for (final outil in outils) {
      if (rubriques.isEmpty || rubriques.last != outil.rubrique) {
        rubriques.add(outil.rubrique);
      }
    }
    expect(rubriques, [
      RubriqueId.comprendre,
      RubriqueId.surLeTerrain,
      RubriqueId.postProduction,
    ]);
  });
}
