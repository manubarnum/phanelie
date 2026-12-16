// Conteneur d'image partagé (outils 5, 9 et 10) et images de substitution.
// Dart pur, aucun import Flutter.

import 'dart:typed_data';

/// Image RVB en flottants : 3 valeurs par pixel (rouge, vert, bleu),
/// entrelacées, ligne par ligne à partir du coin haut gauche.
class ImageLineaire {
  /// Largeur en pixels (≥ 1).
  final int largeur;

  /// Hauteur en pixels (≥ 1).
  final int hauteur;

  /// Valeurs RVB entrelacées ; longueur = largeur × hauteur × 3.
  final Float32List donnees;

  /// Lève [ArgumentError] si une dimension est < 1 ou si la longueur de
  /// [donnees] n'est pas largeur × hauteur × 3.
  ImageLineaire({
    required this.largeur,
    required this.hauteur,
    required this.donnees,
  }) {
    if (largeur < 1 || hauteur < 1) {
      throw ArgumentError('Dimensions invalides : $largeur × $hauteur');
    }
    if (donnees.length != largeur * hauteur * 3) {
      throw ArgumentError(
        'Longueur ${donnees.length}, attendue ${largeur * hauteur * 3}',
      );
    }
  }
}

/// Convertit des octets RGBA (0 – 255) en image flottante (0 – 1).
/// Les valeurs restent codées sRGB (appeler `lineariser` ensuite) ;
/// l'alpha est ignoré.
ImageLineaire imageDepuisRgba8(Uint8List rgba, int largeur, int hauteur) {
  if (largeur < 1 || hauteur < 1 || rgba.length != largeur * hauteur * 4) {
    throw ArgumentError('Tampon RGBA incohérent avec $largeur × $hauteur');
  }
  final donnees = Float32List(largeur * hauteur * 3);
  for (var p = 0; p < largeur * hauteur; p++) {
    donnees[p * 3] = rgba[p * 4] / 255;
    donnees[p * 3 + 1] = rgba[p * 4 + 1] / 255;
    donnees[p * 3 + 2] = rgba[p * 4 + 2] / 255;
  }
  return ImageLineaire(largeur: largeur, hauteur: hauteur, donnees: donnees);
}

/// Convertit une image en octets RGBA : valeurs bornées à [0, 1],
/// arrondies à round(v × 255), alpha 255. Aucune courbe n'est appliquée :
/// appeler `appliquerGamma` avant pour l'affichage.
Uint8List versRgba8(ImageLineaire image) {
  final n = image.largeur * image.hauteur;
  final rgba = Uint8List(n * 4);
  for (var p = 0; p < n; p++) {
    for (var c = 0; c < 3; c++) {
      final v = image.donnees[p * 3 + c].clamp(0.0, 1.0);
      rgba[p * 4 + c] = (v * 255).round();
    }
    rgba[p * 4 + 3] = 255;
  }
  return rgba;
}

/// Image de substitution : couleur uniforme ([r], [v], [b]).
ImageLineaire imageUniforme(int l, int h, double r, double v, double b) {
  final image = ImageLineaire(
    largeur: l,
    hauteur: h,
    donnees: Float32List(l * h * 3),
  );
  for (var p = 0; p < l * h; p++) {
    image.donnees[p * 3] = r;
    image.donnees[p * 3 + 1] = v;
    image.donnees[p * 3 + 2] = b;
  }
  return image;
}

/// Image de substitution : dégradé de gris horizontal, de 0 (colonne de
/// gauche) à 1 (colonne de droite) : x / (l − 1). Si l = 1 : noir.
ImageLineaire imageDegrade(int l, int h) {
  final image = ImageLineaire(
    largeur: l,
    hauteur: h,
    donnees: Float32List(l * h * 3),
  );
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < l; x++) {
      final g = l == 1 ? 0.0 : x / (l - 1);
      final i = (y * l + x) * 3;
      image.donnees[i] = g;
      image.donnees[i + 1] = g;
      image.donnees[i + 2] = g;
    }
  }
  return image;
}

/// Image de substitution à motifs fins : rayures verticales noir et blanc
/// de période [periodePx] pixels (≥ 2). La première moitié de chaque
/// période vaut 1, la seconde 0 ; période 2 : colonnes paires = 1,
/// impaires = 0.
ImageLineaire imageRayures(int l, int h, int periodePx) {
  if (periodePx < 2) {
    throw ArgumentError('Période minimale : 2 px (reçu $periodePx)');
  }
  final image = ImageLineaire(
    largeur: l,
    hauteur: h,
    donnees: Float32List(l * h * 3),
  );
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < l; x++) {
      final g = (x % periodePx) * 2 < periodePx ? 1.0 : 0.0;
      final i = (y * l + x) * 3;
      image.donnees[i] = g;
      image.donnees[i + 1] = g;
      image.donnees[i + 2] = g;
    }
  }
  return image;
}
