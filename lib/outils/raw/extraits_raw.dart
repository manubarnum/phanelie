// Extraits de l'outil RAW (256 × 256 px), générés par le code en attendant
// les extraits photographiques définitifs. Dart pur, sans import Flutter.
// Valeurs linéaires de 0 à 1 ; le blanc le plus clair reste sous 1 pour une
// prise bien exposée.

import 'dart:math' as math;
import 'dart:typed_data';

import '../../calcul/image_lineaire.dart';

/// Côté des extraits, en pixels (pair, pour la mosaïque de Bayer).
const int coteExtrait = 256;

/// Extraits proposés.
enum ExtraitRaw {
  paysage('Paysage', zoneDetails: (200, 175), zoneOmbres: (50, 218)),
  motifs('Motifs fins', zoneDetails: (226, 30), zoneOmbres: null);

  const ExtraitRaw(this.nom, {required this.zoneDetails, this.zoneOmbres});

  final String nom;

  /// Centre (en pixels) de la zone où le dématriçage se trompe le plus.
  final (double, double) zoneDetails;

  /// Centre de la zone d'ombre la plus sombre ; `null` s'il n'y en a pas.
  final (double, double)? zoneOmbres;

  ImageLineaire scene() => switch (this) {
    ExtraitRaw.paysage => _paysage(),
    ExtraitRaw.motifs => _motifs(),
  };
}

ImageLineaire _remplir(
  (double, double, double) Function(int x, int y) couleur,
) {
  const n = coteExtrait;
  final d = Float32List(n * n * 3);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final (r, g, b) = couleur(x, y);
      final i = (y * n + x) * 3;
      d[i] = r;
      d[i + 1] = g;
      d[i + 2] = b;
    }
  }
  return ImageLineaire(largeur: n, hauteur: n, donnees: d);
}

/// Ciel avec des nuages clairs et texturés (les hautes lumières), colline,
/// palissade à lattes d'un pixel (le dématriçage) et sous-bois très sombre
/// (les ombres).
ImageLineaire _paysage() => _remplir((x, y) {
  // Sous-bois : de 0,4 % à 3 % de la lumière, avec un tronc plus clair.
  if (x >= 8 && x < 96 && y >= 184 && y < 252) {
    final tronc = (x - 50).abs() < 4 ? 0.02 : 0.0;
    final v = 0.004 + 0.026 * (y - 184) / 68 + tronc;
    return (v * 0.8, v, v * 0.7);
  }
  // Palissade : lattes claires d'un pixel sur fond sombre.
  if (x >= 150 && x < 250 && y >= 150 && y < 200) {
    return x.isEven ? (0.7, 0.65, 0.55) : (0.03, 0.03, 0.03);
  }
  if (y >= 120) {
    final ondule = 0.02 * math.sin(x / 9) * math.sin(y / 7);
    return (0.05 + ondule, 0.13 + ondule, 0.03);
  }
  // Ciel, plus clair vers l'horizon.
  final t = y / 120;
  var r = 0.16 + 0.2 * t, g = 0.28 + 0.22 * t, b = 0.62 + 0.13 * t;
  // Deux nuages : de 0,55 à 0,95, avec un relief fin.
  for (final (cx, cy, rx, ry) in const [
    (80.0, 45.0, 60.0, 26.0),
    (190.0, 75.0, 50.0, 22.0),
  ]) {
    final dx = (x - cx) / rx, dy = (y - cy) / ry;
    final q = dx * dx + dy * dy;
    if (q < 1) {
      final relief = 0.06 * math.sin(x / 3) * math.sin(y / 2.5);
      final v = (0.55 + 0.38 * (1 - q) + relief).clamp(0.0, 0.95);
      final f = math.min(1.0, (1 - q) * 4);
      r = r + (v - r) * f;
      g = g + (v - g) * f;
      b = b + (v - b) * f;
    }
  }
  return (r, g, b);
});

/// Mire circulaire (fréquence croissante vers les bords : moiré) en haut,
/// rayures de périodes 2 à 6 pixels en bas.
ImageLineaire _motifs() => _remplir((x, y) {
  if (y < 160) {
    final dx = x - 128.0, dy = y - 128.0;
    final v = 0.45 + 0.45 * math.cos(math.pi * 0.5 / 128 * (dx * dx + dy * dy));
    return (v, v, v);
  }
  final periode = 2 + (y - 160) ~/ 24; // 2, 3, 4, 5
  final v = (x % periode) * 2 < periode ? 0.85 : 0.04;
  return (v, v, v);
});
