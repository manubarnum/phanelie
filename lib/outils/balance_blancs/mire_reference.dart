// Image de substitution de l'outil Balance des blancs, générée par le code
// (sans import Flutter, testée) en attendant les photos définitives : une
// nature morte faite de rectangles, avec une carte blanche, une charte de
// trois gris et quelques couleurs franches. La même liste de zones sert au
// dessin à l'écran et aux pixels mesurés par la pipette.

import 'dart:typed_data';

import '../../calcul/balance_blancs.dart';
import '../../calcul/raw.dart' show lineaireVersSrgb, srgbVersLineaire;

/// Rapport largeur / hauteur de la mire.
const double rapportMire = 3 / 2;

/// Zone rectangulaire de la mire : position et taille de 0 à 1, couleur
/// sRGB codée (0 à 1).
class ZoneMire {
  const ZoneMire(
    this.gauche,
    this.haut,
    this.largeur,
    this.hauteur,
    this.couleur,
  );

  final double gauche, haut, largeur, hauteur;
  final Rvb couleur;

  bool contient(double x, double y) =>
      x >= gauche && x < gauche + largeur && y >= haut && y < haut + hauteur;
}

/// Zones de la mire, du fond vers l'avant.
const List<ZoneMire> zonesMire = [
  // Mur gris clair et table en bois.
  ZoneMire(0, 0, 1, 0.68, (r: 0.74, g: 0.74, b: 0.74)),
  ZoneMire(0, 0.68, 1, 0.32, (r: 0.52, g: 0.36, b: 0.23)),
  // Carte blanche.
  ZoneMire(0.06, 0.14, 0.22, 0.62, (r: 0.86, g: 0.86, b: 0.86)),
  // Charte grise : clair, moyen, sombre.
  ZoneMire(0.34, 0.18, 0.1, 0.16, (r: 0.68, g: 0.68, b: 0.68)),
  ZoneMire(0.34, 0.34, 0.1, 0.16, (r: 0.46, g: 0.46, b: 0.46)),
  ZoneMire(0.34, 0.5, 0.1, 0.16, (r: 0.24, g: 0.24, b: 0.24)),
  // Couleurs : tomate, feuillage, bleu, citron, peau.
  ZoneMire(0.52, 0.42, 0.13, 0.36, (r: 0.76, g: 0.2, b: 0.16)),
  ZoneMire(0.52, 0.2, 0.13, 0.22, (r: 0.3, g: 0.55, b: 0.24)),
  ZoneMire(0.69, 0.3, 0.12, 0.48, (r: 0.2, g: 0.34, b: 0.68)),
  ZoneMire(0.84, 0.46, 0.11, 0.32, (r: 0.9, g: 0.77, b: 0.18)),
  ZoneMire(0.84, 0.18, 0.11, 0.22, (r: 0.86, g: 0.66, b: 0.53)),
];

/// Couleur sRGB d'une zone vue sous des multiplicateurs linéaires [m].
Rvb couleurAvecDominante(Rvb srgb, Rvb m) => (
  r: lineaireVersSrgb(srgbVersLineaire(srgb.r) * m.r),
  g: lineaireVersSrgb(srgbVersLineaire(srgb.g) * m.g),
  b: lineaireVersSrgb(srgbVersLineaire(srgb.b) * m.b),
);

/// Couleur sRGB de la mire au point ([x], [y]) (de 0 à 1), sous les
/// multiplicateurs [dominante].
Rvb couleurMire(double x, double y, {Rvb dominante = (r: 1, g: 1, b: 1)}) {
  var couleur = zonesMire.first.couleur;
  for (final z in zonesMire) {
    if (z.contient(x, y)) couleur = z.couleur;
  }
  return couleurAvecDominante(couleur, dominante);
}

/// Photos de la pipette : la mire photographiée sous une lumière que
/// l'appareil, réglé sur soleil, ne compense pas.
enum PhotoPipette {
  interieur('Intérieur', 3600),
  ombre('À l’ombre', 8000);

  const PhotoPipette(this.nom, this.lumiereK);

  final String nom;

  /// Lumière de la scène, en kelvins.
  final double lumiereK;

  /// Multiplicateurs de la dominante (appareil réglé sur soleil).
  Rvb get dominante =>
      coefficients(lumiereK, PrereglageLumiere.soleil.kelvin, 0);
}

/// Pixels RVBA 8 bits d'une image, ligne par ligne.
typedef PixelsImage = ({Uint8List rgba, int largeur, int hauteur});

/// Largeur des pixels de la pipette (la hauteur suit [rapportMire]).
const int largeurPixelsPipette = 300;

/// Pixels de la mire sous [dominante], au centre de chaque pixel.
PixelsImage rasteriserMire({
  int largeur = largeurPixelsPipette,
  Rvb dominante = (r: 1, g: 1, b: 1),
}) {
  final hauteur = (largeur / rapportMire).round();
  final rgba = Uint8List(largeur * hauteur * 4);
  // Une couleur par zone, calculée une fois.
  final couleurs = [
    for (final z in zonesMire)
      _octets(couleurAvecDominante(z.couleur, dominante)),
  ];
  for (var j = 0; j < hauteur; j++) {
    final y = (j + 0.5) / hauteur;
    for (var i = 0; i < largeur; i++) {
      final x = (i + 0.5) / largeur;
      var k = 0;
      for (var n = 0; n < zonesMire.length; n++) {
        if (zonesMire[n].contient(x, y)) k = n;
      }
      final p = (j * largeur + i) * 4;
      final c = couleurs[k];
      rgba[p] = c.$1;
      rgba[p + 1] = c.$2;
      rgba[p + 2] = c.$3;
      rgba[p + 3] = 255;
    }
  }
  return (rgba: rgba, largeur: largeur, hauteur: hauteur);
}

(int, int, int) _octets(Rvb c) => (
  (c.r * 255).round().clamp(0, 255),
  (c.g * 255).round().clamp(0, 255),
  (c.b * 255).round().clamp(0, 255),
);
