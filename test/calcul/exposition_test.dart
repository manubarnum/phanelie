import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/exposition.dart';

/// Espace insécable et espace fine insécable attendues dans les libellés.
const ins = '\u00A0';
const fine = '\u202F';
const moins = '\u2212';

/// Gluon après la barre de « f/8 » : pas de retour à la ligne.
const gluon = '\u2060';

/// Raccourci : (ouverture, vitesse, ISO[, filtre]) en index.
Exposition e(int o, int v, int i, [int nd = 0]) => Exposition(o, v, i, nd);

void main() {
  group('Tables (T30)', () {
    test('longueurs et index maximaux', () {
      expect(ouvertures.length, 25);
      expect(vitesses.length, 52);
      expect(isos.length, 25);
      expect(Reglage.ouverture.indexMax, ouvertures.length - 1);
      expect(Reglage.vitesse.indexMax, vitesses.length - 1);
      expect(Reglage.iso.indexMax, isos.length - 1);
    });

    test('identiques aux données de assets/donnees/tables.json', () {
      final tables = jsonDecode(
        File('assets/donnees/tables.json').readAsStringSync(),
      ) as Map<String, dynamic>;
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

    test('chaque table finit sur un IL entier', () {
      for (final r in Reglage.values) {
        expect(r.indexMax % 3, 0);
      }
    });

    test('repères', () {
      expect(ouvertures[0], 1.4);
      expect(ouvertures[6], 2.8);
      expect(ouvertures[9], 4);
      expect(ouvertures[12], 5.6);
      expect(ouvertures[15], 8);
      expect(ouvertures[18], 11);
      expect(ouvertures[21], 16);
      expect(ouvertures[24], 22);
      expect(vitesses[0], '1/4000');
      expect(vitesses[3], '1/2000');
      expect(vitesses[6], '1/1000');
      expect(vitesses[12], '1/250');
      expect(vitesses[15], '1/125');
      expect(vitesses[18], '1/60');
      expect(vitesses[24], '1/15');
      expect(vitesses[30], '1/4');
      expect(vitesses[36], '1');
      expect(vitesses[39], '2');
      expect(vitesses[45], '8');
      expect(vitesses[48], '15');
      expect(vitesses[49], '20');
      expect(vitesses[51], '30');
      expect(isos[0], 100);
      expect(isos[3], 200);
      expect(isos[12], 1600);
      expect(isos[15], 3200);
      expect(isos[18], 6400);
      expect(isos[24], 25600);
    });

    test('pas et filtres', () {
      expect(Pas.unIL.crans, 3);
      expect(Pas.tiersIL.crans, 1);
      expect(FiltreNd.aucun.tiers, 0);
      expect(FiltreNd.nd8.tiers, 9);
      expect(FiltreNd.nd64.tiers, 18);
      expect(FiltreNd.nd1000.tiers, 30);
      expect(FiltreNd.libre.tiers, isNull);
      expect(filtreNdMaxTiers, 45);
      expect(filtreNdLibreMinTiers, 3);
      expect(filtreNdLibrePasTiers, 3);
    });

    test('départ : f/8, 1/125, ISO 100', () {
      expect(expositionDeDepart, e(15, 15, 0));
      expect(expositionDeDepart.filtreNd, 0);
    });
  });

  group('Exposition', () {
    test('égalité, hashCode, copieAvec', () {
      expect(e(15, 15, 0), e(15, 15, 0, 0));
      expect(e(15, 15, 0).hashCode, e(15, 15, 0).hashCode);
      expect(e(15, 15, 0) == e(15, 15, 0, 9), isFalse);
      expect(e(15, 15, 0).copieAvec(vitesse: 12, filtreNd: 9), e(15, 12, 0, 9));
    });

    test('indexDe et avecIndex', () {
      const x = Exposition(1, 2, 3, 6);
      expect(x.indexDe(Reglage.ouverture), 1);
      expect(x.indexDe(Reglage.vitesse), 2);
      expect(x.indexDe(Reglage.iso), 3);
      expect(x.avecIndex(Reglage.vitesse, 20), e(1, 20, 3, 6));
    });

    test('estValide', () {
      expect(e(15, 15, 0).estValide, isTrue);
      expect(e(0, 0, 0).estValide, isTrue);
      expect(e(24, 51, 24, 45).estValide, isTrue);
      expect(e(25, 15, 0).estValide, isFalse);
      expect(e(15, 52, 0).estValide, isFalse);
      expect(e(15, 15, 25).estValide, isFalse);
      expect(e(-1, 15, 0).estValide, isFalse);
      expect(e(15, 15, 0, 46).estValide, isFalse);
      expect(e(15, 15, 0, -1).estValide, isFalse);
    });
  });

  group('compenser', () {
    test('T1 : f/8 → f/11, ISO verrouillé : 1/250 → 1/125', () {
      expect(
        compenser(e(15, 12, 0), Reglage.ouverture, 18, Reglage.iso),
        e(18, 15, 0),
      );
    });

    test('T2 : même cas, vitesse verrouillée : ISO 100 → 200', () {
      expect(
        compenser(e(15, 12, 0), Reglage.ouverture, 18, Reglage.vitesse),
        e(18, 12, 3),
      );
    });

    test('T3 : tiers, f/8 → f/9 : 1/250 → 1/200', () {
      expect(
        compenser(e(15, 12, 0), Reglage.ouverture, 16, Reglage.iso),
        e(16, 13, 0),
      );
    });

    test('T4 : Portrait, f/2.8 → f/5.6 : 1/250 → 1/60', () {
      expect(
        compenser(e(6, 12, 0), Reglage.ouverture, 12, Reglage.iso),
        e(12, 18, 0),
      );
    });

    test('T5 : Paysage, f/11 → f/5.6 : 1/125 → 1/500', () {
      expect(
        compenser(e(18, 15, 0), Reglage.ouverture, 12, Reglage.iso),
        e(12, 9, 0),
      );
    });

    test('T6 : Sport a, 1/250 → 1/1000, ISO verrouillé : f/8 → f/4', () {
      expect(
        compenser(e(15, 12, 0), Reglage.vitesse, 6, Reglage.iso),
        e(9, 6, 0),
      );
    });

    test('T7 : Sport b, 1/1000 → 1/2000, ouverture verrouillée : ISO 200', () {
      expect(
        compenser(e(9, 6, 0), Reglage.vitesse, 3, Reglage.ouverture),
        e(9, 3, 3),
      );
    });

    test('T8 : Nuit, 30 s → 15 s, ouverture verrouillée : ISO 3 200', () {
      expect(
        compenser(e(6, 51, 12), Reglage.vitesse, 48, Reglage.ouverture),
        e(6, 48, 15),
      );
    });

    test('T9 : Architecture, ISO 3 200 → 100 : 1/125 → 1/4', () {
      expect(
        compenser(e(15, 15, 15), Reglage.iso, 0, Reglage.ouverture),
        e(15, 30, 0),
      );
    });

    test('T10 : Rue, f/8 → f/11, vitesse verrouillée : ISO 800', () {
      expect(
        compenser(e(15, 12, 6), Reglage.ouverture, 18, Reglage.vitesse),
        e(18, 12, 9),
      );
    });

    test('T11 : parcours étape 2, f/8 → f/4 sans changer l\'exposition', () {
      final r = compenser(
        expositionDeDepart,
        Reglage.ouverture,
        9,
        Reglage.iso,
      );
      expect(r, e(9, 9, 0));
      expect(r!.ecartEnTiers(expositionDeDepart), 0);
    });

    test('Animaux : 1/500 → 1/1000, ouverture verrouillée : ISO 800', () {
      expect(
        compenser(e(12, 9, 6), Reglage.vitesse, 6, Reglage.ouverture),
        e(12, 6, 9),
      );
    });

    test('Macro : f/8 → f/16, ISO verrouillé : 1/60', () {
      expect(
        compenser(e(15, 12, 0), Reglage.ouverture, 21, Reglage.iso),
        e(21, 18, 0),
      );
    });

    test('ISO modifié, vitesse verrouillée : l\'ouverture se ferme', () {
      expect(
        compenser(e(15, 15, 0), Reglage.iso, 3, Reglage.vitesse),
        e(18, 15, 3),
      );
    });

    test('T12 : butée haute (fiche 9), 1/125 → 2 s dépasse f/22', () {
      expect(compenser(e(18, 15, 0), Reglage.vitesse, 39, Reglage.iso), isNull);
    });

    test('T13 : butée basse, l\'ISO passerait sous 100', () {
      expect(
        compenser(e(15, 15, 0), Reglage.ouverture, 12, Reglage.vitesse),
        isNull,
      );
    });

    test('compensation exactement en bord de table : acceptée', () {
      // f/11 → f/22 (+6), ISO verrouillé : vitesse 45 + 6 = 51 (30 s).
      expect(
        compenser(e(18, 45, 0), Reglage.ouverture, 24, Reglage.iso),
        e(24, 51, 0),
      );
      // Un cran de plus côté vitesse serait hors table.
      expect(
        compenser(e(18, 46, 0), Reglage.ouverture, 24, Reglage.iso),
        isNull,
      );
    });

    test('nouvelIndex identique : état inchangé', () {
      expect(
        compenser(e(15, 12, 0), Reglage.ouverture, 15, Reglage.iso),
        e(15, 12, 0),
      );
    });

    test('le filtre ND est conservé', () {
      expect(
        compenser(e(15, 12, 0, 9), Reglage.ouverture, 18, Reglage.iso),
        e(18, 15, 0, 9),
      );
    });

    test('T14 : erreurs d\'argument', () {
      expect(
        () => compenser(e(15, 12, 0), Reglage.iso, 3, Reglage.iso),
        throwsArgumentError,
      );
      expect(
        () => compenser(e(15, 12, 0), Reglage.ouverture, -1, Reglage.iso),
        throwsArgumentError,
      );
      expect(
        () => compenser(e(15, 12, 0), Reglage.ouverture, 25, Reglage.iso),
        throwsArgumentError,
      );
      expect(
        () => compenser(e(15, 12, 0), Reglage.vitesse, 52, Reglage.iso),
        throwsArgumentError,
      );
      expect(
        () => compenser(e(15, 12, 0), Reglage.iso, 25, Reglage.vitesse),
        throwsArgumentError,
      );
    });

    test('l\'écart reste nul pour toute compensation réussie', () {
      const depart = Exposition(12, 20, 9);
      for (final modifie in Reglage.values) {
        for (final verrouille in Reglage.values) {
          if (modifie == verrouille) continue;
          for (var i = 0; i <= modifie.indexMax; i++) {
            final r = compenser(depart, modifie, i, verrouille);
            if (r == null) continue;
            expect(r.estValide, isTrue);
            expect(r.indexDe(verrouille), depart.indexDe(verrouille));
            expect(r.ecartEnTiers(depart), 0);
          }
        }
      }
    });
  });

  group('ecartEnTiers', () {
    test('T15 : nul', () {
      expect(e(15, 15, 0).ecartEnTiers(e(15, 15, 0)), 0);
    });

    test('T16 : négatif (f/8 → f/11)', () {
      expect(e(18, 15, 0).ecartEnTiers(e(15, 15, 0)), -3);
    });

    test('T17 : positif (vitesse +4 crans)', () {
      expect(e(15, 19, 0).ecartEnTiers(e(15, 15, 0)), 4);
    });

    test('T18 : extrême, 24 + 51 + 24 = 99', () {
      expect(e(0, 51, 24).ecartEnTiers(e(24, 0, 0)), 99);
      expect(e(24, 0, 0).ecartEnTiers(e(0, 51, 24)), -99);
    });

    test('T19 : filtre ND1000 seul : −30', () {
      expect(e(18, 15, 0, 30).ecartEnTiers(e(18, 15, 0)), -30);
    });

    test('T33 : ISO 100 → 400 : +6 tiers (2 IL)', () {
      expect(e(15, 15, 6).ecartEnTiers(e(15, 15, 0)), 6);
    });
  });

  group('compenserFiltreNd', () {
    test('T20 : ND1000, f/11, 1/125, ISO 100 → 8 s', () {
      final r = compenserFiltreNd(e(18, 15, 0), 30, Reglage.vitesse);
      expect(r, e(18, 45, 0, 30));
      expect(r!.ecartEnTiers(e(18, 15, 0)), 0);
    });

    test('T21 : ND8 → 1/15', () {
      expect(
        compenserFiltreNd(e(18, 15, 0), 9, Reglage.vitesse),
        e(18, 24, 0, 9),
      );
    });

    test('T22 : ND64 → 0,5 s', () {
      expect(
        compenserFiltreNd(e(18, 15, 0), 18, Reglage.vitesse),
        e(18, 33, 0, 18),
      );
    });

    test('T23 : butée, 30 + 30 = 60 > 51', () {
      expect(compenserFiltreNd(e(18, 30, 0), 30, Reglage.vitesse), isNull);
    });

    test('T24 : ND8 compensé par l\'ouverture : f/11 → f/4', () {
      expect(
        compenserFiltreNd(e(18, 15, 0), 9, Reglage.ouverture),
        e(9, 15, 0, 9),
      );
    });

    test('ND8 compensé par l\'ISO : 100 → 800', () {
      expect(compenserFiltreNd(e(18, 15, 0), 9, Reglage.iso), e(18, 15, 9, 9));
    });

    test('butée côté ouverture', () {
      expect(compenserFiltreNd(e(3, 15, 0), 9, Reglage.ouverture), isNull);
    });

    test('retrait du filtre : retour à 1/125', () {
      expect(
        compenserFiltreNd(e(18, 45, 0, 30), 0, Reglage.vitesse),
        e(18, 15, 0),
      );
    });

    test('erreurs : hors de 0..45', () {
      expect(
        () => compenserFiltreNd(e(18, 15, 0), -1, Reglage.vitesse),
        throwsArgumentError,
      );
      expect(
        () => compenserFiltreNd(e(18, 15, 0), 46, Reglage.vitesse),
        throwsArgumentError,
      );
    });
  });

  group('arrondiAuILEntier', () {
    test('T28 : IL entiers les plus proches', () {
      expect(e(16, 13, 1).arrondiAuILEntier(), e(15, 12, 0));
      expect(e(17, 14, 2).arrondiAuILEntier(), e(18, 15, 3));
      expect(e(15, 49, 0).arrondiAuILEntier(), e(15, 48, 0));
      expect(e(23, 50, 23).arrondiAuILEntier(), e(24, 51, 24));
      expect(e(15, 12, 0).arrondiAuILEntier(), e(15, 12, 0));
    });

    test('bornes et filtre conservés', () {
      expect(e(0, 0, 0).arrondiAuILEntier(), e(0, 0, 0));
      expect(e(1, 1, 1).arrondiAuILEntier(), e(0, 0, 0));
      expect(e(24, 51, 24, 30).arrondiAuILEntier(), e(24, 51, 24, 30));
    });

    test('plusieurs réglages en tiers : exposition conservée', () {
      // f/9, 1/160, ISO 160 → f/8, 1/250, ISO 200 (et non 1/125 : +1 IL).
      expect(e(16, 14, 2).arrondiAuILEntier(), e(15, 12, 3));
      expect(e(15, 12, 3).ecartEnTiers(e(16, 14, 2)), 0);
      // f/9, 1/200, ISO 100 → f/8, 1/250.
      expect(e(16, 13, 0).arrondiAuILEntier(), e(15, 12, 0));
    });

    test('décalage : changement d\'exposition au plus près', () {
      // f/9 : vers f/8 (+1 tiers) sans décalage, vers f/11 (−2 tiers) pour
      // suivre une référence qui perd 1 tiers.
      expect(e(16, 15, 0).arrondiAuILEntier(), e(15, 15, 0));
      expect(e(16, 15, 0).arrondiAuILEntier(decalage: -1), e(18, 15, 0));
    });

    test('toute la table : IL entiers, exposition à 1/3 IL près au plus', () {
      for (var o = 0; o < ouvertures.length; o++) {
        for (var v = 0; v < vitesses.length; v++) {
          for (var i = 0; i < isos.length; i++) {
            final depart = e(o, v, i);
            final r = depart.arrondiAuILEntier();
            final valide =
                r.ouverture % 3 == 0 &&
                r.vitesse % 3 == 0 &&
                r.iso % 3 == 0 &&
                r.ouverture < ouvertures.length &&
                r.vitesse < vitesses.length &&
                r.iso < isos.length &&
                r.ecartEnTiers(depart).abs() <= 1;
            if (!valide) fail('$depart → $r');
          }
        }
      }
    });

    test(
      'T29 : en Équivalence, arrondi par compenser sans changer l\'exposition',
      () {
        final r = compenser(e(16, 13, 0), Reglage.ouverture, 15, Reglage.iso);
        expect(r, e(15, 12, 0));
        expect(r!.ecartEnTiers(e(16, 13, 0)), 0);
      },
    );
  });

  group('Libellés', () {
    test('T25 : libelleEcart', () {
      expect(libelleEcart(0), 'Exposition correcte');
      expect(libelleEcart(-2), 'Sous-exposée de 2/3${ins}IL');
      expect(libelleEcart(-1), 'Sous-exposée de 1/3${ins}IL');
      expect(libelleEcart(3), 'Surexposée de 1${ins}IL');
      expect(libelleEcart(4), 'Surexposée de 1${ins}IL${ins}1/3');
      expect(libelleEcart(11), 'Surexposée de 3${ins}IL${ins}2/3');
      expect(libelleEcart(-30), 'Sous-exposée de 10${ins}IL');
    });

    test('etatExposition', () {
      expect(etatExposition(0), EtatExposition.correcte);
      expect(etatExposition(-1), EtatExposition.sousExposee);
      expect(etatExposition(1), EtatExposition.surexposee);
    });

    test('libelleOuverture', () {
      expect(libelleOuverture(0), 'f/1.4');
      expect(libelleOuverture(3), 'f/2');
      expect(libelleOuverture(12), 'f/5.6');
      expect(libelleOuverture(15), 'f/8');
      expect(libelleOuverture(24), 'f/22');
    });

    test('libelleVitesse', () {
      expect(libelleVitesse(15), '1/125${ins}s');
      expect(libelleVitesse(15, court: true), '1/125');
      expect(libelleVitesse(0, court: true), '1/4000');
      expect(libelleVitesse(31), '0,3${ins}s');
      expect(libelleVitesse(36), '1${ins}s');
      expect(libelleVitesse(51), '30${ins}s');
    });

    test('libelleIso', () {
      expect(libelleIso(0), 'ISO${ins}100');
      expect(libelleIso(9), 'ISO${ins}800');
      expect(libelleIso(10), 'ISO${ins}1${fine}000');
      expect(libelleIso(12), 'ISO${ins}1${fine}600');
      expect(libelleIso(21), 'ISO${ins}12${fine}800');
      expect(libelleIso(24), 'ISO${ins}25${fine}600');
    });

    test('index hors table : RangeError', () {
      expect(() => libelleOuverture(25), throwsRangeError);
      expect(() => libelleVitesse(52), throwsRangeError);
      expect(() => libelleIso(-1), throwsRangeError);
    });

    test('T26 : messageCompensation', () {
      expect(
        messageCompensation(e(15, 12, 0), e(18, 15, 0)),
        'f/${gluon}8 → f/${gluon}11$ins: ${moins}1${ins}IL · donc '
        '1/250 → 1/125$ins: +1${ins}IL',
      );
      expect(
        messageCompensation(e(15, 12, 0), e(16, 13, 0)),
        'f/${gluon}8 → f/${gluon}9$ins: ${moins}1/3${ins}IL · donc '
        '1/250 → 1/200$ins: +1/3${ins}IL',
      );
    });

    test('messageCompensation : réglage modifié cité en premier', () {
      // Sport a : la vitesse est modifiée, l'ouverture compense.
      expect(
        messageCompensation(e(15, 12, 0), e(9, 6, 0), modifie: Reglage.vitesse),
        '1/250 → 1/1000$ins: ${moins}2${ins}IL · donc '
        'f/${gluon}8 → f/${gluon}4$ins: +2${ins}IL',
      );
      // ISO qui compense.
      expect(
        messageCompensation(e(15, 12, 0), e(18, 12, 3)),
        'f/${gluon}8 → f/${gluon}11$ins: ${moins}1${ins}IL · donc '
        'ISO${ins}100 → ISO${ins}200$ins: +1${ins}IL',
      );
    });

    test('messageCompensation : aucun changement → chaîne vide', () {
      expect(messageCompensation(e(15, 12, 0), e(15, 12, 0)), '');
    });
  });

  group('modeReflex (T27)', () {
    test('Équivalence : selon le réglage qui compense', () {
      expect(
        modeReflex(ModeExposition.equivalence, Reglage.ouverture, Reglage.iso),
        ModeReflex.prioriteOuverture,
      );
      expect(
        modeReflex(ModeExposition.equivalence, Reglage.vitesse, Reglage.iso),
        ModeReflex.prioriteVitesse,
      );
      expect(
        modeReflex(
          ModeExposition.equivalence,
          Reglage.ouverture,
          Reglage.vitesse,
        ),
        ModeReflex.manuelIsoAuto,
      );
      expect(
        modeReflex(ModeExposition.equivalence, Reglage.iso, Reglage.ouverture),
        ModeReflex.prioriteOuverture,
      );
    });

    test('Équivalence sans modification : null', () {
      expect(modeReflex(ModeExposition.equivalence, null, Reglage.iso), isNull);
    });

    test('Libre : manuel', () {
      expect(
        modeReflex(ModeExposition.libre, null, Reglage.iso),
        ModeReflex.manuel,
      );
      expect(
        modeReflex(ModeExposition.libre, Reglage.vitesse, Reglage.iso),
        ModeReflex.manuel,
      );
    });

    test('Équivalence, modifié = verrouillé : ArgumentError', () {
      expect(
        () => modeReflex(ModeExposition.equivalence, Reglage.iso, Reglage.iso),
        throwsArgumentError,
      );
    });
  });

  group('Valeurs exactes', () {
    test('T31 : nombreOuvertureExact = 2^((index + 3) / 6)', () {
      expect(nombreOuvertureExact(0), closeTo(1.414, 0.001)); // 2^0,5
      expect(nombreOuvertureExact(12), closeTo(5.657, 0.001)); // 2^2,5
      expect(nombreOuvertureExact(15), closeTo(8, 0.001)); // 2^3
      expect(nombreOuvertureExact(24), closeTo(22.627, 0.001)); // 2^4,5
    });

    test('3 crans d\'ouverture = facteur √2', () {
      expect(
        nombreOuvertureExact(18) / nombreOuvertureExact(15),
        closeTo(math.sqrt2, 1e-9),
      );
    });

    test(
      'les valeurs nominales restent proches des valeurs exactes (< 4 %)',
      () {
        for (var i = 0; i < ouvertures.length; i++) {
          final exact = nombreOuvertureExact(i);
          expect(
            (ouvertures[i] - exact).abs() / exact,
            lessThan(0.04),
            reason: 'index $i',
          );
        }
      },
    );

    test('T32 : dureeExacteS = 2^((index − 36) / 3)', () {
      expect(dureeExacteS(0), closeTo(1 / 4096, 1e-9)); // 2^−12
      expect(dureeExacteS(15), closeTo(1 / 128, 1e-9)); // 2^−7
      expect(dureeExacteS(36), closeTo(1, 1e-9));
      expect(dureeExacteS(45), closeTo(8, 1e-9));
      expect(dureeExacteS(51), closeTo(32, 1e-9));
    });

    test('index hors table : RangeError', () {
      expect(() => nombreOuvertureExact(-1), throwsRangeError);
      expect(() => nombreOuvertureExact(25), throwsRangeError);
      expect(() => dureeExacteS(-1), throwsRangeError);
      expect(() => dureeExacteS(52), throwsRangeError);
    });
  });

  group('Compléments du contrôle croisé', () {
    test('arrondiPourPasUnIL : Équivalence, exposition conservée', () {
      final r = arrondiPourPasUnIL(
        e(16, 13, 0),
        ModeExposition.equivalence,
        Reglage.ouverture,
        Reglage.iso,
      );
      expect(r, e(15, 12, 0));
      expect(r.ecartEnTiers(e(16, 13, 0)), 0);
    });

    test('arrondiPourPasUnIL : index restant hors IL entier', () {
      // Ouverture 17 → 18 (d = +1), vitesse verrouillée : ISO 1 → 2 ;
      // puis arrondi de (18, 13, 2) → (18, 12, 3). Écart : −1 − 1 + 2 = 0.
      final r = arrondiPourPasUnIL(
        e(17, 13, 1),
        ModeExposition.equivalence,
        Reglage.ouverture,
        Reglage.vitesse,
      );
      expect(r, e(18, 12, 3));
      expect(r.ecartEnTiers(e(17, 13, 1)), 0);
    });

    test('arrondiPourPasUnIL : butée, mode Libre, cas dégénérés', () {
      // Ouverture 23 → 24, la vitesse devrait passer à 52 : butée.
      expect(
        arrondiPourPasUnIL(
          e(23, 51, 0),
          ModeExposition.equivalence,
          Reglage.ouverture,
          Reglage.iso,
        ),
        e(24, 51, 0),
      );
      expect(
        arrondiPourPasUnIL(
          e(16, 13, 1),
          ModeExposition.libre,
          Reglage.ouverture,
          Reglage.iso,
        ),
        e(15, 12, 0),
      );
      expect(
        arrondiPourPasUnIL(
          e(16, 13, 1),
          ModeExposition.equivalence,
          null,
          Reglage.iso,
        ),
        e(15, 12, 0),
      );
      expect(
        arrondiPourPasUnIL(
          e(16, 13, 1),
          ModeExposition.equivalence,
          Reglage.iso,
          Reglage.iso,
        ),
        e(15, 12, 0),
      );
    });

    test('arrondiPourPasUnIL : mode Libre, écart de la jauge gardé (E7)', () {
      // Exposition f/9 (16), référence 17 : écart +1 tiers. La référence va
      // à f/11 (18), l'exposition aussi : écart 0, et non +1 IL avec f/8.
      const reference = Exposition(17, 15, 0);
      final referenceArrondie = reference.arrondiAuILEntier();
      expect(referenceArrondie, e(18, 15, 0));
      final r = arrondiPourPasUnIL(
        e(16, 15, 0),
        ModeExposition.libre,
        null,
        Reglage.iso,
        reference: reference,
      );
      expect(r, e(18, 15, 0));
      expect(r.ecartEnTiers(referenceArrondie), 0);
      // Référence en IL entier : arrondi habituel.
      expect(
        arrondiPourPasUnIL(
          e(16, 15, 0),
          ModeExposition.libre,
          null,
          Reglage.iso,
          reference: e(15, 15, 0),
        ),
        e(15, 15, 0),
      );
    });

    test('mode Libre : l\'écart de la jauge bouge de 1/3 d\'IL au plus', () {
      for (var o = 0; o < ouvertures.length; o++) {
        for (final v in [13, 14, 15]) {
          for (final i in [0, 1, 2]) {
            for (var ro = 0; ro < ouvertures.length; ro++) {
              for (final rv in [14, 16]) {
                final expo = e(o, v, i);
                final reference = e(ro, rv, 1);
                final r = arrondiPourPasUnIL(
                  expo,
                  ModeExposition.libre,
                  null,
                  Reglage.iso,
                  reference: reference,
                );
                final ecart = r.ecartEnTiers(reference.arrondiAuILEntier());
                final avant = expo.ecartEnTiers(reference);
                if ((ecart - avant).abs() > 1) {
                  fail('$expo / $reference : $avant → $ecart');
                }
              }
            }
          }
        }
      }
    });

    test('reglageCompensantFiltreNd', () {
      expect(reglageCompensantFiltreNd(Reglage.iso), Reglage.vitesse);
      expect(reglageCompensantFiltreNd(Reglage.ouverture), Reglage.vitesse);
      expect(reglageCompensantFiltreNd(Reglage.vitesse), Reglage.ouverture);
      // Fiche 9 : ISO verrouillé, ND1000 → 8 s.
      expect(
        compenserFiltreNd(
          e(18, 15, 0),
          30,
          reglageCompensantFiltreNd(Reglage.iso),
        ),
        e(18, 45, 0, 30),
      );
    });

    test('compenserFiltreNd : écart nul pour toute compensation réussie', () {
      const depart = Exposition(12, 20, 9, 6);
      for (final compense in Reglage.values) {
        for (var nd = 0; nd <= filtreNdMaxTiers; nd++) {
          final r = compenserFiltreNd(depart, nd, compense);
          if (r == null) continue;
          expect(r.estValide, isTrue);
          expect(r.filtreNd, nd);
          expect(r.ecartEnTiers(depart), 0);
        }
      }
    });

    test('poses en secondes : libellé court et message', () {
      expect(libelleVitesse(31, court: true), '0,3');
      expect(libelleVitesse(45), '8${ins}s');
      // Architecture (T9) : ISO 3 200 → 100 (−5 IL), 1/125 → 1/4 (+5 IL).
      expect(
        messageCompensation(e(15, 15, 15), e(15, 30, 0), modifie: Reglage.iso),
        'ISO${ins}3${fine}200 → ISO${ins}100$ins: ${moins}5${ins}IL · donc '
        '1/125 → 1/4$ins: +5${ins}IL',
      );
      // Dès 0,3 s, le message ajoute l'unité.
      expect(
        messageCompensation(e(15, 30, 0), e(15, 31, 0)),
        '1/4 → 0,3${ins}s$ins: +1/3${ins}IL',
      );
    });
  });

  // Non-régression : tests de l'ancien calculateur, portés tels quels
  // (renommages et vitesses sans unité mis à part).
  group('Non-régression', () {
    int o(double f) => ouvertures.indexOf(f);
    int v(String libelle) => vitesses.indexOf(libelle);
    int s(int iso) => isos.indexOf(iso);
    Exposition expo(double f, String vitesse, int iso) =>
        Exposition(o(f), v(vitesse), s(iso));

    group('tables', () {
      test('commencent et finissent sur un IL entier', () {
        for (final r in Reglage.values) {
          expect(r.indexMax % 3, 0, reason: '$r');
        }
        expect(
          [for (var i = 0; i < ouvertures.length; i += 3) ouvertures[i]],
          [1.4, 2, 2.8, 4, 5.6, 8, 11, 16, 22],
        );
        expect(
          [for (var i = 0; i < vitesses.length; i += 3) vitesses[i]],
          [
            '1/4000', '1/2000', '1/1000', '1/500', '1/250', '1/125', //
            '1/60', '1/30', '1/15', '1/8', '1/4', '0,5', '1', '2', '4', '8',
            '15', '30',
          ],
        );
        expect(
          [for (var i = 0; i < isos.length; i += 3) isos[i]],
          [100, 200, 400, 800, 1600, 3200, 6400, 12800, 25600],
        );
      });

      test('valeurs croissantes, sans doublon', () {
        for (var i = 1; i < ouvertures.length; i++) {
          expect(ouvertures[i], greaterThan(ouvertures[i - 1]));
        }
        for (var i = 1; i < vitesses.length; i++) {
          expect(dureeExacteS(i), greaterThan(dureeExacteS(i - 1)));
        }
        expect(vitesses.toSet(), hasLength(vitesses.length));
        for (var i = 1; i < isos.length; i++) {
          expect(isos[i], greaterThan(isos[i - 1]));
        }
      });

      test('réglage de départ : f/8, 1/125, ISO 100', () {
        expect(expositionDeDepart, expo(8, '1/125', 100));
        expect(expositionDeDepart.estValide, isTrue);
      });
    });

    group('compenser (mode Équivalence)', () {
      final depart = expo(8, '1/250', 100);

      test('f/8 → f/11, ISO verrouillé : 1/250 → 1/125', () {
        expect(
          compenser(depart, Reglage.ouverture, o(11), Reglage.iso),
          expo(11, '1/125', 100),
        );
      });

      test('f/8 → f/11, vitesse verrouillée : ISO 100 → 200', () {
        expect(
          compenser(depart, Reglage.ouverture, o(11), Reglage.vitesse),
          expo(11, '1/250', 200),
        );
      });

      test('pas en tiers : f/8 → f/9 donne 1/250 → 1/200', () {
        expect(
          compenser(depart, Reglage.ouverture, o(9), Reglage.iso),
          expo(9, '1/200', 100),
        );
      });

      test(
        'vitesse plus lente compensée par l\'ISO, ouverture verrouillée',
        () {
          expect(
            compenser(
              expo(8, '1/250', 400),
              Reglage.vitesse,
              v('1/60'),
              Reglage.ouverture,
            ),
            expo(8, '1/60', 100),
          );
        },
      );

      test('ISO plus haut compensé par la vitesse', () {
        expect(
          compenser(depart, Reglage.iso, s(400), Reglage.ouverture),
          expo(8, '1/1000', 400),
        );
      });

      test('l\'exposition est conservée', () {
        final r = compenser(depart, Reglage.ouverture, o(4), Reglage.iso)!;
        expect(r.ecartEnTiers(depart), 0);
      });

      test('butée : compensation impossible → null', () {
        // Ouvrir de 1 IL demanderait ISO 50.
        expect(
          compenser(depart, Reglage.ouverture, o(5.6), Reglage.vitesse),
          isNull,
        );
        // Fermer à f/22 demande 1/30 : possible…
        expect(
          compenser(depart, Reglage.ouverture, o(22), Reglage.iso),
          expo(22, '1/30', 100),
        );
        // … mais 1/4000 → 1/8000 n'existe pas.
        expect(
          compenser(
            expo(8, '1/4000', 100),
            Reglage.ouverture,
            o(5.6),
            Reglage.iso,
          ),
          isNull,
        );
      });

      test('index hors table : ArgumentError', () {
        expect(
          () => compenser(depart, Reglage.ouverture, -1, Reglage.iso),
          throwsArgumentError,
        );
        expect(
          () => compenser(
            depart,
            Reglage.ouverture,
            ouvertures.length,
            Reglage.iso,
          ),
          throwsArgumentError,
        );
      });

      test('réglage modifié verrouillé : erreur', () {
        expect(
          () => compenser(depart, Reglage.iso, s(200), Reglage.iso),
          throwsArgumentError,
        );
      });
    });

    group('ecartEnTiers (mode Libre)', () {
      final reference = expo(8, '1/125', 100);

      test('nul pour la même exposition par un autre réglage', () {
        expect(expo(5.6, '1/250', 100).ecartEnTiers(reference), 0);
        expect(reference.ecartEnTiers(reference), 0);
      });

      test('positif : surexposée', () {
        expect(expo(5.6, '1/125', 100).ecartEnTiers(reference), 3);
        expect(expo(8, '1/100', 125).ecartEnTiers(reference), 2);
      });

      test('négatif : sous-exposée', () {
        expect(expo(9, '1/125', 100).ecartEnTiers(reference), -1);
        expect(expo(11, '1/250', 100).ecartEnTiers(reference), -6);
      });
    });

    group('arrondiAuILEntier', () {
      test('IL entiers inchangés', () {
        final x = expo(8, '1/125', 100);
        expect(x.arrondiAuILEntier(), x);
      });

      test('un seul réglage en tiers : IL entier le plus proche', () {
        expect(
          expo(9, '1/125', 100).arrondiAuILEntier(),
          expo(8, '1/125', 100),
        );
        expect(
          expo(10, '1/125', 100).arrondiAuILEntier(),
          expo(11, '1/125', 100),
        );
      });

      test('deux réglages compensés au tiers : exposition conservée', () {
        final x = expo(9, '1/200', 100);
        final a = x.arrondiAuILEntier();
        expect(a, expo(8, '1/250', 100));
        expect(a.ecartEnTiers(x), 0);
      });

      test('trois réglages en tiers : exposition conservée', () {
        // f/9, 1/160, ISO 160 : même exposition que f/8, 1/250, ISO 200.
        // Arrondir chacun au plus proche donnerait +1 IL.
        final x = expo(9, '1/160', 160);
        expect(x.ecartEnTiers(expo(8, '1/250', 200)), 0);
        final a = x.arrondiAuILEntier();
        expect(a.ecartEnTiers(x), 0);
        expect(a.estValide, isTrue);
        for (final r in Reglage.values) {
          expect(a.indexDe(r) % 3, 0);
        }
      });

      test('bords de table : (23, 50, 1) → (24, 51, 0), écart −1 tiers', () {
        final x = Exposition(
          Reglage.ouverture.indexMax - 1,
          Reglage.vitesse.indexMax - 1,
          1,
        );
        final a = x.arrondiAuILEntier();
        expect(a.estValide, isTrue);
        expect(
          a,
          Exposition(Reglage.ouverture.indexMax, Reglage.vitesse.indexMax, 0),
        );
        expect(a.ecartEnTiers(x), -1);
      });
    });

    group('modeReflex', () {
      ModeReflex? mode(
        Reglage verrouille,
        Reglage? modifie, {
        bool libre = false,
      }) => modeReflex(
        libre ? ModeExposition.libre : ModeExposition.equivalence,
        modifie,
        verrouille,
      );

      test('ISO verrouillé + ouverture modifiée : priorité ouverture', () {
        expect(
          mode(Reglage.iso, Reglage.ouverture),
          ModeReflex.prioriteOuverture,
        );
      });

      test('ISO verrouillé + vitesse modifiée : priorité vitesse', () {
        expect(mode(Reglage.iso, Reglage.vitesse), ModeReflex.prioriteVitesse);
      });

      test('ouverture ou vitesse verrouillée, l\'autre modifiée : '
          'M + ISO auto', () {
        expect(
          mode(Reglage.ouverture, Reglage.vitesse),
          ModeReflex.manuelIsoAuto,
        );
        expect(
          mode(Reglage.vitesse, Reglage.ouverture),
          ModeReflex.manuelIsoAuto,
        );
      });

      test('ISO modifié : le boîtier choisit le réglage non verrouillé', () {
        expect(
          mode(Reglage.ouverture, Reglage.iso),
          ModeReflex.prioriteOuverture,
        );
        expect(mode(Reglage.vitesse, Reglage.iso), ModeReflex.prioriteVitesse);
      });

      test('mode Libre : M', () {
        expect(mode(Reglage.iso, null, libre: true), ModeReflex.manuel);
        expect(
          mode(Reglage.iso, Reglage.ouverture, libre: true),
          ModeReflex.manuel,
        );
      });

      test('aucun réglage modifié : null', () {
        expect(mode(Reglage.iso, null), isNull);
      });
    });

    group('intensités des effets de la vignette', () {
      test('flou : 1 à f/1.4, 0 à f/22, décroissant', () {
        expect(intensiteFlouVignette(o(1.4)), 1);
        expect(intensiteFlouVignette(o(22)), 0);
        expect(
          intensiteFlouVignette(o(4)),
          greaterThan(intensiteFlouVignette(o(8))),
        );
      });

      test('traînée : 0 jusqu\'à 1/500, 1 à partir de 0,5 s', () {
        expect(intensiteFileVignette(v('1/4000')), 0);
        expect(intensiteFileVignette(v('1/500')), 0);
        expect(intensiteFileVignette(v('1/400')), greaterThan(0));
        expect(intensiteFileVignette(v('1/125')), inExclusiveRange(0, 1));
        expect(intensiteFileVignette(v('0,4')), lessThan(1));
        expect(intensiteFileVignette(v('0,5')), 1);
        expect(intensiteFileVignette(v('30')), 1);
      });

      test('grain : 0 à ISO 100, 1 à ISO 25 600', () {
        expect(intensiteGrainVignette(s(100)), 0);
        expect(intensiteGrainVignette(s(25600)), 1);
        expect(intensiteGrainVignette(s(1600)), 0.5);
      });

      test('index hors table : RangeError', () {
        expect(() => intensiteFlouVignette(-1), throwsRangeError);
        expect(() => intensiteFileVignette(52), throwsRangeError);
        expect(() => intensiteGrainVignette(25), throwsRangeError);
      });
    });
  });
}
