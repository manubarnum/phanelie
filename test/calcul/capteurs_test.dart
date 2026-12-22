import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/capteurs.dart';
import 'package:phanelie/calcul/objectifs.dart';

void main() {
  final pleinFormat = capteurParId(CapteurId.pleinFormat);
  final apscNikon = capteurParId(CapteurId.apscNikon);
  final apscCanon = capteurParId(CapteurId.apscCanon);
  final micro43 = capteurParId(CapteurId.micro43);
  final unPouce = capteurParId(CapteurId.unPouce);
  final smartphone = capteurParId(CapteurId.smartphone);

  group('table des capteurs', () {
    test('6 entrées, un identifiant chacune, coefficients croissants', () {
      expect(capteurs.length, 6);
      expect(capteurs.map((c) => c.id).toSet().length, 6);
      for (var i = 1; i < capteurs.length; i++) {
        expect(
          capteurs[i].coefficient,
          greaterThan(capteurs[i - 1].coefficient),
        );
      }
    });

    test('identiques aux données de assets/donnees/tables.json', () {
      final tables = jsonDecode(
        File('assets/donnees/tables.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect([
        for (final c in capteurs)
          {
            'id': c.id.name,
            'nom': c.nom,
            'largeurMm': c.largeurMm,
            'hauteurMm': c.hauteurMm,
            'coefficient': c.coefficient,
          },
      ], tables['capteurs']);
      expect([
        for (final m in modulesTelephone)
          {'focaleMm': m.focaleMm, 'equivalentMm': m.focaleEqMm},
      ], tables['modulesSmartphone']);
    });

    test('capteurParId trouve chaque identifiant', () {
      for (final id in CapteurId.values) {
        expect(capteurParId(id).id, id);
      }
    });

    test('dimensions et coefficients des documents', () {
      expect(pleinFormat.largeurMm, 36);
      expect(pleinFormat.hauteurMm, 24);
      expect(pleinFormat.coefficient, 1);
      expect(apscNikon.coefficient, 1.5);
      expect(apscCanon.coefficient, 1.6);
      expect(micro43.coefficient, 2);
      expect(unPouce.coefficient, 2.7);
      expect(smartphone.coefficient, 5.4);
    });

    test('diagonales', () {
      // √(1296 + 576) = 43,267 ; √(40,96 + 23,04) = 8.
      expect(pleinFormat.diagonaleMm, closeTo(43.267, 0.001));
      expect(apscNikon.diagonaleMm, closeTo(28.207, 0.001));
      expect(smartphone.diagonaleMm, closeTo(8, 1e-9));
    });

    test('modules du téléphone : focale × 5,4 ≈ focale équivalente', () {
      expect(modulesTelephone.length, 3);
      // 14,04 ; 25,92 ; 70,2 pour 14, 26 et 70 mm annoncés.
      for (final module in modulesTelephone) {
        expect(
          focaleEquivalente(module.focaleMm, smartphone),
          closeTo(module.focaleEqMm, 0.3),
        );
      }
    });
  });

  group('outil Capteurs : crans et champ relatif', () {
    final plein = capteurParId(CapteurId.pleinFormat);
    final apsc = capteurParId(CapteurId.apscNikon);
    final tel = capteurParId(CapteurId.smartphone);

    test('crans : 8 à 600 mm, modules du smartphone', () {
      expect(focalesCapteurs(apsc).first, 8);
      expect(focalesCapteurs(apsc).last, 600);
      // 25 mm (Micro 4/3 → 50 mm éq.), 75 mm et 250 mm (bout du télézoom
      // de base) compris : décision 10.
      expect(focalesCapteurs(apsc).length, 27);
      expect(focalesCapteurs(apsc), containsAll(<double>[25, 75, 250]));
      expect(focalesCapteurs(tel), [2.6, 4.8, 13]);
    });

    test('focale de départ', () {
      expect(focaleDeDepartCapteurs(apsc), 50);
      expect(focaleDeDepartCapteurs(tel), 4.8);
    });

    test('champ relatif', () {
      final (l, h) = champRelatif(24, plein, focaleReferenceMm: 24);
      expect(l, closeTo(1, 1e-12));
      expect(h, closeTo(1, 1e-12));
      // 50 mm plein format : champ 24/50 de celui du 24 mm.
      expect(champRelatif(50, plein, focaleReferenceMm: 24).$1, 0.48);
      // APS-C derrière le même 24 mm : 23,5/36 de la largeur.
      expect(
        champRelatif(24, apsc, focaleReferenceMm: 24).$1,
        closeTo(apsc.largeurMm / 36, 1e-12),
      );
      // 12 mm plein format : deux fois plus large que la photo.
      expect(champRelatif(12, plein, focaleReferenceMm: 24).$1, 2);
      expect(
        () => champRelatif(0, plein, focaleReferenceMm: 24),
        throwsArgumentError,
      );
    });
  });

  group('focaleEquivalente', () {
    test('50 mm APS-C Nikon → 75 mm (document)', () {
      expect(focaleEquivalente(50, apscNikon), closeTo(75, 1e-9));
    });

    test('25 mm Micro 4/3 → 50 mm (document)', () {
      expect(focaleEquivalente(25, micro43), closeTo(50, 1e-9));
    });

    test('50 mm APS-C Canon → 80 mm', () {
      expect(focaleEquivalente(50, apscCanon), closeTo(80, 1e-9));
    });

    test('4,8 mm smartphone → 25,92 mm', () {
      expect(focaleEquivalente(4.8, smartphone), closeTo(25.92, 1e-9));
    });

    test('focale nulle ou négative → ArgumentError', () {
      expect(() => focaleEquivalente(0, apscNikon), throwsArgumentError);
      expect(() => focaleEquivalente(-5, apscNikon), throwsArgumentError);
    });

    test('focale NaN ou infinie → ArgumentError', () {
      expect(
        () => focaleEquivalente(double.nan, apscNikon),
        throwsArgumentError,
      );
      expect(
        () => focaleEquivalente(double.infinity, apscNikon),
        throwsArgumentError,
      );
      expect(() => angleDeChamp(double.nan, pleinFormat), throwsArgumentError);
    });
  });

  group('angleDeChamp', () {
    test('50 mm plein format ≈ 46,8° en diagonale (document)', () {
      final angle = angleDeChamp(50, pleinFormat);
      expect(angle.diagonalDeg, closeTo(46.79, 0.05));
      expect(angle.horizontalDeg, closeTo(39.60, 0.05)); // 2·atan(18/50)
      expect(angle.verticalDeg, closeTo(26.99, 0.05)); // 2·atan(12/50)
    });

    test('24 mm plein format ≈ 84° en diagonale', () {
      // 2·atan(21,633 / 24)
      expect(angleDeChamp(24, pleinFormat).diagonalDeg, closeTo(84.06, 0.05));
    });

    test('50 mm APS-C Nikon', () {
      final angle = angleDeChamp(50, apscNikon);
      expect(angle.diagonalDeg, closeTo(31.50, 0.05));
      expect(angle.horizontalDeg, closeTo(26.45, 0.05));
      expect(angle.verticalDeg, closeTo(17.73, 0.05));
    });

    test('4,8 mm smartphone', () {
      final angle = angleDeChamp(4.8, smartphone);
      expect(angle.diagonalDeg, closeTo(79.61, 0.05)); // 2·atan(4/4,8)
      expect(angle.horizontalDeg, closeTo(67.38, 0.05));
      expect(angle.verticalDeg, closeTo(53.13, 0.05)); // 2·atan(0,5)
    });

    test('extrêmes du curseur : 8 mm et 600 mm en plein format', () {
      expect(angleDeChamp(8, pleinFormat).diagonalDeg, closeTo(139.41, 0.05));
      expect(angleDeChamp(600, pleinFormat).diagonalDeg, closeTo(4.13, 0.05));
    });

    test('piège : 50 mm APS-C (dimensions) ≠ 75 mm plein format', () {
      final apsc = angleDeChamp(50, apscNikon).diagonalDeg;
      final equivalent = angleDeChamp(75, pleinFormat).diagonalDeg;
      expect(equivalent, closeTo(32.18, 0.05));
      expect(equivalent - apsc, greaterThan(0.5));
    });

    test('focale nulle ou négative → ArgumentError', () {
      expect(() => angleDeChamp(0, pleinFormat), throwsArgumentError);
      expect(() => angleDeChamp(-5, pleinFormat), throwsArgumentError);
    });
  });

  group('ouvertureEquivalente (index de tiers d\'IL)', () {
    // Repères : f/2 = 3, f/2.5 = 5, f/2.8 = 6, f/4 = 9, f/4.5 = 10,
    // f/5.6 = 12, f/8 = 15, f/9 = 16, f/11 = 18, f/13 = 19, f/14 = 20,
    // f/16 = 21, f/22 = 24.

    test('f/2.8 en Micro 4/3 → f/5.6 (document)', () {
      expect(ouvertureEquivalente(6, micro43), 12);
    });

    test('f/2.8 en APS-C ×1,5 → 4,2 → f/4 (document)', () {
      expect(ouvertureEquivalente(6, apscNikon), 9);
    });

    test('f/2.8 en APS-C Canon → 4,48 → f/4.5', () {
      expect(ouvertureEquivalente(6, apscCanon), 10);
    });

    test('f/2.8 en 1 pouce → 7,56 → f/8 (écarts 0,44 contre 0,46)', () {
      expect(ouvertureEquivalente(6, unPouce), 15);
    });

    test('f/2 en smartphone → 10,8 → f/11', () {
      expect(ouvertureEquivalente(3, smartphone), 18);
    });

    test('plein format : identité sur toute la table', () {
      for (var i = 0; i < 25; i++) {
        expect(ouvertureEquivalente(i, pleinFormat), i);
      }
    });

    test('égalité de distance → index le plus grand', () {
      // f/9 × 1,5 = 13,5, entre f/13 (19) et f/14 (20).
      expect(ouvertureEquivalente(16, apscNikon), 20);
      // f/2.5 × 5,4 = 13,5 (aux erreurs de flottants près).
      expect(ouvertureEquivalente(5, smartphone), 20);
    });

    test('bord de table : f/11 en Micro 4/3 → f/22', () {
      expect(ouvertureEquivalente(18, micro43), 24);
    });

    test('produit entre 22 et 23,5 → f/22', () {
      // f/14 × 1,6 = 22,4.
      expect(ouvertureEquivalente(20, apscCanon), 24);
    });

    test('butée : produit au-delà de 23,5 → null', () {
      expect(ouvertureEquivalente(21, micro43), isNull); // f/16 × 2 = 32
      expect(ouvertureEquivalente(21, apscNikon), isNull); // f/16 × 1,5 = 24
      expect(ouvertureEquivalente(24, smartphone), isNull);
    });

    test('index hors table → ArgumentError', () {
      expect(() => ouvertureEquivalente(-1, micro43), throwsArgumentError);
      expect(() => ouvertureEquivalente(25, micro43), throwsArgumentError);
    });

    test('autres égalités exactes en ×1,5 → index le plus grand', () {
      // f/10 × 1,5 = 15, entre f/14 (20) et f/16 (21).
      expect(ouvertureEquivalente(17, apscNikon), 21);
      // f/14 × 1,5 = 21, entre f/20 (23) et f/22 (24).
      expect(ouvertureEquivalente(20, apscNikon), 24);
    });

    test('monotone : résultat ≥ index, null définitif après la butée', () {
      for (final capteur in capteurs) {
        int? precedent = -1;
        for (var i = 0; i < 25; i++) {
          final resultat = ouvertureEquivalente(i, capteur);
          if (precedent == null) {
            expect(resultat, isNull);
          } else if (resultat != null) {
            expect(resultat, greaterThanOrEqualTo(i));
            expect(resultat, greaterThanOrEqualTo(precedent));
          }
          precedent = resultat;
        }
      }
    });
  });

  group('cercleConfusionMm', () {
    test('0,030 ÷ coefficient pour chaque capteur', () {
      expect(cercleConfusionMm(1), closeTo(0.030, 1e-6));
      expect(cercleConfusionMm(1.5), closeTo(0.020, 1e-6));
      expect(cercleConfusionMm(1.6), closeTo(0.01875, 1e-6));
      expect(cercleConfusionMm(2), closeTo(0.015, 1e-6));
      expect(cercleConfusionMm(2.7), closeTo(0.011111, 1e-6));
      expect(cercleConfusionMm(5.4), closeTo(0.0055556, 1e-6));
    });

    test('coefficient nul ou négatif → ArgumentError', () {
      expect(() => cercleConfusionMm(0), throwsArgumentError);
      expect(() => cercleConfusionMm(-1), throwsArgumentError);
    });
  });

  group('coefficientDepuisDimensions', () {
    test('coefficients réels des six capteurs', () {
      expect(coefficientDepuisDimensions(36, 24), closeTo(1, 1e-9));
      expect(coefficientDepuisDimensions(23.5, 15.6), closeTo(1.534, 0.001));
      expect(coefficientDepuisDimensions(22.3, 14.9), closeTo(1.613, 0.001));
      expect(coefficientDepuisDimensions(17.3, 13), closeTo(1.999, 0.001));
      expect(coefficientDepuisDimensions(13.2, 8.8), closeTo(2.727, 0.001));
      expect(coefficientDepuisDimensions(6.4, 4.8), closeTo(5.408, 0.001));
    });

    test('dimension nulle ou négative → ArgumentError', () {
      expect(() => coefficientDepuisDimensions(0, 4.8), throwsArgumentError);
      expect(() => coefficientDepuisDimensions(6.4, -1), throwsArgumentError);
    });
  });

  group('ObjectifTelephone', () {
    test('4,8 mm sur 6,4 × 4,8 mm → ≈ 25,96 mm équivalents', () {
      const objectif = ObjectifTelephone(
        focaleMm: 4.8,
        largeurMm: 6.4,
        hauteurMm: 4.8,
      );
      expect(objectif.coefficient, closeTo(5.408, 0.001));
      expect(objectif.focaleEqMm, closeTo(25.96, 0.01)); // 4,8 × 5,408
    });
  });

  group('cadreRelatif', () {
    test('APS-C Nikon dans le plein format', () {
      final cadre = cadreRelatif(apscNikon, pleinFormat);
      expect(cadre.width, closeTo(0.6528, 1e-4)); // 23,5 / 36
      expect(cadre.height, closeTo(0.65, 1e-4)); // 15,6 / 24
      expect(cadre.left, closeTo(0.1736, 1e-4));
      expect(cadre.top, closeTo(0.175, 1e-4));
    });

    test('un capteur dans lui-même : cadre entier', () {
      final cadre = cadreRelatif(pleinFormat, pleinFormat);
      expect(cadre.left, closeTo(0, 1e-9));
      expect(cadre.top, closeTo(0, 1e-9));
      expect(cadre.width, closeTo(1, 1e-9));
      expect(cadre.height, closeTo(1, 1e-9));
    });

    test('cadre centré pour tous les capteurs', () {
      for (final capteur in capteurs) {
        final cadre = cadreRelatif(capteur, pleinFormat);
        expect(cadre.left * 2 + cadre.width, closeTo(1, 1e-9));
        expect(cadre.top * 2 + cadre.height, closeTo(1, 1e-9));
      }
    });

    test('capteur plus grand que la référence : marges négatives', () {
      final cadre = cadreRelatif(pleinFormat, apscNikon);
      expect(cadre.width, closeTo(1.5319, 1e-4)); // 36 / 23,5
      expect(cadre.height, closeTo(1.5385, 1e-4)); // 24 / 15,6
      expect(cadre.left, closeTo(-0.2660, 1e-4)); // (1 − 1,5319) / 2
      expect(cadre.top, closeTo(-0.2692, 1e-4)); // (1 − 1,5385) / 2
    });
  });
}
