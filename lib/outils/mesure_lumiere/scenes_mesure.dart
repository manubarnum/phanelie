// Scènes de l'outil « Mesure de la lumière » : photos, cadres, corrections.

import 'dart:math';

import '../../calcul/mesure_lumiere.dart';
import '../../commun/photo_illustration.dart';
import '../../langues/langues.dart';

/// Photo de la Découverte : une statue sombre devant de la neige.
const photoStatue = PhotoIllustration(
  fichier: 'outil12-statue-wp-3396a262c3.jpg',
  largeur: 1440,
  hauteur: 960,
  auteur: 'Safal Paudel',
  page: 'https://wordpress.org/photos/photo/3396a262c3/',
  description: _statue,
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
    required this.consigne,
    required this.effets,
    required this.explication,
  });

  final SceneMesure scene;
  final PhotoIllustration photo;

  /// Ce que montre la photo sans correction, et ce qu'il faut lui rendre.
  final String Function(Textes t) consigne;

  /// Ce que devient la photo : « la neige reste grise ». Vrai pour toutes les
  /// corrections d'un même verdict, d'un bout à l'autre du curseur.
  final Map<VerdictCorrection, String Function(Textes t)> effets;

  /// Pourquoi l'appareil s'est trompé, et la règle à retenir : affiché une
  /// fois la correction trouvée.
  final String Function(Textes t) explication;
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
      description: _neige,
    ),
    consigne: (t) => t.mesNeigeConsigne,
    effets: {
      VerdictCorrection.mauvaisSens: (t) => t.mesNeigeMauvaisSens,
      VerdictCorrection.tropPeu: (t) => t.mesNeigeTropPeu,
      VerdictCorrection.bonne: (t) => t.mesNeigeBonne,
      VerdictCorrection.trop: (t) => t.mesNeigeTrop,
    },
    explication: (t) => t.mesNeigeExplication,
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
      description: _chatNoir,
    ),
    consigne: (t) => t.mesChatNoirConsigne,
    effets: {
      VerdictCorrection.mauvaisSens: (t) => t.mesChatNoirMauvaisSens,
      VerdictCorrection.tropPeu: (t) => t.mesChatNoirTropPeu,
      VerdictCorrection.bonne: (t) => t.mesChatNoirBonne,
      VerdictCorrection.trop: (t) => t.mesChatNoirTrop,
    },
    explication: (t) => t.mesChatNoirExplication,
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
      description: _contreJour,
    ),
    consigne: (t) => t.mesContreJourConsigne,
    effets: {
      VerdictCorrection.mauvaisSens: (t) => t.mesContreJourMauvaisSens,
      VerdictCorrection.tropPeu: (t) => t.mesContreJourTropPeu,
      VerdictCorrection.bonne: (t) => t.mesContreJourBonne,
      VerdictCorrection.trop: (t) => t.mesContreJourTrop,
    },
    explication: (t) => t.mesContreJourExplication,
  ),
];

// Descriptions des photos, dans la langue de l’appli.

String _statue(Textes t) => t.photoStatue;

String _neige(Textes t) => t.photoNeige;

String _chatNoir(Textes t) => t.photoChatNoir;

String _contreJour(Textes t) => t.photoContreJour;
