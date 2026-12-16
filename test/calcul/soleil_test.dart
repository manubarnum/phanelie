// Tests de lib/calcul/soleil.dart — heures en UTC, année 2027.
//
// Valeurs recalculées à la main avec les formules NOAA.
// 21/06 à Forges-les-Eaux : midi solaire = 720 − 4 × 1,544 + 1,77 = 715,6 min ;
// H = 122,28° → 489,1 min ; lever 03:46, coucher 20:05.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/soleil.dart';

const double latForges = 49.614;
const double lonForges = 1.544;
const double latPolaire = 69.65;
const double lonPolaire = 18.96;

/// Minutes UTC depuis minuit d'un instant UTC.
double minutes(DateTime t) => t.hour * 60 + t.minute + t.second / 60;

/// Heure UTC attendue, à ±[tolerance] minutes.
Matcher vers(int heure, int minute, [double tolerance = 2]) =>
    closeTo(heure * 60 + minute, tolerance);

void main() {
  group('Position du soleil', () {
    test('équinoxe, Forges, 20/03 à 12:00 UTC', () {
      // δ = −0,139° ; AH = −0,33° → hauteur 90 − 49,614 − 0,139 = 40,25°.
      final p = positionSoleil(
        DateTime.utc(2027, 3, 20, 12),
        latForges,
        lonForges,
      );
      expect(p.hauteurDeg, closeTo(40.25, 0.05));
      expect(p.azimutDeg, closeTo(179.6, 0.3));
    });

    test('solstice, Forges, 21/06 à 12:00 UTC', () {
      // δ = +23,437° ; AH = +1,10° → hauteur 63,81°, soleil juste après le sud.
      final p = positionSoleil(
        DateTime.utc(2027, 6, 21, 12),
        latForges,
        lonForges,
      );
      expect(p.hauteurDeg, closeTo(63.81, 0.05));
      expect(p.azimutDeg, greaterThan(180));
      expect(p.azimutDeg, lessThan(185));
    });

    test('un instant local donne le même résultat que son équivalent UTC', () {
      final utc = DateTime.utc(2027, 3, 20, 12);
      final a = positionSoleil(utc, latForges, lonForges);
      final b = positionSoleil(utc.toLocal(), latForges, lonForges);
      expect(b.hauteurDeg, closeTo(a.hauteurDeg, 1e-9));
      expect(b.azimutDeg, closeTo(a.azimutDeg, 1e-9));
    });

    test('azimut toujours dans [0, 360[', () {
      for (var h = 0; h < 24; h++) {
        final p = positionSoleil(
          DateTime.utc(2027, 6, 21, h),
          latForges,
          lonForges,
        );
        expect(p.azimutDeg, greaterThanOrEqualTo(0));
        expect(p.azimutDeg, lessThan(360));
      }
    });

    test('constantes de hauteur', () {
      expect(hauteurDoreeHautDeg, 6.0);
      expect(hauteurDoreeBasDeg, -4.0);
      expect(hauteurBleueBasDeg, -6.0);
      expect(hauteurLeverDeg, -0.833);
    });
  });

  group('Lever et coucher à Forges-les-Eaux (±2 min)', () {
    void verifier(DateTime date, List<int> lever, List<int> coucher) {
      final c = creneaux(date, latForges, lonForges);
      expect(minutes(c.lever!), vers(lever[0], lever[1]));
      expect(minutes(c.coucher!), vers(coucher[0], coucher[1]));
    }

    test('20 mars : 05:57 et 18:06', () {
      verifier(DateTime.utc(2027, 3, 20), [5, 57], [18, 6]);
    });
    test('21 juin : 03:46 et 20:05', () {
      verifier(DateTime.utc(2027, 6, 21), [3, 46], [20, 5]);
    });
    test('23 septembre : 05:41 et 17:50', () {
      verifier(DateTime.utc(2027, 9, 23), [5, 41], [17, 50]);
    });
    test('22 décembre : 07:48 et 15:56', () {
      verifier(DateTime.utc(2027, 12, 22), [7, 48], [15, 56]);
    });
  });

  group('Créneaux à Forges-les-Eaux, 20 mars (±2 min)', () {
    final c = creneaux(DateTime.utc(2027, 3, 20), latForges, lonForges);

    test('matin : bleue 05:25 → 05:38, dorée 05:38 → 06:40', () {
      expect(minutes(c.heureBleueMatin!.debut), vers(5, 25));
      expect(minutes(c.heureBleueMatin!.fin), vers(5, 38));
      expect(minutes(c.heureDoreeMatin!.debut), vers(5, 38));
      expect(minutes(c.heureDoreeMatin!.fin), vers(6, 40));
      expect(c.heureBleueMatin!.dureeMinutes, closeTo(12, 2));
      expect(c.heureDoreeMatin!.dureeMinutes, closeTo(62, 2));
    });

    test(
      'soir : dorée 17:24 → 18:26 (62 min), bleue 18:26 → 18:38 (12 min)',
      () {
        expect(minutes(c.heureDoreeSoir!.debut), vers(17, 24));
        expect(minutes(c.heureDoreeSoir!.fin), vers(18, 26));
        expect(minutes(c.heureBleueSoir!.debut), vers(18, 26));
        expect(minutes(c.heureBleueSoir!.fin), vers(18, 38));
        expect(c.heureDoreeSoir!.dureeMinutes, closeTo(62, 2));
        expect(c.heureBleueSoir!.dureeMinutes, closeTo(12, 2));
      },
    );
  });

  group('Azimuts au lever et au coucher (±0,5°)', () {
    test('20 mars : 89,4° et 270,9°', () {
      final c = creneaux(DateTime.utc(2027, 3, 20), latForges, lonForges);
      expect(c.azimutLeverDeg!, closeTo(89.4, 0.5));
      expect(c.azimutCoucherDeg!, closeTo(270.9, 0.5));
    });
    test('21 juin : 50,9° et 309,1° (cos A = 0,6310)', () {
      final c = creneaux(DateTime.utc(2027, 6, 21), latForges, lonForges);
      expect(c.azimutLeverDeg!, closeTo(50.9, 0.5));
      expect(c.azimutCoucherDeg!, closeTo(309.1, 0.5));
    });
    test('22 décembre : 126,6° et 233,4° (cos A = −0,5968)', () {
      final c = creneaux(DateTime.utc(2027, 12, 22), latForges, lonForges);
      expect(c.azimutLeverDeg!, closeTo(126.6, 0.5));
      expect(c.azimutCoucherDeg!, closeTo(233.4, 0.5));
    });
  });

  test('ordre, continuité et UTC aux quatre dates', () {
    final dates = [
      DateTime.utc(2027, 3, 20),
      DateTime.utc(2027, 6, 21),
      DateTime.utc(2027, 9, 23),
      DateTime.utc(2027, 12, 22),
    ];
    for (final date in dates) {
      final c = creneaux(date, latForges, lonForges);
      final suite = <DateTime>[
        c.heureBleueMatin!.debut,
        c.heureDoreeMatin!.debut,
        c.lever!,
        c.heureDoreeMatin!.fin,
        c.heureDoreeSoir!.debut,
        c.coucher!,
        c.heureDoreeSoir!.fin,
        c.heureBleueSoir!.fin,
      ];
      for (var i = 0; i + 1 < suite.length; i++) {
        expect(
          suite[i].isBefore(suite[i + 1]),
          isTrue,
          reason: '$date : rang $i',
        );
      }
      for (final instant in suite) {
        expect(instant.isUtc, isTrue);
      }
      // La fin d'un créneau est exactement le début du suivant.
      expect(c.heureBleueMatin!.fin, c.heureDoreeMatin!.debut);
      expect(c.heureDoreeSoir!.fin, c.heureBleueSoir!.debut);
    }
  });

  group('Hautes latitudes', () {
    void toutNull(CreneauxLumiere c) {
      expect(c.lever, isNull);
      expect(c.coucher, isNull);
      expect(c.azimutLeverDeg, isNull);
      expect(c.azimutCoucherDeg, isNull);
      expect(c.heureBleueMatin, isNull);
      expect(c.heureDoreeMatin, isNull);
      expect(c.heureDoreeSoir, isNull);
      expect(c.heureBleueSoir, isNull);
    }

    test('jour polaire (69,65° N, 21/06) : tout est null', () {
      // Hauteur minimale = 69,65 + 23,44 − 90 = +3,09° : −4° jamais atteint.
      toutNull(creneaux(DateTime.utc(2027, 6, 21), latPolaire, lonPolaire));
    });

    test('nuit polaire (69,65° N, 22/12) : heures bleues seulement', () {
      // Hauteur maximale = 90 − 69,65 − 23,44 = −3,09°.
      // Durée : (32,7° − 18,1°) × 4 ≈ 58 min.
      final c = creneaux(DateTime.utc(2027, 12, 22), latPolaire, lonPolaire);
      expect(c.lever, isNull);
      expect(c.coucher, isNull);
      expect(c.azimutLeverDeg, isNull);
      expect(c.azimutCoucherDeg, isNull);
      expect(c.heureDoreeMatin, isNull);
      expect(c.heureDoreeSoir, isNull);
      expect(c.heureBleueMatin!.dureeMinutes, closeTo(58, 5));
      expect(c.heureBleueSoir!.dureeMinutes, closeTo(58, 5));
      expect(c.heureBleueMatin!.fin.isBefore(c.heureBleueSoir!.debut), isTrue);
    });

    test('pôle Nord, 21/06 : tout est null, sans exception', () {
      toutNull(creneaux(DateTime.utc(2027, 6, 21), 90, 0));
    });

    test('soleil bas toute la journée (69,65° N, 10/11) : lever et coucher '
        'présents, heures dorées null (une borne manque)', () {
      // Hauteur maximale = 90 − 69,65 + δ, avec δ ≈ −17° à −18° (ordre de
      // grandeur, non recalculé) : ≈ +3°, entre −0,833° et +6°.
      // Le seuil +6° n'est jamais atteint.
      final c = creneaux(DateTime.utc(2027, 11, 10), latPolaire, lonPolaire);
      expect(c.lever, isNotNull);
      expect(c.coucher, isNotNull);
      expect(c.lever!.isBefore(c.coucher!), isTrue);
      expect(c.azimutLeverDeg, isNotNull);
      expect(c.azimutCoucherDeg, isNotNull);
      expect(c.heureBleueMatin, isNotNull);
      expect(c.heureBleueSoir, isNotNull);
      expect(c.heureDoreeMatin, isNull);
      expect(c.heureDoreeSoir, isNull);
    });
  });

  group('Jour civil et longitudes éloignées', () {
    test("l'heure de la date est ignorée", () {
      final a = creneaux(DateTime.utc(2027, 3, 20), latForges, lonForges);
      final b = creneaux(
        DateTime.utc(2027, 3, 20, 23, 59),
        latForges,
        lonForges,
      );
      expect(b.lever, a.lever);
      expect(b.coucher, a.coucher);
    });

    test('Tahiti (−17,5 ; −149,6) : le coucher tombe le lendemain en UTC', () {
      // Midi solaire ≈ 720 + 598 + 7 min ≈ 22 h 06 UTC.
      final c = creneaux(DateTime.utc(2027, 3, 20), -17.5, -149.6);
      expect(c.lever!.day, 20);
      expect(c.coucher!.day, 21);
      expect(c.lever!.isBefore(c.coucher!), isTrue);
    });

    test('hémisphère sud (Tahiti, 20/03) : soleil au nord à midi', () {
      // Azimut au lever : cos A = (sin δ − sin φ·sin h) ÷ (cos φ·cos h)
      // = (−0,00126 − 0,00437) ÷ 0,9536 = −0,0059 → 90,3° ; coucher ≈ 269,9°.
      final c = creneaux(DateTime.utc(2027, 3, 20), -17.5, -149.6);
      expect(c.azimutLeverDeg!, closeTo(90.3, 1));
      expect(c.azimutCoucherDeg!, closeTo(269.9, 1));
      // 21:00 UTC, environ 1 h avant le midi solaire (22 h 06) : AH ≈ −16,5°,
      // soleil au nord-est (azimut ≈ 45°), hauteur ≈ 67°.
      final p = positionSoleil(DateTime.utc(2027, 3, 20, 21), -17.5, -149.6);
      expect(p.azimutDeg, greaterThan(0));
      expect(p.azimutDeg, lessThan(90));
      expect(p.hauteurDeg, greaterThan(60));
    });

    test('Wallis (−176,2°, UTC+12) : jour civil du lieu', () {
      const decalage = Duration(hours: 12);
      final jour = DateTime.utc(2027, 3, 20);
      final c = creneaux(jour, -13.28, -176.2, decalageLieu: decalage);
      for (final instant in [c.lever!, c.coucher!]) {
        final local = instant.add(decalage);
        expect((local.month, local.day), (3, 20));
      }
      // Sans le décalage, la journée calculée est celle du lendemain.
      final sans = creneaux(jour, -13.28, -176.2);
      expect(sans.lever!.add(decalage).day, 21);
    });

    test('le décalage ne change rien loin de la ligne de date', () {
      final jour = DateTime.utc(2027, 6, 21);
      for (final (lat, lon, heures) in [
        (latForges, lonForges, 2),
        (-17.5, -149.6, -10),
        (-41.3, 174.8, 12),
      ]) {
        final avec = creneaux(
          jour,
          lat,
          lon,
          decalageLieu: Duration(hours: heures),
        );
        expect(avec.lever, creneaux(jour, lat, lon).lever);
      }
    });
  });

  test('erreurs : latitude ou longitude hors bornes', () {
    final date = DateTime.utc(2027, 3, 20);
    expect(() => creneaux(date, 91, 0), throwsArgumentError);
    expect(() => creneaux(date, -91, 0), throwsArgumentError);
    expect(() => creneaux(date, 0, -181), throwsArgumentError);
    expect(() => creneaux(date, 0, 181), throwsArgumentError);
    expect(() => creneaux(date, double.nan, 0), throwsArgumentError);
  });

  test('pointCardinal', () {
    expect(pointCardinal(0), 'N');
    expect(pointCardinal(22.4), 'N');
    expect(pointCardinal(22.5), 'NE');
    expect(pointCardinal(89.4), 'E');
    expect(pointCardinal(135), 'SE');
    expect(pointCardinal(180), 'S');
    expect(pointCardinal(233.4), 'SO');
    expect(pointCardinal(270.9), 'O');
    expect(pointCardinal(315), 'NO');
    expect(pointCardinal(337.5), 'N');
    expect(pointCardinal(360), 'N');
    expect(pointCardinal(-10), 'N');
  });

  test('autreFuseauProbable', () {
    // Forges, UTC+1 : |0,10 − 1| = 0,90 h → faux.
    expect(autreFuseauProbable(1.544, const Duration(hours: 1)), isFalse);
    // New York vu depuis la France : |−4,93 − 1| = 5,93 h → vrai.
    expect(autreFuseauProbable(-74, const Duration(hours: 1)), isTrue);
    // Avec le décalage d'été (+2 h) la règle se déclencherait à tort
    // (1,90 h) : l'appelant doit passer le décalage hors heure d'été.
    expect(autreFuseauProbable(1.544, const Duration(hours: 2)), isTrue);
  });

  group('Lieu', () {
    test('aller-retour JSON', () {
      const lieu = Lieu('Forges-les-Eaux', 49.614, 1.544);
      final relu = Lieu.depuisJson(
        jsonDecode(jsonEncode(lieu.versJson())) as Map<String, dynamic>,
      );
      expect(relu, lieu);
      expect(relu.hashCode, lieu.hashCode);
    });

    test('coordonnées entières acceptées', () {
      final lieu = Lieu.depuisJson({
        'nom': 'Test',
        'latitude': 49,
        'longitude': 2,
      });
      expect(lieu.latitude, 49.0);
      expect(lieu.longitude, 2.0);
    });

    test('JSON invalide → FormatException', () {
      expect(() => Lieu.depuisJson({'nom': 'Test'}), throwsFormatException);
    });

    test('lieu par défaut : Forges-les-Eaux', () {
      expect(lieuParDefaut.nom, 'Forges-les-Eaux');
      expect(lieuParDefaut.latitude, closeTo(49.614, 1e-9));
      expect(lieuParDefaut.longitude, closeTo(1.544, 1e-9));
    });
  });
}
