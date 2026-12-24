// Scènes de l'outil « Mesure de la lumière » : photos, cadres, corrections.

import 'dart:math';

import '../../calcul/mesure_lumiere.dart';
import '../../commun/photo_illustration.dart';
import '../../commun/typographie.dart';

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

// ── Défi ──

/// Une photo dont trouver la correction.
class DefiMesure {
  DefiMesure({
    required this.scene,
    required this.photo,
    required String consigne,
    required this.effets,
    required String explication,
  }) : consigne = typographier(consigne),
       explication = typographier(explication);

  final SceneMesure scene;
  final PhotoIllustration photo;

  /// Ce que montre la photo sans correction, et ce qu'il faut lui rendre.
  final String consigne;

  /// Ce que devient la photo : « la neige reste grise ». Vrai pour toutes les
  /// corrections d'un même verdict, d'un bout à l'autre du curseur.
  final Map<VerdictCorrection, String> effets;

  /// Pourquoi l'appareil s'est trompé, et la règle à retenir : affiché une
  /// fois la correction trouvée.
  final String explication;
}

/// Les photos du Défi.
final List<DefiMesure> defisMesure = [
  DefiMesure(
    scene: const SceneMesure(
      id: SceneMesureId.neige,
      correctionDuFichier: 4,
      plageMin: 3,
      plageMax: 5,
    ),
    photo: const PhotoIllustration(
      fichier: 'outil12-neige-wp-4567f90d91.jpg',
      largeur: 1440,
      hauteur: 960,
      auteur: 'Topher',
      page: 'https://wordpress.org/photos/photo/4567f90d91/',
      description:
          'Un champ sous la neige, des arbres nus et une lisière de forêt, '
          'sous un ciel couvert.',
    ),
    consigne:
        'Sans correction, la neige sort grise. Choisissez la correction qui '
        'lui rend sa clarté.',
    effets: const {
      VerdictCorrection.mauvaisSens: 'la neige est encore plus sombre',
      VerdictCorrection.tropPeu: 'la neige reste grise',
      VerdictCorrection.bonne: 'la neige redevient claire',
      VerdictCorrection.trop: 'la neige brûle et perd ses détails',
    },
    explication:
        "La neige est bien plus claire que le gris moyen : l'appareil "
        "l'assombrit. Corrigez de +1 à +1 2/3 IL.",
  ),
  DefiMesure(
    scene: const SceneMesure(
      id: SceneMesureId.animalNoir,
      correctionDuFichier: -6,
      plageMin: -2,
      plageMax: -2,
    ),
    photo: const PhotoIllustration(
      fichier: 'outil12-animal-noir-wp-1676ae9764.jpg',
      largeur: 1440,
      hauteur: 960,
      auteur: 'vanessartavia',
      page: 'https://wordpress.org/photos/photo/1676ae9764/',
      description:
          "Un chat noir de profil, en gros plan, devant de l'herbe floue.",
    ),
    consigne:
        "Sans correction, la photo sort trop claire : l'herbe est trop vive, "
        'et le chat tire vers le gris. Choisissez la correction qui lui rend '
        'son noir.',
    effets: const {
      VerdictCorrection.mauvaisSens: 'le chat est encore plus clair',
      VerdictCorrection.tropPeu: 'le chat tire toujours vers le gris',
      VerdictCorrection.bonne: 'le chat redevient noir',
      VerdictCorrection.trop: 'toute la photo devient trop sombre',
    },
    explication:
        "Le chat est plus sombre que le gris moyen : l'appareil l'éclaircit, "
        "et le noir devient gris. Corrigez d'environ −2/3 IL.",
  ),
  DefiMesure(
    scene: const SceneMesure(
      id: SceneMesureId.contreJour,
      correctionDuFichier: 4,
      plageMin: 3,
      plageMax: 5,
    ),
    photo: const PhotoIllustration(
      fichier: 'outil12-contre-jour-wp-243677d1b2.jpg',
      largeur: 1440,
      hauteur: 960,
      auteur: 'Nilo Velez',
      page: 'https://wordpress.org/photos/photo/243677d1b2/',
      description:
          "Une personne de dos, en veste orange, assise à l'ombre devant une "
          'place et des arbres au soleil.',
    ),
    consigne:
        'Sans correction, la personne sort trop sombre devant le fond au '
        'soleil. Choisissez la correction qui la fait ressortir.',
    effets: const {
      VerdictCorrection.mauvaisSens: 'la personne est encore plus sombre',
      VerdictCorrection.tropPeu: 'la personne reste trop sombre',
      VerdictCorrection.bonne: 'la personne ressort bien',
      VerdictCorrection.trop: 'le sol brûle et perd ses détails',
    },
    explication:
        'Le fond clair tire la mesure : le sujet sort trop sombre. Corrigez '
        'de +2/3 à +2 IL selon la lumière ; le fond sera plus clair.',
  ),
];
