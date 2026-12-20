// Photo de substitution de l'outil 9, générée par le code (Dart pur), qui
// sert aux tests : un « RAW » linéaire sur 14 bits, avec
// un ciel qui dépasse le blanc, des ombres bruitées, une mire de couleurs,
// une gamme de gris et un léger vignetage.

import 'dart:math';
import 'dart:typed_data';

import '../../calcul/image_lineaire.dart';
import '../../calcul/raw.dart';

/// Taille de l'aperçu (grand côté ≤ 512 px, 3:2).
const int largeurApercu = 510, hauteurApercu = 340;

/// Taille du calcul « en grand » : celle de la photo intégrée.
const int largeurGrande = 1440, hauteurGrande = 960;

/// Valeur de blanc du « RAW » : tout ce qui dépasse 1 est la marge.
const double blancRaw = 2;

/// Photo de substitution, en linéaire, quantifiée sur 14 bits.
ImageLineaire imageSubstitutionDeveloppement({
  int largeur = largeurApercu,
  int hauteur = hauteurApercu,
}) {
  final d = Float32List(largeur * hauteur * 3);
  final hasard = Random(42);
  final horizon = hauteur * 0.42;
  const mire = [
    [0.45, 0.05, 0.04],
    [0.50, 0.42, 0.04],
    [0.06, 0.32, 0.06],
    [0.05, 0.30, 0.40],
    [0.04, 0.07, 0.42],
    [0.38, 0.05, 0.35],
  ];
  for (var y = 0; y < hauteur; y++) {
    for (var x = 0; x < largeur; x++) {
      final u = x / largeur, v = y / hauteur;
      double r, g, b;
      if (y < horizon) {
        // Ciel : de 0,5 en haut à 2,0 (brûlé) vers l'horizon, nuages au-dessus.
        final t = y / horizon;
        final base = 0.5 + 1.5 * t * t;
        final nuage = _nuage(u, v);
        final c = base + nuage * 0.6;
        r = c * (0.70 + 0.30 * nuage);
        g = c * (0.82 + 0.18 * nuage);
        b = c;
      } else if (u < 0.45) {
        // Ombres : sous-bois sombre, bruité.
        final motif = 0.025 + 0.02 * sin(u * 60) * sin(v * 45);
        final bruit = (hasard.nextDouble() - 0.5) * 0.02;
        r = motif * 0.9 + bruit;
        g = motif * 1.1 + bruit;
        b = motif * 0.7 + bruit;
      } else if (v < 0.75) {
        // Mire de 6 couleurs.
        final i = ((u - 0.45) / 0.55 * 6).floor().clamp(0, 5);
        r = mire[i][0];
        g = mire[i][1];
        b = mire[i][2];
      } else {
        // Gamme de gris, de 0,02 à 0,9.
        final i = ((u - 0.45) / 0.55 * 6).floor().clamp(0, 5);
        r = g = b = 0.02 * pow(45, i / 5).toDouble();
      }
      // Vignetage de l'objectif : coins assombris.
      final dx = (x + 0.5) / largeur - 0.5, dy = (y + 0.5) / hauteur - 0.5;
      final r2 = (dx * dx + dy * dy) / 0.5;
      final vignette = 1 - 0.35 * r2;
      final p = (y * largeur + x) * 3;
      d[p] = max(0, r * vignette);
      d[p + 1] = max(0, g * vignette);
      d[p + 2] = max(0, b * vignette);
    }
  }
  return quantifier(
    ImageLineaire(largeur: largeur, hauteur: hauteur, donnees: d),
    14,
    blanc: blancRaw,
  );
}

/// Densité de nuage (0 à 1) au point normalisé (u, v).
double _nuage(double u, double v) {
  var n = 0.0;
  for (final (cx, cy, rx, ry) in const [
    (0.25, 0.26, 0.16, 0.06),
    (0.62, 0.30, 0.20, 0.07),
    (0.85, 0.18, 0.10, 0.05),
  ]) {
    final d = pow((u - cx) / rx, 2) + pow((v - cy) / ry, 2);
    n = max(n, exp(-d * 1.5));
  }
  return n;
}
