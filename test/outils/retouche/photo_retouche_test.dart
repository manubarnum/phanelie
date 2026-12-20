import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/raw.dart';
import 'package:phanelie/calcul/retouche.dart';
import 'package:phanelie/outils/retouche/ecran_retouche.dart';
import 'package:phanelie/outils/retouche/image_substitution.dart';
import 'package:phanelie/outils/retouche/photo_retouche.dart';
import 'package:phanelie/outils/retouche/traitement_retouche.dart';

/// Photo grise uniforme (niveau sRGB [v]) à la taille de l'aperçu.
PixelsPhoto photoUnie(int v) {
  final rgba = Uint8List(largeurApercu * hauteurApercu * 4);
  for (var p = 0; p < rgba.length; p += 4) {
    rgba[p] = rgba[p + 1] = rgba[p + 2] = v;
    rgba[p + 3] = 255;
  }
  return PixelsPhoto(rgba, largeurApercu, hauteurApercu);
}

/// Luminance (0 – 255) d'un pixel RVBA.
double luminance(PixelsPhoto ph, int x, int y) {
  final p = (y * ph.largeur + x) * 4;
  return 0.299 * ph.rgba[p] + 0.587 * ph.rgba[p + 1] + 0.114 * ph.rgba[p + 2];
}

/// Moyenne et écart type de la luminance sur un rectangle.
(double, double) statistiques(PixelsPhoto ph, int x0, int y0, int x1, int y1) {
  var s = 0.0, s2 = 0.0, n = 0;
  for (var y = y0; y < y1; y++) {
    for (var x = x0; x < x1; x++) {
      final l = luminance(ph, x, y);
      s += l;
      s2 += l * l;
      n++;
    }
  }
  final m = s / n;
  return (m, sqrt(max(0, s2 / n - m * m)));
}

void main() {
  group('Calcul sur la photo', () {
    final unie = photoUnie(200);
    final niveau = srgbVersLineaire(200 / 255);

    test('linéarisée, avec les poussières aux places connues', () {
      final im = imagePhotoRetouche(unie);
      expect(im.largeur, largeurApercu);
      expect(im.hauteur, hauteurApercu);
      expect(im.donnees[0], closeTo(niveau, 1e-6));
      for (final c in poussieres()) {
        final p = (c.y.round() * im.largeur + c.x.round()) * 3;
        expect(im.donnees[p], lessThan(niveau * 0.5));
      }
    });

    test('une tache sur chaque poussière rend le ciel uni', () {
      final rayon = rayonTacheRelatif * min(largeurApercu, hauteurApercu);
      final r = calculerRetouche(
        DemandeRetouche([
          for (final c in poussieres())
            RetoucheTache(
              centre: c,
              rayon: rayon,
              source: sourceParDefaut(c, rayon, largeurApercu, hauteurApercu),
            ),
        ], photo: unie),
      );
      for (final c in poussieres()) {
        final p = (c.y.round() * r.largeur + c.x.round()) * 4;
        expect(r.rgba[p], closeTo(200, 2));
      }
    });
  });

  testWidgets('photo intégrée : poussières dans un ciel clair et uni, '
      'horizon au bon endroit', (tester) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final ph = (await tester.runAsync(chargerPhotoRetouche))!;
    expect((ph.largeur, ph.hauteur), (largeurApercu, hauteurApercu));
    // Autour de chaque poussière (avant son ajout) : ciel clair et uni, où
    // la tache se voit et se corrige bien.
    for (final c in poussieres()) {
      final (m, e) = statistiques(
        ph,
        c.x.round() - 15,
        c.y.round() - 15,
        c.x.round() + 16,
        c.y.round() + 16,
      );
      expect(m, greaterThan(140), reason: '$c');
      expect(e, lessThan(5), reason: '$c');
    }
    final h = (horizonRelatif * hauteurApercu).round();
    final (ciel, _) = statistiques(ph, 0, 0, largeurApercu, h - 20);
    final (sol, _) = statistiques(ph, 0, h + 20, largeurApercu, hauteurApercu);
    expect(ciel, greaterThan(150));
    expect(sol, lessThan(110));
  });
}
