import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/fuseaux.dart';
import 'package:phanelie/calcul/plier.dart';
import 'package:phanelie/calcul/soleil.dart';
import 'package:phanelie/calcul/villes.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/outils/heure_doree/textes_heure_doree.dart';

import '../commun/aide_widgets.dart' show textes;

void main() {
  final fichier = File('assets/donnees/villes.json');
  final villes = villesDepuisJson(fichier.readAsStringSync());

  List<Lieu> chercher(
    String texte, {
    Langue langue = Langue.fr,
    bool france = false,
  }) => chercherVilles(villes, texte, langue: langue, france: france);

  group('fichier', () {
    test('compressé, moins de 300 Ko ; plus de 15 000 villes', () {
      expect(villes.length, greaterThan(15000));
      expect(gzip.encode(fichier.readAsBytesSync()).length, lessThan(300000));
    });

    test('chaque ville : coordonnées en Europe, fuseau et pays connus', () {
      for (final v in villes) {
        final l = v.lieu(Langue.fr);
        expect(l.latitude, inInclusiveRange(27, 79), reason: l.nom);
        expect(l.longitude, inInclusiveRange(-32, 65), reason: l.nom);
        expect(l.fuseauConnu, isNotNull, reason: l.nom);
        expect(textes.nomPays(pays: v.pays), isNotEmpty, reason: v.pays);
        // L'heure légale suit à peu près le soleil : une erreur de saisie de
        // GeoNames se verrait ici.
        final heure = l.fuseauConnu!.hiverMinutes / 60;
        expect(
          (l.longitude / 15 - heure).abs(),
          lessThan(2.4),
          reason: '${l.nom} ${l.fuseau}',
        );
      }
      expect(villes.map((v) => v.lieu(Langue.fr).fuseau).toSet(), {
        ...fuseaux.keys,
      });
    });

    test('noms écrits en alphabet latin et tous cherchables', () {
      final plie = RegExp(r'^[a-z ]+$');
      for (final v in villes) {
        for (final l in Langue.values) {
          expect(plier(v.nomEn(l)), matches(plie), reason: v.nomEn(l));
        }
      }
    });
  });

  group('recherche', () {
    test('nom local ou nom usuel : le nom dans la langue de l’appli', () {
      for (final texte in ['Firenze', 'florence', 'Florenz', 'FLORENCIA']) {
        final l = chercher(texte).first;
        expect(l.nom, 'Florence', reason: texte);
        expect(l.pays, 'IT');
        expect(l.fuseau, 'Europe/Rome');
      }
      expect(chercher('Firenze', langue: Langue.de).first.nom, 'Florenz');
      expect(chercher('Florence', langue: Langue.it).first.nom, 'Firenze');
    });

    test('précision : le nom cherché, s’il est différent, et le pays', () {
      expect(detailLieu(textes, chercher('Firenze').first), 'Firenze · Italie');
      expect(detailLieu(textes, chercher('Florence').first), 'Italie');
      // Homonymes d'un même pays : la région.
      final newport = chercher('Newport');
      expect(newport.map((l) => l.precision).toSet().length, greaterThan(1));
    });

    test('accents, traits d’union et majuscules sans effet', () {
      for (final (texte, nom) in [
        ('koln', 'Cologne'),
        ('MALMÖ', 'Malmö'),
        ('malmo', 'Malmö'),
        ('Lodz', 'Łódź'),
        ('istanbul', 'Istanbul'),
        ('frankfurt am main', 'Francfort-sur-le-Main'),
        ('francfort sur le', 'Francfort-sur-le-Main'),
      ]) {
        expect(chercher(texte).first.nom, nom, reason: texte);
      }
    });

    test('début du nom : la plus peuplée d’abord, cinq au plus', () {
      final l = chercher('Lon');
      expect(l.first.nom, 'Londres');
      expect(l, hasLength(villesProposees));
    });

    test('moins de trois lettres : le nom entier seulement', () {
      expect(chercher('Lo').where((l) => plier(l.nom).length > 2), isEmpty);
      expect(chercher(''), isEmpty);
      expect(chercher(' - '), isEmpty);
    });

    test('villes françaises : seulement sans la recherche de communes', () {
      expect(chercher('Rouen').where((l) => l.pays == 'FR'), isEmpty);
      expect(chercher('Rouen', france: true).first.nom, 'Rouen');
    });
  });

  test('communes et villes mêlées : nom exact, puis début, puis le reste', () {
    const londres = Lieu('Londres', 44.5, 0.3, codePostal: '47120');
    const munchhausen = Lieu('Munchhausen', 48.9, 8.1, codePostal: '67470');
    const eu = Lieu('Eu', 50, 1.4, codePostal: '76260');
    expect(
      melangerLieux('Londres', [
        londres,
      ], chercher('Londres')).map((l) => l.pays),
      [null, 'GB'],
    );
    expect(
      melangerLieux('München', [munchhausen], chercher('München')).first.nom,
      'Munich',
    );
    expect(melangerLieux('Eu 76260', [munchhausen, eu], const []).first, eu);
  });
}
