import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/lieux.dart';
import 'package:phanelie/calcul/soleil.dart';

/// Une commune au format de `geocodage/search`.
Map<String, Object?> commune(
  String nom, {
  Object? postcode = '76220',
  Object? context = '76, Seine-Maritime, Normandie',
  Object? coordonnees = const [1.714086, 49.482734],
}) => {
  'type': 'Feature',
  'geometry': {'type': 'Point', 'coordinates': coordonnees},
  'properties': {'name': nom, 'postcode': postcode, 'context': context},
};

String reponse(List<Object?> features) =>
    jsonEncode({'type': 'FeatureCollection', 'features': features});

void main() {
  group('lieuxDepuisGeoplateforme', () {
    test('commune : nom, coordonnées (longitude puis latitude), code postal, '
        'département', () {
      final lieux = lieuxDepuisGeoplateforme(
        reponse([commune('Gournay-en-Bray')]),
      );
      expect(lieux, hasLength(1));
      final l = lieux.single;
      expect(l.nom, 'Gournay-en-Bray');
      expect(l.latitude, 49.482734);
      expect(l.longitude, 1.714086);
      expect(l.codePostal, '76220');
      expect(l.departement, 'Seine-Maritime');
      expect(l.estPosition, isFalse);
    });

    test('code postal numérique : lieu lu, codePostal null (E7)', () {
      final l = lieuxDepuisGeoplateforme(
        reponse([commune('Gournay-en-Bray', postcode: 76220)]),
      ).single;
      expect(l.nom, 'Gournay-en-Bray');
      expect(l.codePostal, isNull);
    });

    test('contexte absent ou court : département null', () {
      expect(
        lieuxDepuisGeoplateforme(reponse([commune('A', context: null)]))
            .single
            .departement,
        isNull,
      );
      expect(
        lieuxDepuisGeoplateforme(reponse([commune('A', context: '76')]))
            .single
            .departement,
        isNull,
      );
    });

    test('label à défaut de name', () {
      final f = commune('X');
      (f['properties']! as Map)
        ..remove('name')
        ..['label'] = 'Gournay-en-Bray';
      expect(
        lieuxDepuisGeoplateforme(reponse([f])).single.nom,
        'Gournay-en-Bray',
      );
    });

    test('entrées incomplètes ou hors bornes ignorées', () {
      final lieux = lieuxDepuisGeoplateforme(
        reponse([
          commune('Sans coordonnées', coordonnees: null),
          commune('Une seule', coordonnees: [1.7]),
          commune('Texte', coordonnees: ['1,7', '49,4']),
          commune('Hors bornes', coordonnees: [1.7, 95]),
          {
            'properties': {'name': 'Sans géométrie'},
          },
          'texte',
          commune('Gournay-en-Bray'),
        ]),
      );
      expect(lieux.map((l) => l.nom), ['Gournay-en-Bray']);
    });

    test('réponse sans features : liste vide ; texte non JSON : '
        'FormatException', () {
      expect(lieuxDepuisGeoplateforme('{}'), isEmpty);
      expect(lieuxDepuisGeoplateforme('[]'), isEmpty);
      expect(
        () => lieuxDepuisGeoplateforme('<html>portail</html>'),
        throwsFormatException,
      );
    });
  });

  group('liste enregistrée', () {
    test('aller-retour', () {
      final lieux = [
        lieuParDefaut,
        Lieu.position(48.85, 2.35),
        const Lieu('Test', 45, 5),
      ];
      final relus = lieuxDepuisJson(lieuxVersJson(lieux));
      expect(relus, lieux);
      expect(relus[1].estPosition, isTrue);
      expect(relus[0].codePostal, '76220');
    });

    test('absente ou illisible : liste vide', () {
      expect(lieuxDepuisJson(null), isEmpty);
      expect(lieuxDepuisJson('pas du JSON'), isEmpty);
      expect(lieuxDepuisJson('{"nom": "Test"}'), isEmpty);
    });

    test('entrées illisibles ignorées', () {
      final texte = jsonEncode([
        {'nom': 'Test', 'latitude': 45, 'longitude': 5},
        {'nom': 'Incomplet'},
        'texte',
        42,
      ]);
      expect(lieuxDepuisJson(texte).map((l) => l.nom), ['Test']);
    });
  });
}
