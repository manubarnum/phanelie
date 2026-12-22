import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/balance_blancs.dart';
import 'package:phanelie/calcul/raw.dart'
    show lineaireVersSrgb, srgbVersLineaire;

// Les valeurs de couleur supposent la formule de Kim et al., le plancher
// à 0,01 et exposantTeinte = 0,5.

void attendreRvb(Rvb c, double r, double g, double b, double tolerance) {
  expect(c.r, closeTo(r, tolerance), reason: 'rouge');
  expect(c.g, closeTo(g, tolerance), reason: 'vert');
  expect(c.b, closeTo(b, tolerance), reason: 'bleu');
}

/// Image RGBA uniforme.
List<int> imageUniforme(int largeur, int hauteur, int r, int g, int b) => [
  for (var i = 0; i < largeur * hauteur; i++) ...[r, g, b, 255],
];

void main() {
  group('mireds et kelvins', () {
    test('kelvins → mireds (10⁶ / K)', () {
      expect(kelvinVersMired(5500), closeTo(181.82, 0.01));
      expect(kelvinVersMired(3200), closeTo(312.5, 0.01));
      expect(kelvinVersMired(1900), closeTo(526.32, 0.01));
      expect(kelvinVersMired(10000), closeTo(100, 0.01));
    });

    test('aller-retour sur les 7 préréglages', () {
      for (final p in PrereglageLumiere.values) {
        expect(
          miredVersKelvin(kelvinVersMired(p.kelvin)),
          closeTo(p.kelvin, 1e-9),
        );
      }
    });

    test('milieu du curseur en mireds ≈ 3 193 K (et non 5 950 K)', () {
      final milieu = (kelvinVersMired(1900) + kelvinVersMired(10000)) / 2;
      expect(milieu, closeTo(313.16, 0.01));
      expect(miredVersKelvin(milieu), closeTo(3193, 1));
    });

    test('valeurs invalides → ArgumentError', () {
      expect(() => kelvinVersMired(0), throwsArgumentError);
      expect(() => kelvinVersMired(-100), throwsArgumentError);
      expect(() => kelvinVersMired(double.nan), throwsArgumentError);
      expect(() => miredVersKelvin(0), throwsArgumentError);
      expect(() => miredVersKelvin(double.infinity), throwsArgumentError);
    });
  });

  group('couleurDeLumiere', () {
    test('5 500 K', () {
      attendreRvb(couleurDeLumiere(5500), 1.143, 0.971, 0.863, 0.005);
    });

    test('3 200 K', () {
      attendreRvb(couleurDeLumiere(3200), 1.677, 0.867, 0.326, 0.005);
    });

    test('6 500 K', () {
      attendreRvb(couleurDeLumiere(6500), 1.043, 0.984, 1.035, 0.005);
    });

    test('10 000 K', () {
      attendreRvb(couleurDeLumiere(10000), 0.873, 0.995, 1.430, 0.005);
    });

    test('1 900 K : bleu brut négatif ramené au plancher', () {
      final c = couleurDeLumiere(1900);
      attendreRvb(c, 2.643, 0.613, 0.01, 0.005);
      expect(c.b, plancherCanal);
    });

    test('contre la loi de Planck, à 1 % près (référence indépendante)', () {
      // RVB linéaire (sRGB), luminance 1 : intégration directe de la loi de
      // Planck avec l'observateur CIE 1931 (revue finale, § 3). Le bleu à
      // 1 900 K, négatif en sRGB, est ramené au plancher.
      const planck = [
        (1900.0, 2.639, 0.614, 0.010),
        (3200.0, 1.680, 0.866, 0.326),
        (5500.0, 1.144, 0.971, 0.862),
        (10000.0, 0.872, 0.995, 1.430),
      ];
      for (final (k, r, g, b) in planck) {
        final c = couleurDeLumiere(k);
        // 1 %, ou une demi-unité du dernier chiffre donné.
        double tol(double v) => max(0.01 * v, 0.0005);
        expect(c.r, closeTo(r, tol(r)), reason: '$k K, rouge');
        expect(c.g, closeTo(g, tol(g)), reason: '$k K, vert');
        expect(c.b, closeTo(b, tol(b)), reason: '$k K, bleu');
      }
    });

    test('luminance ≈ 1', () {
      for (final k in [3200.0, 5500.0, 10000.0]) {
        expect(luminance(couleurDeLumiere(k)), closeTo(1, 0.001));
      }
    });

    test('continuité aux raccords (4 000 K et 2 222 K)', () {
      for (final (a, b) in [(3999.0, 4001.0), (2221.0, 2223.0)]) {
        final ca = couleurDeLumiere(a);
        final cb = couleurDeLumiere(b);
        expect((ca.r - cb.r).abs(), lessThan(0.01));
        expect((ca.g - cb.g).abs(), lessThan(0.01));
        expect((ca.b - cb.b).abs(), lessThan(0.01));
      }
    });

    test('le rapport r/b décroît quand la température monte', () {
      var precedent = double.infinity;
      for (var k = 1900.0; k <= 10000; k += 100) {
        final c = couleurDeLumiere(k);
        expect(c.r / c.b, lessThan(precedent), reason: '$k K');
        precedent = c.r / c.b;
      }
    });

    test('canaux toujours ≥ plancher', () {
      for (var k = 1900.0; k <= 10000; k += 50) {
        final c = couleurDeLumiere(k);
        expect(c.r, greaterThanOrEqualTo(plancherCanal));
        expect(c.g, greaterThanOrEqualTo(plancherCanal));
        expect(c.b, greaterThanOrEqualTo(plancherCanal));
      }
    });

    test('hors bornes → ArgumentError', () {
      expect(() => couleurDeLumiere(1899), throwsArgumentError);
      expect(() => couleurDeLumiere(10001), throwsArgumentError);
      expect(() => couleurDeLumiere(double.nan), throwsArgumentError);
    });
  });

  group('coefficients', () {
    test('scène = réglage → (1, 1, 1)', () {
      for (final k in [1900.0, 5500.0, 10000.0]) {
        attendreRvb(coefficients(k, k, 0), 1, 1, 1, 1e-9);
      }
    });

    test('réglage ampoule en plein soleil : la photo bleuit', () {
      // Rapports (0,6816 ; 1,1206 ; 2,6473), luminance 1,1375.
      final c = coefficients(5500, 3200, 0);
      attendreRvb(c, 0.599, 0.985, 2.327, 0.01);
      expect(c.b, greaterThan(c.r));
    });

    test('réglage soleil sous une ampoule : la photo vire à l\'orange', () {
      // Rapports (1,4670 ; 0,8924 ; 0,3777), luminance 0,9774.
      final c = coefficients(3200, 5500, 0);
      attendreRvb(c, 1.501, 0.913, 0.386, 0.01);
      expect(c.r, greaterThan(c.b));
    });

    test('luminance des coefficients = 1 (tout couple, toute teinte)', () {
      for (final scene in PrereglageLumiere.values) {
        for (final reglage in PrereglageLumiere.values) {
          for (final teinte in [-1.0, -0.3, 0.0, 0.5, 1.0]) {
            final c = coefficients(scene.kelvin, reglage.kelvin, teinte);
            expect(luminance(c), closeTo(1, 1e-9));
          }
        }
      }
    });

    test('teinte +1 : magenta (vert × 0,7071, luminance 0,7905)', () {
      attendreRvb(coefficients(5500, 5500, 1), 1.265, 0.894, 1.265, 0.005);
    });

    test('teinte −1 : vert (vert × 1,4142, luminance 1,2962)', () {
      attendreRvb(coefficients(5500, 5500, -1), 0.771, 1.091, 0.771, 0.005);
    });

    test('teinte ou température hors bornes → ArgumentError', () {
      expect(() => coefficients(5500, 5500, 1.5), throwsArgumentError);
      expect(() => coefficients(5500, 5500, -1.01), throwsArgumentError);
      expect(() => coefficients(5500, 5500, double.nan), throwsArgumentError);
      expect(() => coefficients(1000, 5500, 0), throwsArgumentError);
      expect(() => coefficients(5500, 12000, 0), throwsArgumentError);
    });

    test(
      'réglage bougie (bleu au plancher) en plein soleil : fini, très bleu',
      () {
        // Rapports (0,4325 ; 1,5855 ; 86,26), luminance 7,4537.
        final c = coefficients(5500, 1900, 0);
        expect(c.r, closeTo(0.058, 0.005));
        expect(c.g, closeTo(0.213, 0.005));
        expect(c.b, closeTo(11.57, 0.05));
        expect(c.b.isFinite, isTrue);
        expect(luminance(c), closeTo(1, 1e-9));
      },
    );
  });

  group('matriceCouleur', () {
    test('20 valeurs, diagonale = coefficients, alpha inchangé', () {
      expect(matriceCouleur((r: 2, g: 1, b: 0.5)), <double>[
        2, 0, 0, 0, 0, //
        0, 1, 0, 0, 0, //
        0, 0, 0.5, 0, 0, //
        0, 0, 0, 1, 0, //
      ]);
    });
  });

  group('Défi', () {
    test('écart d\'une manche en mireds', () {
      expect(ecartDefiMired(5500, 3200), closeTo(130.68, 0.01));
      expect(ecartDefiMired(4000, 3200), closeTo(62.5, 0.01));
      expect(ecartDefiMired(6500, 7500), closeTo(20.51, 0.01));
      expect(ecartDefiMired(5500, 5500), 0);
      expect(ecartDefiMired(1900, 10000), closeTo(426.32, 0.01));
    });

    test('symétrie', () {
      expect(
        ecartDefiMired(3200, 5500),
        closeTo(ecartDefiMired(5500, 3200), 1e-9),
      );
    });

    test('score = moyenne des écarts (640,01 / 5)', () {
      final score = scoreDefi([
        ecartDefiMired(5500, 3200),
        ecartDefiMired(4000, 3200),
        ecartDefiMired(6500, 7500),
        ecartDefiMired(5500, 5500),
        ecartDefiMired(1900, 10000),
      ]);
      expect(score, closeTo(128.00, 0.01));
      expect(score.round(), 128);
    });

    test('score d\'une seule manche, score vide', () {
      expect(scoreDefi([42]), 42);
      expect(() => scoreDefi([]), throwsArgumentError);
    });
  });

  group('Pipette', () {
    test('zone grise → (1, 1, 1)', () {
      attendreRvb(coefficientsPipette(0.5, 0.5, 0.5), 1, 1, 1, 1e-9);
    });

    test('zone à dominante → neutralisée, luminance conservée', () {
      // Y = 0,12756 + 0,3576 + 0,02888 = 0,51404.
      final c = coefficientsPipette(0.6, 0.5, 0.4);
      attendreRvb(c, 0.857, 1.028, 1.285, 0.001);
      expect(0.6 * c.r, closeTo(0.51404, 1e-9));
      expect(0.5 * c.g, closeTo(0.51404, 1e-9));
      expect(0.4 * c.b, closeTo(0.51404, 1e-9));
    });

    test('canal nul, négatif ou non fini → ArgumentError', () {
      expect(() => coefficientsPipette(0, 0.5, 0.5), throwsArgumentError);
      expect(() => coefficientsPipette(0.5, -0.1, 0.5), throwsArgumentError);
      expect(
        () => coefficientsPipette(0.5, 0.5, double.nan),
        throwsArgumentError,
      );
    });

    test('moyenne de zone : image uniforme, coin puis centre', () {
      final image = imageUniforme(8, 8, 128, 64, 32);
      attendreRvb(moyenneZone(image, 8, 8, 0, 0), 0.502, 0.251, 0.125, 0.001);
      attendreRvb(moyenneZone(image, 8, 8, 4, 4), 0.502, 0.251, 0.125, 0.001);
    });

    test('moyenne de zone : seuls les pixels existants comptent', () {
      // 3 × 3 noir, sauf le pixel (0, 0) rouge pur.
      final image = imageUniforme(3, 3, 0, 0, 0);
      image[0] = 255;
      // Coin : fenêtre 3 × 3 réduite à 4 pixels → 1/4.
      expect(moyenneZone(image, 3, 3, 0, 0, cote: 3).r, closeTo(0.25, 1e-9));
      // Centre : 9 pixels → 1/9.
      expect(moyenneZone(image, 3, 3, 1, 1, cote: 3).r, closeTo(1 / 9, 1e-9));
      // Coin opposé : le pixel rouge est hors fenêtre.
      expect(moyenneZone(image, 3, 3, 2, 2, cote: 3).r, 0);
    });

    test('zone hors image ou arguments incohérents → ArgumentError', () {
      final image = imageUniforme(8, 8, 128, 64, 32);
      expect(() => moyenneZone(image, 8, 8, -1, 0), throwsArgumentError);
      expect(() => moyenneZone(image, 8, 8, 8, 0), throwsArgumentError);
      expect(() => moyenneZone(image, 8, 8, 0, 8), throwsArgumentError);
      expect(() => moyenneZone(image, 8, 4, 0, 0), throwsArgumentError);
      expect(
        () => moyenneZone(image, 8, 8, 0, 0, cote: 4),
        throwsArgumentError,
      );
    });

    test('température estimée : gris sous 3 200 K, réglage 5 500 K', () {
      final dominante = coefficients(3200, 5500, 0);
      final m = coefficientsPipette(
        0.5 * dominante.r,
        0.5 * dominante.g,
        0.5 * dominante.b,
      );
      expect(temperatureEstimeeK(m, reglageK: 5500), closeTo(3200, 50));
    });

    test('température estimée : coefficients neutres → réglage', () {
      expect(temperatureEstimeeK((r: 1, g: 1, b: 1)), closeTo(5500, 50));
      expect(
        temperatureEstimeeK((r: 1, g: 1, b: 1), reglageK: 3200),
        closeTo(3200, 50),
      );
    });

    test('température estimée : scène plus froide que le réglage', () {
      final dominante = coefficients(7500, 5500, 0);
      final m = coefficientsPipette(
        0.4 * dominante.r,
        0.4 * dominante.g,
        0.4 * dominante.b,
      );
      expect(temperatureEstimeeK(m), closeTo(7500, 50));
    });

    test('température estimée : bornée, sans exception', () {
      expect(temperatureEstimeeK((r: 0.001, g: 1, b: 100)), kelvinMin);
      expect(temperatureEstimeeK((r: 100, g: 1, b: 0.001)), kelvinMax);
    });

    test('température estimée : arguments invalides → ArgumentError', () {
      expect(
        () => temperatureEstimeeK((r: 0, g: 1, b: 1)),
        throwsArgumentError,
      );
      expect(
        () => temperatureEstimeeK((r: 1, g: 1, b: -1)),
        throwsArgumentError,
      );
      expect(
        () => temperatureEstimeeK((r: 1, g: 1, b: 1), reglageK: 500),
        throwsArgumentError,
      );
    });
  });

  group('préréglages', () {
    test('7 valeurs, kelvins des documents, dans les bornes', () {
      expect(PrereglageLumiere.values.length, 7);
      expect(PrereglageLumiere.values.map((p) => p.kelvin).toList(), <double>[
        1900,
        3200,
        4000,
        5500,
        5500,
        6500,
        7500,
      ]);
      for (final p in PrereglageLumiere.values) {
        expect(p.kelvin, inInclusiveRange(kelvinMin, kelvinMax));
        expect(p.nom, isNotEmpty);
      }
    });

    test('soleil et flash : même température, préréglages distincts', () {
      expect(PrereglageLumiere.soleil.kelvin, PrereglageLumiere.flash.kelvin);
      expect(PrereglageLumiere.soleil, isNot(PrereglageLumiere.flash));
    });

    test('trois modes', () {
      expect(ModeBalanceBlancs.values, [
        ModeBalanceBlancs.decouverte,
        ModeBalanceBlancs.defi,
        ModeBalanceBlancs.pipette,
      ]);
    });
  });

  group('dominante et niveau du Défi', () {
    test('réglage ampoule en plein soleil : bleue ; l\'inverse : orange', () {
      expect(dominante(5500, 3200), Dominante.bleue);
      expect(dominante(3200, 5500), Dominante.orange);
      expect(dominante(5500, 5500), Dominante.neutre);
    });

    test('neutre sous 10 mireds d\'écart', () {
      // 5 500 K = 181,8 mireds ; 5 800 K = 172,4 (9,4) ; 5 900 K = 169,5 (12,3)
      expect(dominante(5500, 5800), Dominante.neutre);
      expect(dominante(5500, 5900), Dominante.orange);
    });

    test('niveaux : seuils 5, 10 et 20 mireds', () {
      expect(niveauDefi(4.9), NiveauDefi.excellent);
      expect(niveauDefi(5), NiveauDefi.tresBien);
      expect(niveauDefi(10), NiveauDefi.bien);
      expect(niveauDefi(20), NiveauDefi.aTravailler);
      expect(manchesDefi, 5);
    });
  });

  group('teinte des lumières', () {
    test('seul le néon a une teinte', () {
      for (final p in PrereglageLumiere.values) {
        expect(
          teinteDeLumiere(p),
          p == PrereglageLumiere.neon ? teinteNeon : 0,
        );
      }
    });

    test('teinte appliquée : réglage moins scène, bornée', () {
      expect(teinteAppliquee(0.5, 0.5), 0);
      expect(teinteAppliquee(0.5, 0), -0.5);
      expect(teinteAppliquee(0.5, -1), -1);
      expect(teinteAppliquee(0, 1), 1);
    });
  });

  group('curseur de température', () {
    test('bornes et milieu', () {
      expect(kelvinDeIndex(0), kelvinMin);
      expect(kelvinDeIndex(pasTemperature), kelvinMax);
      // Milieu en mireds ≈ 3 193 K, arrondi à 50 K.
      expect(kelvinDeIndex(pasTemperature ~/ 2), 3200);
    });

    test('croissant, arrondi à 50 K', () {
      for (var i = 0; i < pasTemperature; i++) {
        expect(kelvinDeIndex(i + 1), greaterThanOrEqualTo(kelvinDeIndex(i)));
        expect(kelvinDeIndex(i) % 50, 0);
      }
    });

    test('index d’un préréglage', () {
      for (final p in PrereglageLumiere.values) {
        expect(
          (kelvinDeIndex(indexDeKelvin(p.kelvin)) - p.kelvin).abs(),
          lessThan(250),
        );
      }
      expect(indexDeKelvin(kelvinMin), 0);
      expect(indexDeKelvin(kelvinMax), pasTemperature);
    });

    test('cran voisin : toujours un changement, null en bout de course', () {
      expect(kelvinVoisin(kelvinMin, -1), isNull);
      expect(kelvinVoisin(kelvinMax, 1), isNull);
      var k = kelvinMin;
      var n = 0;
      while (true) {
        final suivant = kelvinVoisin(k, 1);
        if (suivant == null) break;
        expect(suivant, greaterThan(k));
        k = suivant;
        n++;
      }
      expect(k, kelvinMax);
      expect(n, lessThanOrEqualTo(pasTemperature));
      expect(kelvinVoisin(5500, -1), lessThan(5500));
      expect(kelvinVoisin(3200, 1), greaterThan(3200));
    });

    test('réglage de l’appareil : sans bougie, à partir de 2 500 K '
        '(décision 22)', () {
      expect(prereglagesAppareil, hasLength(6));
      expect(prereglagesAppareil, isNot(contains(PrereglageLumiere.bougie)));
      expect(kelvinDeIndex(indexReglageMin), reglageMinK);
      expect(reglageMinK, 2500);
      expect(kelvinVoisin(reglageMinK, -1, minK: reglageMinK), isNull);
      expect(kelvinVoisin(2550, -1, minK: reglageMinK), 2500);
      // Sans borne (outil RAW), le curseur descend encore.
      expect(kelvinVoisin(reglageMinK, -1), lessThan(reglageMinK));
    });

    test('cran voisin : aucun cran sauté (E8)', () {
      expect(kelvinVoisin(5500, 1), 5550);
      expect(kelvinVoisin(5500, -1), 5400);
      expect(kelvinVoisin(7500, 1), 7600);
      // Chaque cran du curseur est atteint par « + ».
      final crans = {
        for (var i = 0; i <= pasTemperature; i++) kelvinDeIndex(i),
      }.toList()..sort();
      for (var i = 0; i + 1 < crans.length; i++) {
        expect(kelvinVoisin(crans[i], 1), crans[i + 1]);
        expect(kelvinVoisin(crans[i + 1], -1), crans[i]);
      }
    });
  });

  group('Défi : lumière cachée', () {
    test('dans la plage, arrondie, loin du départ', () {
      final hasard = Random(7);
      for (var i = 0; i < 500; i++) {
        final k = lumiereCachee(hasard);
        expect(k, inInclusiveRange(defiMinK, defiMaxK));
        expect(k % 50, 0);
        expect(
          ecartDefiMired(k, departDefi),
          greaterThanOrEqualTo(ecartMinDefi),
        );
      }
    });

    test('1 000 tirages : sur un cran, une lumière froide sur trois (E7)', () {
      final hasard = Random(11);
      var froides = 0;
      for (var i = 0; i < 1000; i++) {
        final k = lumiereCachee(hasard);
        expect(kelvinDeIndex(indexDeKelvin(k)), k, reason: 'cran $k');
        if (k > departDefi) froides++;
      }
      expect(froides, inInclusiveRange(280, 390));
    });

    test('même graine, même tirage', () {
      expect(lumiereCachee(Random(3)), lumiereCachee(Random(3)));
    });

    test('score mémorisé arrondi au mired', () {
      expect(scoreMemorise(128.00), 128);
      expect(scoreMemorise(12.5), 13);
      expect(scoreMemorise(12.49), 12);
    });
  });

  group('pipette', () {
    List<int> uniforme(int l, int h, int r, int g, int b) => [
      for (var i = 0; i < l * h; i++) ...[r, g, b, 255],
    ];

    test('sRGB ↔ linéaire', () {
      expect(srgbVersLineaire(0), 0);
      expect(srgbVersLineaire(1), closeTo(1, 1e-9));
      expect(srgbVersLineaire(0.5), closeTo(0.2140, 1e-4));
      for (final v in [0.01, 0.2, 0.5, 0.9]) {
        expect(lineaireVersSrgb(srgbVersLineaire(v)), closeTo(v, 1e-9));
      }
      expect(lineaireVersSrgb(1.5), closeTo(1, 1e-9));
    });

    test('zone brûlée dès un canal à 250', () {
      expect(zoneBrulee(uniforme(8, 8, 200, 200, 200), 8, 8, 4, 4), isFalse);
      expect(zoneBrulee(uniforme(8, 8, 250, 100, 100), 8, 8, 4, 4), isTrue);
    });

    test('gris neutre : neutralisé, 5 500 K', () {
      final m = mesurerPipette(uniforme(8, 8, 128, 128, 128), 8, 8, 4, 4);
      expect(m.mesure, MesurePipette.neutralisee);
      attendreRvb(m.correction!, 1, 1, 1, 1e-9);
      expect(m.kelvin, closeTo(5500, 100));
    });

    test('gris sous une ampoule : environ 3 200 K', () {
      final c = coefficients(3200, 5500, 0);
      final lin = srgbVersLineaire(0.45);
      int canal(double k) =>
          (lineaireVersSrgb(lin * k) * 255).round().clamp(0, 255);
      final m = mesurerPipette(
        uniforme(8, 8, canal(c.r), canal(c.g), canal(c.b)),
        8,
        8,
        2,
        2,
      );
      expect(m.mesure, MesurePipette.neutralisee);
      expect(m.kelvin, closeTo(3200, 100));
    });

    test('zone trop colorée, brûlée ou trop sombre', () {
      expect(
        mesurerPipette(uniforme(8, 8, 40, 160, 40), 8, 8, 4, 4).mesure,
        MesurePipette.tropColoree,
      );
      final brulee = mesurerPipette(uniforme(8, 8, 255, 255, 255), 8, 8, 4, 4);
      expect(brulee.mesure, MesurePipette.brulee);
      expect(brulee.correction, isNull);
      expect(
        mesurerPipette(uniforme(8, 8, 3, 3, 3), 8, 8, 4, 4).mesure,
        MesurePipette.tropSombre,
      );
      expect(
        mesurerPipette(uniforme(8, 8, 0, 80, 80), 8, 8, 4, 4).mesure,
        MesurePipette.tropSombre,
      );
    });

    test('lumière connue : un ciel qui paraît gris est un faux gris (E3)', () {
      // Ciel bleu sous une lumière chaude (3 600 K) : paraît gris, donne
      // 7 450 K.
      final ciel = mesurerPipette(
        uniforme(8, 8, 62, 70, 78),
        8,
        8,
        4,
        4,
        lumiereK: 3600,
      );
      expect(ciel.mesure, MesurePipette.fauxNeutre);
      expect(ciel.kelvin, 7450);
      expect(ciel.correction, isNotNull);
      // Mur sous la même lumière : vrai gris, 3 550 K.
      final mur = mesurerPipette(
        uniforme(8, 8, 194, 164, 121),
        8,
        8,
        4,
        4,
        lumiereK: 3600,
      );
      expect(mur.mesure, MesurePipette.neutralisee);
      expect(mur.kelvin, 3550);
      // Sans lumière connue, rien ne change.
      expect(
        mesurerPipette(uniforme(8, 8, 62, 70, 78), 8, 8, 4, 4).mesure,
        MesurePipette.neutralisee,
      );
    });

    test('écart au corps noir nul pour un gris éclairé à k', () {
      final l = couleurDeLumiere(4000);
      final ref = couleurDeLumiere(5500);
      final gris = (r: l.r / ref.r, g: l.g / ref.g, b: l.b / ref.b);
      expect(ecartAuCorpsNoir(gris, 4000), closeTo(0, 1e-9));
    });
  });

  group('matrice d’affichage', () {
    test('puissance 1/2,2, bornée à 4', () {
      final m = matriceAffichage((r: 2, g: 1, b: 100));
      expect(m[0], closeTo(1.3703, 1e-4));
      expect(m[6], 1);
      expect(m[12], 4);
      expect(m[18], 1);
    });
  });
}
