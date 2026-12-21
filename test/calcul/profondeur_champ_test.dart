import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/capteurs.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/profondeur_champ.dart';

void main() {
  const c = 0.030; // cercle de confusion plein format, en mm
  final pleinFormat = capteurParId(CapteurId.pleinFormat);
  final apsc = capteurParId(CapteurId.apscNikon);
  final micro43 = capteurParId(CapteurId.micro43);
  final smartphone = capteurParId(CapteurId.smartphone);

  group('hyperfocale et zone de netteté', () {
    test('cas 1 : 50 mm, f/8, plein format → H = 10 466,7 mm', () {
      // 2500 / (8 × 0,03) + 50
      expect(hyperfocaleMm(50, 8, c), closeTo(10466.7, 0.1));
    });

    test('cas 2 : 50 mm, f/8, 3 m → net de 2,34 m à 4,19 m', () {
      final z = zoneNettete(50, 8, c, 3000);
      expect(z.procheMm, closeTo(2337.9, 0.5));
      expect(z.lointaineMm, closeTo(4185.3, 0.5));
      expect(z.totaleMm, closeTo(1847.4, 0.5));
      expect(z.devantMm, closeTo(662.1, 0.5));
      expect(z.derriereMm, closeTo(1185.3, 0.5));
      expect(z.jusquALInfini, isFalse);
    });

    test('cas 3 : N exact à partir de l\'index (√2 par IL)', () {
      expect(nombreOuvertureExact(12), closeTo(5.657, 0.001));
      expect(nombreOuvertureExact(15), closeTo(8, 0.001));
      expect(nombreOuvertureExact(24), closeTo(22.627, 0.001));
    });

    test('cas 4 : portrait, 85 mm, f/2.8, 2 m → ≈ 9 cm', () {
      final n = nombreOuvertureExact(6); // 2,828
      expect(hyperfocaleMm(85, n, c), closeTo(85232.4, 0.5));
      final z = zoneNettete(85, n, c, 2000);
      expect(z.procheMm, closeTo(1956.0, 0.5));
      expect(z.lointaineMm, closeTo(2046.0, 0.5));
      expect(z.totaleMm, closeTo(90.0, 0.5));
    });

    test(
      'cas 5 : paysage, 24 mm, f/11, point à H → net de H/2 à l\'infini',
      () {
        final n = nombreOuvertureExact(18); // 11,314
        final h = hyperfocaleMm(24, n, c);
        expect(h, closeTo(1721.1, 0.5));
        final z = zoneNettete(24, n, c, h);
        expect(z.procheMm, closeTo(860.5, 0.5));
        expect(z.procheMm, closeTo(h / 2, 1e-6));
        expect(z.lointaineMm, double.infinity);
        expect(z.jusquALInfini, isTrue);
      },
    );

    test('cas 6 : sport, 200 mm, f/4, 20 m → ≈ 2,4 m', () {
      final z = zoneNettete(200, 4, c, 20000);
      expect(z.procheMm, closeTo(18878.6, 1));
      expect(z.lointaineMm, closeTo(21263.0, 1));
      expect(z.totaleMm, closeTo(2384.4, 1));
    });

    test('cas 7 : animaux, 400 mm, f/5.6, 15 m → ≈ 46 cm', () {
      final z = zoneNettete(400, nombreOuvertureExact(12), c, 15000);
      expect(z.procheMm, closeTo(14771.3, 1));
      expect(z.lointaineMm, closeTo(15235.9, 1));
      expect(z.totaleMm, closeTo(464.7, 1));
    });

    test('cas 8 : rue, 35 mm, f/8, 3 m → de ≈ 1,9 m à ≈ 7,2 m', () {
      expect(hyperfocaleMm(35, 8, c), closeTo(5139.2, 0.5));
      final z = zoneNettete(35, 8, c, 3000);
      expect(z.procheMm, closeTo(1897.6, 1));
      expect(z.lointaineMm, closeTo(7158.2, 1));
    });

    test('fiches 6 et 7 : hyperfocales du 20 mm à f/2.8 et du 24 mm à f/8', () {
      // 400 / (2,8284 × 0,03) + 20 = 4 734,0 ; 576 / 0,24 + 24 = 2 424
      final hNuit = hyperfocaleMm(20, nombreOuvertureExact(6), c);
      expect(hNuit, closeTo(4734.0, 0.5));
      expect(
        zoneNettete(20, nombreOuvertureExact(6), c, hNuit).procheMm,
        closeTo(2367.0, 0.5),
      );
      expect(hyperfocaleMm(24, 8, c), closeTo(2424.0, 0.1));
      expect(zoneNettete(24, 8, c, 2424).procheMm, closeTo(1212.0, 0.5));
    });

    test('cas 9 : s > H → lointaine, totale et derrière infinies', () {
      final z = zoneNettete(50, 8, c, 20000);
      expect(z.lointaineMm, double.infinity);
      expect(z.totaleMm, double.infinity);
      expect(z.derriereMm, double.infinity);
      expect(z.procheMm.isFinite, isTrue);
      expect(z.procheMm, lessThan(20000));
    });

    test('juste sous H : limite lointaine finie et au-delà du sujet', () {
      final z = zoneNettete(50, 8, c, 10000);
      expect(z.lointaineMm.isFinite, isTrue);
      // 10 000 × 10 416,67 / 466,67
      expect(z.lointaineMm, closeTo(223214, 5));
    });

    test('cas 10 : distance inférieure à la focale → ArgumentError', () {
      expect(() => zoneNettete(50, 8, c, 40), throwsArgumentError);
    });

    test('limites : distance = focale acceptée, paramètres ≤ 0 refusés', () {
      final z = zoneNettete(50, 8, c, 50);
      expect(z.procheMm, closeTo(50, 1e-9));
      expect(z.devantMm, closeTo(0, 1e-9));
      expect(() => hyperfocaleMm(0, 8, c), throwsArgumentError);
      expect(() => hyperfocaleMm(50, 0, c), throwsArgumentError);
      expect(() => hyperfocaleMm(50, 8, 0), throwsArgumentError);
    });

    test('fermer le diaphragme augmente la profondeur de champ', () {
      final ouvert = zoneNettete(50, nombreOuvertureExact(6), c, 3000);
      final ferme = zoneNettete(50, nombreOuvertureExact(18), c, 3000);
      expect(ferme.totaleMm, greaterThan(ouvert.totaleMm));
    });

    test('cas 16 : extrêmes des tables', () {
      // 14 mm, f/22 (N = 22,627), 25 cm
      final n22 = nombreOuvertureExact(24);
      expect(hyperfocaleMm(14, n22, c), closeTo(302.7, 0.5));
      final large = zoneNettete(14, n22, c, 250);
      expect(large.procheMm, closeTo(137.6, 0.5));
      expect(large.lointaineMm, closeTo(1368.8, 0.5));
      // 600 mm, f/1.4 (N = 1,414), 100 m
      final n14 = nombreOuvertureExact(0);
      expect(hyperfocaleMm(600, n14, c), closeTo(8485881, 10));
      expect(zoneNettete(600, n14, c, 100000).totaleMm, closeTo(2343, 10));
    });

    test('distance non finie → ArgumentError', () {
      expect(() => zoneNettete(50, 8, c, double.infinity), throwsArgumentError);
      expect(() => zoneNettete(50, 8, c, double.nan), throwsArgumentError);
    });

    test('quiz étape 3 : 50 mm, f/8, 10,5 m → de ≈ 5,2 m à l\'infini', () {
      // H = 10 466,7 ; proche = 10 500 × 10 416,67 / 20 866,67 = 5 241,6
      final z = zoneNettete(50, 8, c, 10500);
      expect(z.procheMm, closeTo(5241.6, 0.5));
      expect(z.jusquALInfini, isTrue);
    });
  });

  group('distance minimale et tables', () {
    test('cas 11 : max(8 × focale, 250 mm)', () {
      expect(distanceMinimaleMm(14), 250);
      expect(distanceMinimaleMm(50), 400);
      expect(distanceMinimaleMm(400), 3200);
      expect(distanceMinimaleMm(600), 4800);
    });

    test('cas 15 : tables de focales et de distances', () {
      expect(focalesMm.length, 21);
      expect(focalesMm.first, 14);
      expect(focalesMm.last, 600);
      expect(distancesMiseAuPointM.length, 23);
      expect(distancesMiseAuPointM.first, 0.25);
      expect(distancesMiseAuPointM.last, 100);
      for (final table in [focalesMm, distancesMiseAuPointM, grossissements]) {
        for (var i = 1; i < table.length; i++) {
          expect(table[i], greaterThan(table[i - 1]));
        }
      }
      // Valeurs de départ et valeurs utilisées par les fiches.
      expect(focalesMm, containsAll(<double>[20, 24, 35, 50, 85, 200, 400]));
      expect(distancesMiseAuPointM, containsAll(<double>[2, 3, 15, 20]));
    });

    test('grossissements de 1:10 à 1:1', () {
      expect(grossissements.first, closeTo(0.1, 1e-12));
      expect(grossissements.last, 1);
    });

    test('focalesPour : 3 modules en smartphone, 21 focales sinon', () {
      expect(focalesPour(smartphone), [2.6, 4.8, 13]);
      expect(focalesPour(pleinFormat), focalesMm);
      expect(focalesPour(apsc), focalesMm);
    });

    test('indexCranLePlusProche : écart mesuré en log', () {
      expect(
        indexCranLePlusProche(3, distancesMiseAuPointM),
        distancesMiseAuPointM.indexOf(3),
      );
      expect(indexCranLePlusProche(0.1, distancesMiseAuPointM), 0);
      expect(indexCranLePlusProche(500, distancesMiseAuPointM), 22);
      expect(() => indexCranLePlusProche(0, focalesMm), throwsArgumentError);
      expect(() => indexCranLePlusProche(50, const []), throwsArgumentError);
    });
  });

  group('capteurs', () {
    test('cas 12 : à cadrage égal, un petit capteur donne plus de PdC', () {
      // Plein format 75 mm contre APS-C 50 mm (c = 0,030 / 1,5 = 0,020).
      final pf = zoneNettete(75, 8, c, 3000);
      final petit = zoneNettete(50, 8, c / apsc.coefficient, 3000);
      expect(pf.totaleMm, closeTo(760.7, 1));
      expect(petit.totaleMm, closeTo(1174.7, 1));
      expect(petit.totaleMm, greaterThan(pf.totaleMm));
    });

    test('cas 13 : téléphone, module 4,8 mm à f/2 → H ≈ 2,1 m', () {
      // 23,04 × 90 + 4,8
      final cercle = c / smartphone.coefficient;
      expect(hyperfocaleMm(4.8, 2, cercle), closeTo(2078.4, 0.5));
    });

    test('cas 14 : changement de format à cadrage égal', () {
      // 50 × 1,5 / 5,4 = 13,89 → 13 ; 24 / 5,4 = 4,44 → 4,8 ; 25 × 2 = 50
      expect(focalePourMemeCadrage(50, apsc, smartphone), 13);
      expect(focalePourMemeCadrage(24, pleinFormat, smartphone), 4.8);
      expect(focalePourMemeCadrage(25, micro43, pleinFormat), 50);
      // Module principal du téléphone (décision D13) : 4,8 × 5,4 = 25,92 mm,
      // plus près de 24 que de 28 en log (0,0770 contre 0,0772).
      expect(focalePourMemeCadrage(4.8, smartphone, pleinFormat), 24);
      // Même capteur : la focale ne change pas.
      expect(focalePourMemeCadrage(85, pleinFormat, pleinFormat), 85);
    });
  });

  group('mode macro', () {
    test('cas 17 : 1:1, f/8, c = 0,030 → 0,96 mm, f/16 effectif, 2 IL', () {
      expect(profondeurChampMacroMm(8, c, 1), closeTo(0.96, 0.001));
      expect(ouvertureEffective(8, 1), closeTo(16, 0.001));
      expect(perteLumiereIL(1), closeTo(2, 0.001));
    });

    test('cas 18 : 1:2 → 2,88 mm, f/12 effectif, 1,17 IL', () {
      expect(profondeurChampMacroMm(8, c, 0.5), closeTo(2.88, 0.01));
      expect(ouvertureEffective(8, 0.5), closeTo(12, 0.01));
      expect(perteLumiereIL(0.5), closeTo(1.17, 0.01));
    });

    test('cas 19 : 1:10 → 52,8 mm, f/8.8 effectif, 0,275 IL', () {
      expect(profondeurChampMacroMm(8, c, 0.1), closeTo(52.8, 0.01));
      expect(ouvertureEffective(8, 0.1), closeTo(8.8, 0.01));
      expect(perteLumiereIL(0.1), closeTo(0.275, 0.01));
    });

    test('fiche Macro : f/22 à 1:1 → ouverture effective vers f/45', () {
      expect(
        ouvertureEffective(nombreOuvertureExact(24), 1),
        closeTo(45.25, 0.01),
      );
    });

    test('grossissement ≤ 0 → ArgumentError', () {
      expect(() => profondeurChampMacroMm(8, c, 0), throwsArgumentError);
      expect(() => ouvertureEffective(8, -1), throwsArgumentError);
      expect(() => perteLumiereIL(0), throwsArgumentError);
    });

    test('macro 1:1, f/8, APS-C (c = 0,020) → 0,64 mm', () {
      // 2 × 8 × 0,02 × 2 / 1
      expect(
        profondeurChampMacroMm(8, c / apsc.coefficient, 1),
        closeTo(0.64, 0.001),
      );
    });
  });

  // Non-régression : tests de l'ancien outil, portés en mm. Les cas du
  // téléphone suivent le nouveau module principal (4,8 mm, ×5,4).
  group('Non-régression', () {
    int o(double f) => ouvertures.indexOf(f);
    double n(double f) => nombreOuvertureExact(o(f));
    double cercle(Capteur x) => cercleConfusionMm(x.coefficient);
    ZoneNettete zone(Capteur x, double mm, double f, double distanceM) =>
        zoneNettete(mm, n(f), cercle(x), distanceM * 1000);

    group('ouvertures exactes', () {
      test('√2 par IL, IL entiers exacts', () {
        expect(n(1.4), closeTo(1.4142, 1e-4));
        expect(n(2), closeTo(2, 1e-9));
        expect(n(8), closeTo(8, 1e-9));
        expect(n(5.6), closeTo(5.657, 1e-3));
        expect(n(11), closeTo(11.31, 1e-2));
      });

      test('proches des valeurs affichées', () {
        for (var i = 0; i < ouvertures.length; i++) {
          expect(
            nombreOuvertureExact(i),
            closeTo(ouvertures[i], 0.06 * ouvertures[i]),
            reason: 'f/${ouvertures[i]}',
          );
        }
      });
    });

    group('formats et focales', () {
      test('cercle de confusion selon le format', () {
        expect(cercle(pleinFormat), closeTo(0.030, 1e-9));
        expect(cercle(apsc), closeTo(0.020, 1e-9));
        expect(cercle(micro43), closeTo(0.015, 1e-9));
        expect(cercle(smartphone), closeTo(0.030 / 5.4, 1e-9));
      });

      test('changement de format à cadrage égal', () {
        // 50 mm plein format → APS-C : 35 mm (≈ 33 mm).
        expect(focalePourMemeCadrage(50, pleinFormat, apsc), 35);
        // 24 mm plein format → téléphone : module principal (≈ 4,4 mm).
        expect(focalePourMemeCadrage(24, pleinFormat, smartphone), 4.8);
        // Téléphone principal → plein format : 25,92 mm, plus proche de
        // 24 mm que de 28 mm.
        expect(focalePourMemeCadrage(4.8, smartphone, pleinFormat), 24);
      });
    });

    group('hyperfocale', () {
      test('50 mm f/8 plein format : 10,47 m', () {
        expect(hyperfocaleMm(50, n(8), cercle(pleinFormat)), closeTo(10467, 1));
      });

      test('téléphone 4,8 mm f/2 : 2,08 m', () {
        // 4,8² / (2 × 0,030 / 5,4) + 4,8 = 2 078,4 mm
        expect(hyperfocaleMm(4.8, n(2), cercle(smartphone)), closeTo(2078, 1));
      });

      test('diminue quand on ferme le diaphragme', () {
        expect(
          hyperfocaleMm(35, n(11), cercle(apsc)),
          lessThan(hyperfocaleMm(35, n(5.6), cercle(apsc))),
        );
      });
    });

    group('zoneNettete', () {
      test('50 mm f/8 plein format à 3 m : de 2,34 m à 4,19 m', () {
        final z = zone(pleinFormat, 50, 8, 3);
        expect(z.procheMm, closeTo(2338, 1));
        expect(z.lointaineMm, closeTo(4185, 1));
        expect(z.totaleMm, closeTo(1847, 1));
        expect(z.devantMm, lessThan(z.derriereMm));
        expect(z.jusquALInfini, isFalse);
      });

      test('mise au point à l\'hyperfocale : net de H/2 à l\'infini', () {
        final h = hyperfocaleMm(50, n(8), cercle(pleinFormat));
        final z = zoneNettete(50, n(8), cercle(pleinFormat), h);
        expect(z.procheMm, closeTo(h / 2, 1e-9));
        expect(z.jusquALInfini, isTrue);
        expect(z.totaleMm, double.infinity);
      });

      test('au-delà de l\'hyperfocale : net jusqu\'à l\'infini', () {
        final z = zone(pleinFormat, 50, 8, 20);
        expect(z.jusquALInfini, isTrue);
        expect(z.procheMm, lessThan(20000));
      });

      test('plus ouvert, plus long, plus près : moins de profondeur', () {
        final ref = zone(pleinFormat, 50, 8, 3).totaleMm;
        expect(zone(pleinFormat, 50, 2.8, 3).totaleMm, lessThan(ref));
        expect(zone(pleinFormat, 85, 8, 3).totaleMm, lessThan(ref));
        expect(zone(pleinFormat, 50, 8, 2).totaleMm, lessThan(ref));
      });

      test('à cadrage égal, un petit capteur donne plus de profondeur', () {
        final ff = zone(pleinFormat, 24, 2, 2);
        final tel = zone(smartphone, 4.8, 2, 2);
        expect(tel.totaleMm, greaterThan(ff.totaleMm));
      });

      test('distance inférieure à la focale : erreur', () {
        expect(() => zone(pleinFormat, 50, 8, 0.04), throwsArgumentError);
      });
    });

    test('distance minimale : 8 fois la focale, au moins 25 cm', () {
      expect(distanceMinimaleMm(14), 250);
      expect(distanceMinimaleMm(50), closeTo(400, 1e-9));
      expect(distanceMinimaleMm(600), closeTo(4800, 1e-9));
    });

    test('crans suivant et précédent', () {
      expect(cranSuivant(3), 4);
      expect(cranSuivant(10.47), 15);
      expect(cranSuivant(100), isNull);
      expect(cranPrecedent(3), 2.5);
      expect(cranPrecedent(10.47), 10);
      expect(cranPrecedent(0.25), isNull);
      expect(cranPrecedent(0.5, minimumM: 0.4), 0.4);
      expect(cranPrecedent(0.4, minimumM: 0.4), isNull);
    });
  });
}
