// Extraits de l'outil RAW : trois photos CC0 de 256 × 256 px, recadrées et
// réduites hors de l'appli. Valeurs linéaires de 0 à 1 ; le blanc le plus
// clair reste sous 1 pour une prise bien exposée.

import 'dart:typed_data';

import '../../calcul/image_lineaire.dart';
import '../../calcul/raw.dart' show lineariserRgba8;
import '../../commun/lecture_memorisee.dart';
import '../../commun/photo_illustration.dart';

/// Côté des extraits, en pixels (pair, pour la mosaïque de Bayer).
const int coteExtrait = 256;

/// Exposition des extraits : le blanc des photos (souvent écrêté dans le
/// JPEG d'origine) devient 0,75, sous le blanc du RAW même surexposé de
/// 1 IL 1/3.
const double expositionExtraits = 0.75;

/// Extraits proposés.
enum ExtraitRaw {
  paysage(
    'Paysage',
    photo: PhotoIllustration(
      fichier: 'outil5-ciel-wp-4366b22a9a.jpg',
      largeur: coteExtrait,
      hauteur: coteExtrait,
      auteur: 'CHiSA',
      page: 'https://wordpress.org/photos/photo/4366b22a9a/',
      description:
          'Gros nuages blancs au-dessus de la mer, une côte rocheuse et '
          'boisée en bas à droite.',
    ),
    zoneDetails: (180, 228),
    zoneOmbres: (240, 212),
  ),
  briques(
    'Briques',
    photo: PhotoIllustration(
      fichier: 'outil5-motifs-1-wp-246ae2cd0e.jpg',
      largeur: coteExtrait,
      hauteur: coteExtrait,
      auteur: 'Indira Rodríguez Guzmán',
      page: 'https://wordpress.org/photos/photo/246ae2cd0e/',
      description: 'Un mur de briques orangées aux joints gris.',
    ),
    zoneDetails: (96, 20),
  ),
  tissu(
    'Tissu',
    photo: PhotoIllustration(
      fichier: 'outil5-motifs-2-wp-26069de9ae.jpg',
      largeur: coteExtrait,
      hauteur: coteExtrait,
      auteur: 'Elena Zheng (zleena)',
      page: 'https://wordpress.org/photos/photo/26069de9ae/',
      description:
          'La trame fine d’une nappe beige à carreaux blancs, en gros plan.',
    ),
    zoneDetails: (92, 128),
  );

  const ExtraitRaw(
    this.nom, {
    required this.photo,
    required this.zoneDetails,
    this.zoneOmbres,
  });

  final String nom;
  final PhotoIllustration photo;

  /// Centre (en pixels) de la zone où le dématriçage se trompe le plus.
  final (double, double) zoneDetails;

  /// Centre de la zone d'ombre la plus sombre ; `null` s'il n'y en a pas.
  final (double, double)? zoneOmbres;
}

/// Scène linéaire d'un extrait, à partir de ses pixels sRGB 8 bits.
ImageLineaire sceneExtrait(Uint8List rgba) {
  final scene = lineariserRgba8(rgba, coteExtrait, coteExtrait);
  final d = scene.donnees;
  for (var i = 0; i < d.length; i++) {
    d[i] *= expositionExtraits;
  }
  return scene;
}

final _scenes = LectureMemorisee(_decoderScenes);

/// Lit et décode les extraits, une seule fois (de nouveau après un échec).
Future<Map<ExtraitRaw, ImageLineaire>> chargerScenes() => _scenes();

Future<Map<ExtraitRaw, ImageLineaire>> _decoderScenes() async => {
  for (final e in ExtraitRaw.values)
    e: sceneExtrait(
      (await decoderPhoto(e.photo, coteExtrait, coteExtrait)).rgba,
    ),
};
