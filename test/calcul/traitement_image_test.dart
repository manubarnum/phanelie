import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/raw.dart'
    show lineaireVersSrgb, srgbVersLineaire;
import 'package:phanelie/calcul/traitement_image.dart';

/// Image unie [l] × [h] de couleur ([r], [v], [b]).
ImageRgb unie(int l, int h, int r, int v, int b) => ImageRgb(
  l,
  h,
  Uint8List.fromList([
    for (var i = 0; i < l * h; i++) ...[r, v, b],
  ]),
);

/// Image dont chaque pixel dépend de sa position : aucune symétrie.
ImageRgb motif(int l, int h) => ImageRgb(
  l,
  h,
  Uint8List.fromList([
    for (var y = 0; y < h; y++)
      for (var x = 0; x < l; x++) ...[
        (x * 255 ~/ (l - 1)),
        (y * 255 ~/ (h - 1)),
        (x < l ~/ 3 && y < h ~/ 3) ? 255 : 0,
      ],
  ]),
);

/// Image du viseur unie, plans séparés.
ImageFlux flux(int l, int h, int y, int u, int v) => ImageFlux(
  largeur: l,
  hauteur: h,
  y: Uint8List(l * h)..fillRange(0, l * h, y),
  u: Uint8List(l * h ~/ 4)..fillRange(0, l * h ~/ 4, u),
  v: Uint8List(l * h ~/ 4)..fillRange(0, l * h ~/ 4, v),
  ligneY: l,
  ligneUV: l ~/ 2,
  pasUV: 1,
);

List<int> pixel(ImageRgb im, int x, int y) {
  final p = (y * im.largeur + x) * 3;
  return im.octets.sublist(p, p + 3);
}

void main() {
  group('ImageRgb et MasqueSujet', () {
    test('taille incohérente : ArgumentError', () {
      expect(() => ImageRgb(2, 2, Uint8List(11)), throwsArgumentError);
      expect(() => ImageRgb(0, 2, Uint8List(0)), throwsArgumentError);
      expect(() => MasqueSujet(2, 2, Float32List(3)), throwsArgumentError);
    });

    test('masque : part du sujet et interpolation', () {
      final m = MasqueSujet(2, 1, Float32List.fromList([0, 1]));
      expect(m.partSujet, 0.5);
      expect(m.a(0, 0.5), 0);
      expect(m.a(1, 0.5), 1);
      expect(m.a(0.5, 0.5), closeTo(0.5, 1e-6));
    });
  });

  group('copierFlux (E2)', () {
    // Plans NV21 entrelacés (pasUV = 2) avec des lignes plus longues que
    // l'image, comme ceux d'un téléphone.
    ImageFlux copie(int l, int h, {int coteMax = coteFluxMax}) {
      final ligneY = l + 8, ligneUV = l + 8;
      final y = Uint8List(ligneY * h);
      for (var r = 0; r < h; r++) {
        for (var c = 0; c < l; c++) {
          y[r * ligneY + c] = (r * 7 + c) % 251;
        }
      }
      final uv = Uint8List(ligneUV * ((h + 1) >> 1));
      for (var i = 0; i < uv.length; i++) {
        uv[i] = i % 253;
      }
      return copierFlux(
        largeur: l,
        hauteur: h,
        y: y,
        u: uv,
        v: Uint8List.sublistView(uv, 1),
        ligneY: ligneY,
        ligneUV: ligneUV,
        pasUV: 2,
        coteMax: coteMax,
      );
    }

    test('4 000 × 3 000 → 1 333 × 1 000 (pas de 3)', () {
      final f = copie(4000, 3000);
      expect((f.largeur, f.hauteur), (1333, 1000));
      expect((f.ligneY, f.ligneUV, f.pasUV), (1333, 667, 1));
      expect(f.y.length, 1333 * 1000);
      expect(f.u.length, 667 * 500);
      // Pixel (10, 4) de la copie = pixel (30, 12) de l'original.
      expect(f.y[4 * 1333 + 10], (12 * 7 + 30) % 251);
      // Chrominance (5, 2) = échantillon source (15, 6), entrelacé.
      final s = 6 * 4008 + 15 * 2;
      expect(f.u[2 * 667 + 5], s % 253);
      expect(f.v[2 * 667 + 5], (s + 1) % 253);
    });

    test('1 920 × 1 080 : copie compacte, sans sous-échantillonnage', () {
      final f = copie(1920, 1080);
      expect((f.largeur, f.hauteur), (1920, 1080));
      expect(f.y[5 * 1920 + 3], (5 * 7 + 3) % 251);
    });

    test('la moyenne d\'une copie garde ses couleurs', () {
      final f = copie(64, 48, coteMax: 32);
      expect((f.largeur, f.hauteur), (32, 24));
      expect(moyenneFlux([f]).largeur, 32);
    });
  });

  group('moyenneFlux (BT.601 pleine plage, E5)', () {
    test('Y = 255, U = V = 128 → blanc ; Y = 0 → noir', () {
      expect(pixel(moyenneFlux([flux(4, 2, 255, 128, 128)]), 0, 0), [
        255,
        255,
        255,
      ]);
      expect(pixel(moyenneFlux([flux(4, 2, 0, 128, 128)]), 3, 1), [0, 0, 0]);
      expect(pixel(moyenneFlux([flux(4, 2, 128, 128, 128)]), 1, 1), [
        128,
        128,
        128,
      ]);
    });

    test('plage réduite : Y = 16 → noir, Y = 235 → blanc', () {
      expect(
        pixel(
          moyenneFlux([flux(2, 2, 16, 128, 128)], pleinePlage: false),
          0,
          0,
        ),
        [0, 0, 0],
      );
      expect(
        pixel(
          moyenneFlux([flux(2, 2, 235, 128, 128)], pleinePlage: false),
          0,
          0,
        ),
        [255, 255, 255],
      );
    });

    test('chrominance : V > 128 rougit, U > 128 bleuit', () {
      final rouge = pixel(moyenneFlux([flux(2, 2, 128, 128, 200)]), 0, 0);
      expect(rouge[0], greaterThan(rouge[2]));
      final bleu = pixel(moyenneFlux([flux(2, 2, 128, 200, 128)]), 0, 0);
      expect(bleu[2], greaterThan(bleu[0]));
    });

    test('N images identiques → image identique', () {
      final une = moyenneFlux([flux(4, 4, 90, 110, 150)]);
      final huit = moyenneFlux(List.filled(8, flux(4, 4, 90, 110, 150)));
      expect(huit.octets, une.octets);
    });

    test('moyenne en lumière linéaire : noir et blanc → 188, et non 128', () {
      // lin 0,5 → 0,7354 × 255 = 187,5, arrondi à 188.
      final m = moyenneFlux([
        flux(2, 2, 0, 128, 128),
        flux(2, 2, 255, 128, 128),
      ]);
      expect(pixel(m, 0, 0), [188, 188, 188]);
    });

    test('source sur 1 image sur 8 : 99, et non 32 en moyenne sRGB', () {
      final m = moyenneFlux([
        ...List.filled(7, flux(2, 2, 0, 128, 128)),
        flux(2, 2, 255, 128, 128),
      ]);
      expect(pixel(m, 0, 0), [99, 99, 99]);
    });

    test('une seule image : chaque niveau 0 – 255 retrouvé', () {
      for (var k = 0; k < 256; k++) {
        expect(pixel(moyenneFlux([flux(2, 2, k, 128, 128)]), 1, 1), [
          k,
          k,
          k,
        ], reason: 'niveau $k');
      }
    });

    test('retour en sRGB = arrondi de lineaireVersSrgb', () {
      for (final (a, b, c) in [(0, 0, 255), (10, 60, 200), (128, 129, 250)]) {
        final m = moyenneFlux([
          flux(2, 2, a, 128, 128),
          flux(2, 2, b, 128, 128),
          flux(2, 2, c, 128, 128),
        ]);
        final lin =
            (srgbVersLineaire(a / 255) +
                srgbVersLineaire(b / 255) +
                srgbVersLineaire(c / 255)) /
            3;
        expect(
          pixel(m, 0, 0)[0],
          (255 * lineaireVersSrgb(lin)).round(),
          reason: '($a, $b, $c)',
        );
      }
    });

    test('plans entrelacés (NV21) : pasUV = 2', () {
      final uv = Uint8List(4)..setAll(0, [200, 100, 200, 100]);
      final f = ImageFlux(
        largeur: 4,
        hauteur: 2,
        y: Uint8List(8)..fillRange(0, 8, 128),
        u: Uint8List.sublistView(uv, 1),
        v: uv,
        ligneY: 4,
        ligneUV: 4,
        pasUV: 2,
      );
      final rouge = pixel(moyenneFlux([f]), 3, 1);
      expect(rouge[0], greaterThan(rouge[2]));
    });

    test('liste vide ou tailles différentes : ArgumentError', () {
      expect(() => moyenneFlux([]), throwsArgumentError);
      expect(
        () => moyenneFlux([flux(2, 2, 0, 128, 128), flux(4, 2, 0, 128, 128)]),
        throwsArgumentError,
      );
    });
  });

  group('rotation', () {
    final ab = ImageRgb(2, 1, Uint8List.fromList([1, 2, 3, 4, 5, 6]));

    test('0° : même image ; 180° : ordre inversé', () {
      expect(identical(tourner(ab, 0), ab), isTrue);
      expect(tourner(ab, 180).octets, [4, 5, 6, 1, 2, 3]);
    });

    test('90° horaire : A en haut ; 270° : A en bas', () {
      final r90 = tourner(ab, 90);
      expect([r90.largeur, r90.hauteur], [1, 2]);
      expect(r90.octets, [1, 2, 3, 4, 5, 6]);
      expect(tourner(ab, 270).octets, [4, 5, 6, 1, 2, 3]);
    });

    test('quatre quarts de tour : image d\'origine', () {
      final m = motif(5, 3);
      var r = m;
      for (var i = 0; i < 4; i++) {
        r = tourner(r, 90);
      }
      expect(r.octets, m.octets);
      expect(tourner(tourner(m, 90), 270).octets, m.octets);
    });

    test('angle non géré : ArgumentError', () {
      expect(() => tourner(ab, 45), throwsArgumentError);
    });

    test('rotationVers retrouve le quart de tour qui redresse le flux', () {
      final photo = motif(40, 30);
      expect(rotationVers(tourner(photo, 270), photo), 90);
      expect(rotationVers(tourner(photo, 90), photo), 270);
      expect(rotationVers(tourner(photo, 180), photo), 180);
      expect(rotationVers(photo, photo), 0);
    });

    test('rotationVers à la taille du viseur (un pixel sur deux)', () {
      final photo = motif(640, 480);
      expect(rotationVers(tourner(photo, 270), photo), 90);
      expect(rotationVers(tourner(photo, 90), photo), 270);
      expect(rotationVers(tourner(photo, 180), photo), 180);
      expect(rotationVers(photo, photo), 0);
    });
  });

  group('gain en lumière linéaire', () {
    test('gain 1 : table identité', () {
      expect(tableGain(1), [for (var i = 0; i < 256; i++) i]);
    });

    test('gain 2 : valeurs linéaires doublées, écrêtées à 255', () {
      final t = tableGain(2);
      expect(t[0], 0);
      expect(t[255], 255);
      for (var i = 1; i < 255; i++) {
        final attendu =
            (255 * lineaireVersSrgb(math.min(1, srgbVersLineaire(i / 255) * 2)))
                .round();
        expect(t[i], attendu, reason: 'niveau $i');
        expect(t[i], greaterThanOrEqualTo(i));
      }
      // Linéaire 0,5 → 1 : écrêté dès le niveau 188.
      expect(t[188], 255);
    });

    test('gain 0 : noir ; gain négatif ou infini : ArgumentError', () {
      expect(tableGain(0).every((v) => v == 0), isTrue);
      expect(() => tableGain(-1), throwsArgumentError);
      expect(() => tableGain(double.nan), throwsArgumentError);
    });

    test('appliquerGain : 1 laisse l\'image inchangée, 2 l\'éclaircit', () {
      final m = motif(6, 4);
      final copie = Uint8List.fromList(m.octets);
      appliquerGain(m, 1);
      expect(m.octets, copie);
      appliquerGain(m, 2);
      for (var i = 0; i < copie.length; i++) {
        expect(m.octets[i], greaterThanOrEqualTo(copie[i]));
      }
    });
  });

  group('grain', () {
    test('écart type nul : image inchangée', () {
      final m = motif(6, 4);
      final copie = Uint8List.fromList(m.octets);
      ajouterGrain(m, 0);
      expect(m.octets, copie);
    });

    test('même graine, même grain ; autre graine, autre grain', () {
      final a = unie(16, 16, 128, 128, 128);
      final b = unie(16, 16, 128, 128, 128);
      final c = unie(16, 16, 128, 128, 128);
      ajouterGrain(a, 0.1, graine: 7);
      ajouterGrain(b, 0.1, graine: 7);
      ajouterGrain(c, 0.1, graine: 8);
      expect(a.octets, b.octets);
      expect(a.octets, isNot(c.octets));
    });

    test('grain de luminance : même écart sur les trois canaux', () {
      final m = unie(8, 8, 100, 120, 140);
      ajouterGrain(m, 0.05);
      for (var p = 0; p < m.octets.length; p += 3) {
        final d = m.octets[p] - 100;
        expect(m.octets[p + 1] - 120, d);
        expect(m.octets[p + 2] - 140, d);
      }
    });

    test('moyenne conservée, écart type proche de 255 × σ', () {
      final m = unie(64, 64, 128, 128, 128);
      ajouterGrain(m, 0.05);
      final valeurs = [
        for (var p = 0; p < m.octets.length; p += 3) m.octets[p],
      ];
      final moyenne = valeurs.reduce((a, b) => a + b) / valeurs.length;
      final variance =
          valeurs
              .map((v) => (v - moyenne) * (v - moyenne))
              .reduce((a, b) => a + b) /
          valeurs.length;
      expect(moyenne, closeTo(128, 1));
      expect(math.sqrt(variance), closeTo(255 * 0.05, 1));
    });
  });

  group('flou', () {
    test('image unie : inchangée', () {
      final u = unie(20, 10, 40, 80, 120);
      expect(flouter(u, 8).octets, u.octets);
    });

    test('rayon sous 1 pixel : même image', () {
      final m = motif(10, 10);
      expect(identical(flouter(m, 0.9), m), isTrue);
    });

    test('un bord net devient progressif', () {
      final bord = ImageRgb(
        20,
        1,
        Uint8List.fromList([
          for (var x = 0; x < 20; x++)
            ...(x < 10 ? [0, 0, 0] : [255, 255, 255]),
        ]),
      );
      final f = flouter(bord, 6);
      expect(f.octets[9 * 3], inExclusiveRange(0, 255));
      expect(f.octets[10 * 3], inExclusiveRange(0, 255));
      expect(f.octets[0], 0);
      expect(f.octets[19 * 3], 255);
    });

    test('arrière-plan : sujet partout → image intacte', () {
      final m = motif(30, 20);
      final masque = MasqueSujet(6, 4, Float32List(24)..fillRange(0, 24, 1));
      expect(flouterArrierePlan(m, masque, 0.2).octets, m.octets);
    });

    test('arrière-plan : aucun sujet → image entièrement floutée', () {
      final m = motif(30, 20);
      final masque = MasqueSujet(6, 4, Float32List(24));
      expect(
        flouterArrierePlan(m, masque, 0.2).octets,
        flouter(m, 0.2 * 30).octets,
      );
    });

    test('arrière-plan : pas de liseré clair autour du sujet (E10)', () {
      // Sujet clair (235) à gauche, fond sombre (30) à droite ; flou de
      // 0,0195 × 400 px. À 1 % du bord (4 px), le fond restait à ≈ 69.
      final image = ImageRgb(
        400,
        40,
        Uint8List.fromList([
          for (var y = 0; y < 40; y++)
            for (var x = 0; x < 400; x++)
              ...(x < 200 ? [235, 235, 235] : [30, 30, 30]),
        ]),
      );
      final masque = MasqueSujet(
        400,
        40,
        Float32List.fromList([
          for (var y = 0; y < 40; y++)
            for (var x = 0; x < 400; x++) x < 200 ? 1.0 : 0.0,
        ]),
      );
      final f = flouterArrierePlan(image, masque, 0.0195);
      int niveau(int x) => f.octets[(20 * 400 + x) * 3];
      expect(niveau(204), lessThan(35));
      expect(niveau(208), lessThan(35));
      expect(niveau(300), 30);
      // Le sujet reste net loin du bord.
      expect(niveau(100), 235);
    });

    test('arrière-plan : rayon sous 1 pixel → même image', () {
      final m = motif(30, 20);
      final masque = MasqueSujet(6, 4, Float32List(24));
      expect(identical(flouterArrierePlan(m, masque, 0.02), m), isTrue);
    });

    test('composer : tailles différentes → ArgumentError', () {
      final masque = MasqueSujet(1, 1, Float32List(1));
      expect(
        () => composer(motif(4, 4), motif(4, 5), masque),
        throwsArgumentError,
      );
    });
  });
}
