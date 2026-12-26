// Tables du code comparées à assets/donnees/tables.json. À part des tests de
// calcul : la lecture d'un fichier (dart:io) empêcherait de les lancer dans
// un navigateur (`flutter test --platform chrome`).

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/capteurs.dart';
import 'package:phanelie/calcul/exposition.dart';

void main() {
  final tables = jsonDecode(
    File('assets/donnees/tables.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('exposition : ouvertures, vitesses, ISO, filtres ND', () {
    expect(tables['ouvertures'], ouvertures);
    expect(tables['iso'], isos);
    expect([
      for (final v in tables['vitesses'] as List)
        ((v as Map)['libelle'] as String).replaceAll('″', ''),
    ], vitesses);
    expect(
      {
        for (final f in tables['filtresNd'] as List)
          (f as Map)['id']: f['tiers'],
      },
      {for (final f in FiltreNd.values) f.name: f.tiers},
    );
  });

  test('capteurs et modules du téléphone', () {
    expect(
      [
        for (final c in capteurs)
          {
            'id': c.id.name,
            'largeurMm': c.largeurMm,
            'hauteurMm': c.hauteurMm,
            'coefficient': c.coefficient,
          },
      ],
      [
        // Sans le nom, qui n'est pas dans le calcul.
        for (final c in tables['capteurs'] as List)
          {...c as Map<String, dynamic>}..remove('nom'),
      ],
    );
    expect([
      for (final m in modulesTelephone)
        {'focaleMm': m.focaleMm, 'equivalentMm': m.focaleEqMm},
    ], tables['modulesSmartphone']);
  });
}
