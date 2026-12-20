// Scène de l'outil 10 (Dart pur) : horizon et poussières du capteur à des
// places connues, communs à la photo intégrée et à l'image de substitution
// générée par le code (ciel en dégradé, colline, sol), qui sert aux tests.

import 'dart:math';
import 'dart:typed_data';

import '../../calcul/image_lineaire.dart';

/// Taille de l'aperçu : côté long de 1 024 px, 3:2.
const int largeurApercu = 1024, hauteurApercu = 683;

/// Hauteur relative de l'horizon (0 en haut, 1 en bas), relevée sur la photo.
const double horizonRelatif = 0.45;

/// Centres des poussières, en coordonnées relatives (0 à 1) : dans le ciel
/// uni de la photo, où elles se voient le mieux.
const List<Point<double>> poussieresRelatives = [
  Point(0.22, 0.17),
  Point(0.57, 0.31),
  Point(0.83, 0.12),
];

/// Rayon d'une poussière, en fraction du petit côté.
const double rayonPoussiereRelatif = 0.006;

/// Centres des poussières, en pixels de l'image.
List<Point<double>> poussieres({
  int largeur = largeurApercu,
  int hauteur = hauteurApercu,
}) => [
  for (final p in poussieresRelatives)
    Point(p.x * (largeur - 1), p.y * (hauteur - 1)),
];

/// Photo de substitution, en linéaire.
ImageLineaire imageSubstitutionRetouche({
  int largeur = largeurApercu,
  int hauteur = hauteurApercu,
}) {
  final d = Float32List(largeur * hauteur * 3);
  // Calculs par colonne et par ligne, faits une seule fois (l'image est
  // refaite à chaque recalcul).
  final colline = Float64List(largeur), sinU = Float64List(largeur);
  for (var x = 0; x < largeur; x++) {
    final u = x / (largeur - 1);
    // Colline douce qui coupe l'horizon.
    final k = (u - 0.68) / 0.18;
    colline[x] = horizonRelatif - 0.06 * exp(-k * k);
    sinU[x] = sin(u * 90);
  }
  for (var y = 0; y < hauteur; y++) {
    final v = y / (hauteur - 1);
    // Ciel : bleu soutenu en haut, très clair vers l'horizon.
    final t = v / horizonRelatif;
    final ciel = 0.30 + 0.62 * t * t;
    final sinV = sin(v * 70);
    for (var x = 0; x < largeur; x++) {
      final p = (y * largeur + x) * 3;
      if (v < colline[x]) {
        d[p] = ciel * 0.62;
        d[p + 1] = ciel * 0.80;
        d[p + 2] = ciel;
      } else {
        // Sol : prairie sombre, un peu de relief.
        final ts = (v - colline[x]) / (1 - colline[x]);
        final c = max(0.0, 0.10 - 0.04 * ts + 0.012 * sinU[x] * sinV);
        d[p] = c * 0.75;
        d[p + 1] = c;
        d[p + 2] = c * 0.45;
      }
    }
  }
  final image = ImageLineaire(largeur: largeur, hauteur: hauteur, donnees: d);
  ajouterPoussieres(image);
  return image;
}

/// Ajoute les poussières du capteur à [image] (modifiée sur place) : taches
/// sombres et floues, l'ombre d'une poussière sur le capteur. Au-delà de
/// 3 rayons, l'effet est négligeable.
void ajouterPoussieres(ImageLineaire image) {
  final largeur = image.largeur, hauteur = image.hauteur;
  final d = image.donnees;
  final rayonP = rayonPoussiereRelatif * min(largeur, hauteur);
  for (final c in poussieres(largeur: largeur, hauteur: hauteur)) {
    final x0 = max(0, (c.x - 3 * rayonP).floor());
    final x1 = min(largeur - 1, (c.x + 3 * rayonP).ceil());
    final y0 = max(0, (c.y - 3 * rayonP).floor());
    final y1 = min(hauteur - 1, (c.y + 3 * rayonP).ceil());
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        final dx = (x - c.x) / rayonP, dy = (y - c.y) / rayonP;
        final f = 1 - 0.55 * exp(-(dx * dx + dy * dy));
        final p = (y * largeur + x) * 3;
        d[p] *= f;
        d[p + 1] *= f;
        d[p + 2] *= f;
      }
    }
  }
}
