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
    expect(pointCardinal(0), PointCardinal.nord);
    expect(pointCardinal(22.4), PointCardinal.nord);
    expect(pointCardinal(22.5), PointCardinal.nordEst);
    expect(pointCardinal(89.4), PointCardinal.est);
    expect(pointCardinal(135), PointCardinal.sudEst);
    expect(pointCardinal(180), PointCardinal.sud);
    expect(pointCardinal(233.4), PointCardinal.sudOuest);
    expect(pointCardinal(270.9), PointCardinal.ouest);
    expect(pointCardinal(315), PointCardinal.nordOuest);
    expect(pointCardinal(337.5), PointCardinal.nord);
    expect(pointCardinal(360), PointCardinal.nord);
    expect(pointCardinal(-10), PointCardinal.nord);
  });

  test('autreFuseauProbable', () {
    // Forges, UTC+1 : |0,10 − 1| = 0,90 h → faux.
    expect(autreFuseauProbable(1.544, const Duration(hours: 1)), isFalse);
    // New York vu depuis la France : |−4,93 − 1| = 5,93 h → vrai.
    expect(autreFuseauProbable(-74, const Duration(hours: 1)), isTrue);
    // Avec le décalage d'été (+2 h) la règle se déclencherait à tort
    // (1,90 h) : l'appelant doit passer le décalage hors heure d'été.
    expect(autreFuseauProbable(1.544, const Duration(hours: 2)), isTrue);
    // Seuil de 1,75 h (E12, décision 26). Saint-Jacques-de-Compostelle :
    // |−0,57 − 1| = 1,57 h → faux. Mayotte : |3,02 − 1| = 2,02 h → vrai.
    expect(autreFuseauProbable(-8.54, const Duration(hours: 1)), isFalse);
    expect(autreFuseauProbable(45.23, const Duration(hours: 1)), isTrue);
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

    test('coordonnées hors bornes → FormatException (E10)', () {
      for (final (latitude, longitude) in [
        (95, 1.7),
        (-90.5, 1.7),
        (49.5, 180.5),
        (49.5, double.nan),
      ]) {
        expect(
          () => Lieu.depuisJson({
            'nom': 'Corrompu',
            'latitude': latitude,
            'longitude': longitude,
          }),
          throwsFormatException,
          reason: '$latitude ; $longitude',
        );
      }
      // Les bornes elles-mêmes sont acceptées.
      final pole = Lieu.depuisJson({
        'nom': 'Pôle',
        'latitude': 90,
        'longitude': -180,
      });
      expect(pole.latitude, 90);
    });

    test('lieu par défaut : Gournay-en-Bray', () {
      expect(lieuParDefaut.nom, 'Gournay-en-Bray');
      expect(lieuParDefaut.latitude, closeTo(49.482734, 1e-9));
      expect(lieuParDefaut.longitude, closeTo(1.714086, 1e-9));
      expect(lieuParDefaut.codePostal, '76220');
      expect(lieuParDefaut.departement, 'Seine-Maritime');
      expect(lieuParDefaut.estPosition, isFalse);
    });

    test('champs facultatifs : aller-retour JSON', () {
      const lieu = Lieu(
        'Gournay-en-Bray',
        49.482734,
        1.714086,
        codePostal: '76220',
        departement: 'Seine-Maritime',
      );
      final json = lieu.versJson();
      expect(json['codePostal'], '76220');
      expect(json.containsKey('estPosition'), isFalse);
      final relu = Lieu.depuisJson(
        jsonDecode(jsonEncode(json)) as Map<String, dynamic>,
      );
      expect(relu, lieu);
      expect(relu.departement, 'Seine-Maritime');
    });

    test('sans champs facultatifs : JSON minimal', () {
      const lieu = Lieu('Test', 49, 2);
      expect(lieu.versJson().keys, ['nom', 'latitude', 'longitude']);
    });

    test('champ facultatif de mauvais type : ignoré (E7)', () {
      final lieu = Lieu.depuisJson({
        'nom': 'Test',
        'latitude': 49,
        'longitude': 2,
        'codePostal': 76220,
        'departement': null,
      });
      expect(lieu.codePostal, isNull);
      expect(lieu.departement, isNull);
    });

    test('position du téléphone : arrondie au centième, sans nom', () {
      final p = Lieu.position(49.48273, 1.71409);
      expect(p.latitude, 49.48);
      expect(p.longitude, 1.71);
      expect(p.nom, '');
      expect(p.estPosition, isTrue);
      final relu = Lieu.depuisJson(
        jsonDecode(jsonEncode(p.versJson())) as Map<String, dynamic>,
      );
      expect(relu.estPosition, isTrue);
      expect(relu, p);
    });

    test('égalité : coordonnées à 0,001° près, même code postal', () {
      const a = Lieu('Gournay-en-Bray', 49.4827, 1.7141, codePostal: '76220');
      expect(
        a,
        const Lieu('Gournay-en-Bray', 49.4831, 1.7138, codePostal: '76220'),
      );
      expect(
        a,
        isNot(
          const Lieu('Gournay-en-Bray', 49.4850, 1.7141, codePostal: '76220'),
        ),
      );
      expect(a, isNot(const Lieu('Gournay-en-Bray', 49.4827, 1.7141)));
      expect(
        a.hashCode,
        const Lieu(
          'Gournay-en-Bray',
          49.4831,
          1.7138,
          codePostal: '76220',
        ).hashCode,
      );
    });
  });

  // Non-régression : valeurs de référence de la bibliothèque Python astral
  // 3.2 (algorithme NOAA), en UTC, ±2 min ; azimuts ±0,5°.
  group('Référence indépendante : SPA du NREL (±30 s)', () {
    // Heures UTC calculées par l'algorithme SPA du NREL, indépendant de
    // celui du code (revue finale du 21/12/2026) : −6°, −4°, lever, +6°,
    // +6°, coucher, −4°, −6°, puis azimuts du lever et du coucher.
    Matcher a30s(DateTime attendu) => predicate<DateTime>(
      (t) => t.difference(attendu).inMilliseconds.abs() <= 30000,
      'à 30 s de $attendu',
    );

    void verifier(
      CreneauxLumiere cr,
      List<DateTime> passages,
      double azimutLever,
      double azimutCoucher,
    ) {
      expect(cr.heureBleueMatin!.debut, a30s(passages[0]));
      expect(cr.heureBleueMatin!.fin, a30s(passages[1]));
      expect(cr.heureDoreeMatin!.debut, a30s(passages[1]));
      expect(cr.lever, a30s(passages[2]));
      expect(cr.heureDoreeMatin!.fin, a30s(passages[3]));
      expect(cr.heureDoreeSoir!.debut, a30s(passages[4]));
      expect(cr.coucher, a30s(passages[5]));
      expect(cr.heureDoreeSoir!.fin, a30s(passages[6]));
      expect(cr.heureBleueSoir!.debut, a30s(passages[6]));
      expect(cr.heureBleueSoir!.fin, a30s(passages[7]));
      expect(cr.azimutLeverDeg, closeTo(azimutLever, 0.2));
      expect(cr.azimutCoucherDeg, closeTo(azimutCoucher, 0.2));
    }

    DateTime utc(int mois, int jour, int h, int min, int s) =>
        DateTime.utc(2026, mois, jour, h, min, s);

    test('Gournay-en-Bray, 21/12/2026', () {
      final cr = creneaux(
        DateTime(2026, 12, 21),
        lieuParDefaut.latitude,
        lieuParDefaut.longitude,
        decalageLieu: const Duration(hours: 1),
      );
      verifier(
        cr,
        [
          utc(12, 21, 7, 8, 39),
          utc(12, 21, 7, 23, 0),
          utc(12, 21, 7, 46, 37),
          utc(12, 21, 8, 43, 21),
          utc(12, 21, 14, 59, 3),
          utc(12, 21, 15, 55, 46),
          utc(12, 21, 16, 19, 23),
          utc(12, 21, 16, 33, 44),
        ],
        126.5,
        233.5,
      );
    });

    test('Gournay-en-Bray, 21/06/2026', () {
      final cr = creneaux(
        DateTime(2026, 6, 21),
        lieuParDefaut.latitude,
        lieuParDefaut.longitude,
        decalageLieu: const Duration(hours: 2),
      );
      verifier(
        cr,
        [
          utc(6, 21, 3, 2, 41),
          utc(6, 21, 3, 20, 22),
          utc(6, 21, 3, 46, 25),
          utc(6, 21, 4, 37, 22),
          utc(6, 21, 19, 12, 32),
          utc(6, 21, 20, 3, 28),
          utc(6, 21, 20, 29, 32),
          utc(6, 21, 20, 47, 12),
        ],
        51.0,
        309.0,
      );
    });

    test('Saint-Denis (La Réunion), 21/12/2026', () {
      final cr = creneaux(
        DateTime(2026, 12, 21),
        -20.88,
        55.45,
        decalageLieu: const Duration(hours: 4),
      );
      verifier(
        cr,
        [
          utc(12, 21, 1, 9, 13),
          utc(12, 21, 1, 18, 52),
          utc(12, 21, 1, 34, 0),
          utc(12, 21, 2, 6, 5),
          utc(12, 21, 14, 26, 20),
          utc(12, 21, 14, 58, 25),
          utc(12, 21, 15, 13, 32),
          utc(12, 21, 15, 23, 11),
        ],
        115.6,
        244.4,
      );
    });
  });

  group('Non-régression (astral)', () {
    const forgesLat = 49.6125;
    const forgesLon = 1.5442;
    const tromsoLat = 69.6496;
    const tromsoLon = 18.9560;
    const tolerance = Duration(minutes: 2);

    void proche(DateTime? reel, String jour, String attendu) {
      expect(reel, isNotNull, reason: 'attendu $attendu');
      final ref = DateTime.parse('${jour}T${attendu}Z');
      final ecart = reel!.toUtc().difference(ref).abs();
      expect(
        ecart <= tolerance,
        isTrue,
        reason: 'obtenu ${reel.toUtc()}, attendu $ref (écart $ecart)',
      );
    }

    void creneauProche(Creneau? c, String jour, List<String> bornes) {
      expect(c, isNotNull, reason: 'créneau ${bornes.join('-')} attendu');
      proche(c!.debut, jour, bornes[0]);
      proche(c.fin, jour, bornes[1]);
    }

    void journee(
      String jour, {
      required String lever,
      required String coucher,
      required List<String> bleueMatin,
      required List<String> doreeMatin,
      required List<String> doreeSoir,
      required List<String> bleueSoir,
      required double azimutLever,
      required double azimutCoucher,
      double latitude = forgesLat,
      double longitude = forgesLon,
    }) {
      final c = creneaux(DateTime.parse(jour), latitude, longitude);
      proche(c.lever, jour, lever);
      proche(c.coucher, jour, coucher);
      creneauProche(c.heureBleueMatin, jour, bleueMatin);
      creneauProche(c.heureDoreeMatin, jour, doreeMatin);
      creneauProche(c.heureDoreeSoir, jour, doreeSoir);
      creneauProche(c.heureBleueSoir, jour, bleueSoir);
      expect(c.azimutLeverDeg, closeTo(azimutLever, 0.5));
      expect(c.azimutCoucherDeg, closeTo(azimutCoucher, 0.5));
    }

    group('Forges-les-Eaux', () {
      test('équinoxe de printemps', () {
        journee(
          '2026-03-20',
          lever: '05:57:07',
          coucher: '18:06:19',
          bleueMatin: ['05:24:35', '05:36:48'],
          doreeMatin: ['05:36:48', '06:38:13'],
          doreeSoir: ['17:25:08', '18:26:42'],
          bleueSoir: ['18:26:42', '18:38:57'],
          azimutLever: 89.3,
          azimutCoucher: 271.0,
        );
      });

      test('solstice d\'été', () {
        journee(
          '2026-06-21',
          lever: '03:46:47',
          coucher: '20:04:29',
          bleueMatin: ['03:01:58', '03:19:33'],
          doreeMatin: ['03:19:33', '04:36:35'],
          doreeSoir: ['19:14:41', '20:31:44'],
          bleueSoir: ['20:31:44', '20:49:18'],
          azimutLever: 50.9,
          azimutCoucher: 309.1,
        );
      });

      test('équinoxe d\'automne', () {
        journee(
          '2026-09-23',
          lever: '05:41:51',
          coucher: '17:49:38',
          bleueMatin: ['05:09:13', '05:21:28'],
          doreeMatin: ['05:21:28', '06:23:02'],
          doreeSoir: ['17:08:32', '18:09:58'],
          bleueSoir: ['18:09:58', '18:22:11'],
          azimutLever: 89.2,
          azimutCoucher: 270.5,
        );
      });

      test('solstice d\'hiver', () {
        journee(
          '2026-12-21',
          lever: '07:48:14',
          coucher: '15:55:33',
          bleueMatin: ['07:09:23', '07:23:34'],
          doreeMatin: ['07:23:34', '08:43:38'],
          doreeSoir: ['15:00:09', '16:20:12'],
          bleueSoir: ['16:20:12', '16:34:23'],
          azimutLever: 126.7,
          azimutCoucher: 233.3,
        );
      });

      test('durées et ordre des créneaux', () {
        final c = creneaux(DateTime(2026, 12, 21), forgesLat, forgesLon);
        expect(c.heureBleueMatin!.fin, c.heureDoreeMatin!.debut);
        expect(c.heureDoreeSoir!.fin, c.heureBleueSoir!.debut);
        expect(c.heureDoreeMatin!.dureeMinutes, closeTo(80, 2));
        expect(c.lever!.isAfter(c.heureDoreeMatin!.debut), isTrue);
        expect(c.lever!.isBefore(c.heureDoreeMatin!.fin), isTrue);
        expect(c.midiSolaire.isAfter(c.lever!), isTrue);
        expect(c.hauteurMidiDeg, closeTo(90 - forgesLat - 23.44, 0.1));
      });
    });

    test('hauteur au lever et azimut cohérents', () {
      final c = creneaux(DateTime(2026, 6, 21), forgesLat, forgesLon);
      final p = positionSoleil(c.lever!, forgesLat, forgesLon);
      expect(p.hauteurDeg, closeTo(hauteurLeverDeg, 0.05));
      expect(p.azimutDeg, closeTo(c.azimutLeverDeg!, 0.2));
    });

    test('au plus haut vers le sud à midi solaire', () {
      final c = creneaux(DateTime(2026, 3, 20), forgesLat, forgesLon);
      final p = positionSoleil(c.midiSolaire, forgesLat, forgesLon);
      expect(p.azimutDeg, closeTo(180, 0.5));
      expect(p.hauteurDeg, closeTo(c.hauteurMidiDeg, 0.05));
      expect(c.midiSolaire.isUtc, isTrue);
    });

    group('régions polaires', () {
      test('Tromsø, équinoxe : journée complète', () {
        journee(
          '2026-03-20',
          latitude: tromsoLat,
          longitude: tromsoLon,
          lever: '04:44:22',
          coucher: '17:01:02',
          bleueMatin: ['03:43:06', '04:06:21'],
          doreeMatin: ['04:06:21', '06:01:35'],
          doreeSoir: ['15:43:27', '17:39:19'],
          bleueSoir: ['17:39:19', '18:02:47'],
          azimutLever: 88.3,
          azimutCoucher: 272.2,
        );
      });

      test('nuit polaire : midi solaire défini, soleil sous l\'horizon', () {
        final c = creneaux(DateTime(2026, 12, 21), tromsoLat, tromsoLon);
        expect(c.lever, isNull);
        expect(c.hauteurMidiDeg, closeTo(-3.09, 0.1));
        expect(c.midiSolaire.isAfter(c.heureBleueMatin!.fin), isTrue);
        expect(c.midiSolaire.isBefore(c.heureBleueSoir!.debut), isTrue);
      });

      test('pôle Nord en hiver : rien n\'est atteint', () {
        final c = creneaux(DateTime(2026, 12, 21), 89, 0);
        expect(c.lever, isNull);
        expect(c.coucher, isNull);
        expect(c.heureBleueMatin, isNull);
        expect(c.heureDoreeMatin, isNull);
        expect(c.heureDoreeSoir, isNull);
        expect(c.heureBleueSoir, isNull);
      });

      test('pôle Nord en été : soleil toujours haut, aucun créneau', () {
        final c = creneaux(DateTime(2026, 6, 21), 89, 0);
        expect(c.lever, isNull);
        expect(c.heureDoreeMatin, isNull);
        expect(c.heureDoreeSoir, isNull);
      });
    });
  });
}
