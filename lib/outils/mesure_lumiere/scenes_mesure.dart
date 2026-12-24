// Scènes de l'outil « Mesure de la lumière » : photos, cadres, corrections.

import 'dart:math';

import '../../calcul/mesure_lumiere.dart';
import '../../commun/photo_illustration.dart';

/// Photo de la Découverte : une statue sombre devant de la neige.
const photoStatue = PhotoIllustration(
  fichier: 'outil12-statue-wp-3396a262c3.jpg',
  largeur: 1440,
  hauteur: 960,
  auteur: 'Safal Paudel',
  page: 'https://wordpress.org/photos/photo/3396a262c3/',
  description:
      'Une statue de Bouddha en pierre sombre, assise de profil, devant une '
      'pente enneigée.',
);

/// Au départ, la statue est sous le collimateur de gauche, et le centre du
/// cadre sur la neige.
const sceneStatue = SceneDecouverte(
  largeur: 1440,
  hauteur: 960,
  sujet: Point(590, 584),
  largeurCadre: 1000,
  collimateurDepart: 3,
);

/// Luminance qui sépare la statue de la neige, dans la photo telle quelle.
const double seuilStatue = 0.2;
