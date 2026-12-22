import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/developpement.dart';
import 'package:phanelie/calcul/image_lineaire.dart';
import 'package:phanelie/calcul/raw.dart';
import 'package:phanelie/commun/photo_illustration.dart';
import 'package:phanelie/outils/developpement/images_substitution.dart';
import 'package:phanelie/outils/developpement/photos_developpement.dart';
import 'package:phanelie/outils/developpement/traitement_developpement.dart';

/// Photo grise uniforme (niveau sRGB [v]) à la taille de l'aperçu.
PixelsPhoto photoUnie(int v) {
  final rgba = Uint8List(largeurApercu * hauteurApercu * 4);
  for (var p = 0; p < rgba.length; p += 4) {
    rgba[p] = rgba[p + 1] = rgba[p + 2] = v;
    rgba[p + 3] = 255;
  }
  return PixelsPhoto(rgba, largeurApercu, hauteurApercu);
}

/// Part des pixels écrêtés en haut de l'histogramme de luminance.
double ecretes(ResultatDeveloppement r) {
  final h = r.histogramme.luminance;
  return h.last / h.reduce((a, b) => a + b);
}

void main() {
  group('RAW simulé', () {
    final im = imagePhotoDeveloppement(photoUnie(128));
    final niveau = srgbVersLineaire(128 / 255) * gainTiers(gainRawTiers);
    double val(int x, int y) => im.donnees[(y * im.largeur + x) * 3 + 1];

    test('taille de l’aperçu, exposé de 2 tiers d’IL au centre', () {
      expect((im.largeur, im.hauteur), (largeurApercu, hauteurApercu));
      expect(
        val(largeurApercu ~/ 2, hauteurApercu ~/ 2),
        closeTo(niveau, bruitRaw),
      );
    });

    test('vignetage : les coins sont plus sombres', () {
      expect(val(0, 0), lessThan(niveau * 0.75));
      expect(
        val(largeurApercu - 1, hauteurApercu - 1),
        lessThan(niveau * 0.75),
      );
    });

    test('jamais au-delà du blanc du RAW, jamais négatif', () {
      final blanc = imagePhotoDeveloppement(photoUnie(255));
      expect(
        blanc.donnees.reduce((a, b) => a > b ? a : b),
        lessThanOrEqualTo(blancRaw),
      );
      expect(
        im.donnees.reduce((a, b) => a < b ? a : b),
        greaterThanOrEqualTo(0),
      );
    });
  });

  group('défauts simulés (décision 14)', () {
    // Photo claire traversée par un fil sombre horizontal, au quart haut.
    PixelsPhoto photoAvecFil() {
      final l = largeurApercu, h = hauteurApercu;
      final rgba = Uint8List(l * h * 4);
      for (var y = 0; y < h; y++) {
        final v = (y - h / 4).abs() <= 1.5 ? 0 : 200;
        for (var x = 0; x < l; x++) {
          final p = (y * l + x) * 4;
          rgba[p] = rgba[p + 1] = rgba[p + 2] = v;
          rgba[p + 3] = 255;
        }
      }
      return PixelsPhoto(rgba, l, h);
    }

    /// Hauteur moyenne du fil (pixels sombres) dans la colonne [x].
    double hauteurFil(ImageLineaire im, int x) {
      var somme = 0.0, n = 0;
      for (var y = 0; y < im.hauteur ~/ 2; y++) {
        if (im.donnees[(y * im.largeur + x) * 3 + 1] < 0.3) {
          somme += y;
          n++;
        }
      }
      expect(n, greaterThan(0), reason: 'fil trouvé en x = $x');
      return somme / n;
    }

    test('fil penché, puis droit avec les réglages opposés', () {
      final brut = imagePhotoDeveloppement(photoAvecFil());
      final l = brut.largeur;
      final gauche = hauteurFil(brut, l ~/ 5),
          droite = hauteurFil(brut, l * 4 ~/ 5);
      // Penché de 2,5° : une douzaine de pixels d'un côté à l'autre.
      expect((gauche - droite).abs(), greaterThan(8));
      final corrige = developper(
        brut,
        const ReglagesDeveloppement(angleDeg: 2.5, distorsion: 0.1),
      );
      final g = hauteurFil(corrige, l ~/ 5);
      final m = hauteurFil(corrige, l ~/ 2);
      final d = hauteurFil(corrige, l * 4 ~/ 5);
      expect((g - d).abs(), lessThan(1.5), reason: 'horizontal');
      expect((m - (g + d) / 2).abs(), lessThan(1.5), reason: 'droit');
    });
  });

  testWidgets('photo intégrée : nuages brûlés au départ, récupérés à '
      '−2/3 d’IL', (tester) async {
    final ph = (await tester.runAsync(chargerPhotoDeveloppement))!;
    expect((ph.largeur, ph.hauteur), (largeurApercu, hauteurApercu));
    const n = ReglagesDeveloppement.neutres;
    final neutre = calculerDeveloppement(
      DemandeDeveloppement(reglages: n, photo: ph),
    );
    final moins2 = calculerDeveloppement(
      DemandeDeveloppement(
        reglages: n.copieAvec(expositionTiers: -2),
        photo: ph,
      ),
    );
    expect(ecretes(neutre), greaterThan(0.01));
    expect(ecretes(moins2), lessThan(0.005));
  });
}
