import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/identifiants.dart';

void main() {
  test('chaque outil figure une seule fois dans la liste', () {
    expect(outils.map((o) => o.id), unorderedEquals(OutilId.values));
  });

  test('noms affichés : apostrophes typographiques', () {
    for (final nom in [
      for (final o in outils) o.nom,
      for (final r in RubriqueId.values) nomRubrique(r),
    ]) {
      expect(nom, isNot(contains("'")));
    }
  });

  test('Sur le terrain : Collimateurs, puis Mesure de la lumière, avant la '
      'Prise de vue', () {
    final ids = [
      for (final o in outils)
        if (o.rubrique == RubriqueId.surLeTerrain) o.id,
    ];
    expect(ids, [
      OutilId.heureDoree,
      OutilId.composition,
      OutilId.collimateurs,
      OutilId.mesureLumiere,
      OutilId.priseDeVue,
    ]);
  });

  test(
    'Comprendre : la Balance des blancs en dernier, avant l’Heure dorée',
    () {
      final ids = [
        for (final o in outils)
          if (o.rubrique == RubriqueId.comprendre) o.id,
      ];
      expect(ids, [
        OutilId.exposition,
        OutilId.profondeurChamp,
        OutilId.capteurs,
        OutilId.balanceBlancs,
      ]);
    },
  );

  test('Post-production : du capteur à l’image, puis La compression JPEG, '
      'avant Développer un RAW', () {
    final ids = [
      for (final o in outils)
        if (o.rubrique == RubriqueId.postProduction) o.id,
    ];
    expect(ids, [
      OutilId.raw,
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
