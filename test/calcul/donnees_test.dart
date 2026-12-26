import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/donnees.dart';
import 'package:phanelie/commun/format_nombres.dart';

void main() {
  const structure =
      '{"version": 1, "fiches": [{"id": "a", "lignes": [{"iso": 0}, {}]}, '
      '{"id": "b"}]}';

  Map<String, dynamic> lire(String textes, {Langue langue = Langue.fr}) =>
      reunirDonnees(structure, textes, langue: langue);

  test('textes placés par identifiant, puis dans l’ordre des listes', () {
    // « b » avant « a » : l'ordre reste celui de la structure.
    final d = lire(
      '{"fiches": {"b": {"titre": "B"}, '
      '"a": {"titre": "A", "lignes": [{"v": "x"}, {"v": "y"}]}}}',
    );
    expect(d, {
      'version': 1,
      'fiches': [
        {
          'id': 'a',
          'lignes': [
            {'iso': 0, 'v': 'x'},
            {'v': 'y'},
          ],
          'titre': 'A',
        },
        {'id': 'b', 'titre': 'B'},
      ],
    });
  });

  test('textes typographiés selon la langue', () {
    const t = '{"t": ["Pourquoi : l\'ISO 100 ?"]}';
    expect(reunirDonnees('{}', t)['t'], [
      'Pourquoi\u00A0: l’ISO\u00A0100\u00A0?',
    ]);
    expect(reunirDonnees('{}', t, langue: Langue.en)['t'], [
      'Pourquoi : l’ISO\u00A0100 ?',
    ]);
  });

  test('une traduction ne change ni la structure ni une valeur', () {
    for (final (cas, textes) in [
      ('valeur changée', '{"version": "2"}'),
      ('nombre parmi les textes', '{"bonneReponse": 1}'),
      ('booléen parmi les textes', '{"note": {"partiel": true}}'),
      ('identifiant inconnu', '{"fiches": {"a": {}, "c": {}}}'),
      ('identifiant oublié', '{"fiches": {"a": {}}}'),
      ('identifiant remplacé', '{"fiches": {"a": {"id": "b"}, "b": {}}}'),
      ('ligne oubliée', '{"fiches": {"a": {"lignes": [{}]}, "b": {}}}'),
      ('racine', '[]'),
    ]) {
      expect(() => lire(textes), throwsFormatException, reason: cas);
    }
  });
}
