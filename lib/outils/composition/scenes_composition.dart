import 'dart:math';

import '../../calcul/composition.dart';
import '../../commun/photo_illustration.dart';
import '../../langues/langues.dart';

// Photos de l'outil 7 et leurs coordonnées, en pixels des fichiers intégrés
// (relevées sur les photos).

/// Une photo et sa scène : point d'intérêt, attraits, explication.
class PhotoComposition {
  const PhotoComposition(this.photo, this.scene, {this.explication});

  final PhotoIllustration photo;
  final SceneComposition scene;

  /// Pourquoi l'œil va au point d'intérêt (jeu « Où regarde-t-on ? »).
  final String Function(Textes t)? explication;
}

const _photoIlot = PhotoIllustration(
  fichier: 'outil7-tiers-wp-2446b145bd.jpg',
  largeur: 1440,
  hauteur: 1087,
  auteur: 'andresper07',
  page: 'https://wordpress.org/photos/photo/2446b145bd/',
  description: _ilot,
);

/// Hauteur de l'horizon sur la photo de l'îlot, en px.
const double horizonIlot = 397;

/// Îlot rocheux en mer : la scène du recadreur et du premier avant / après.
const PhotoComposition sceneRecadreur = PhotoComposition(
  _photoIlot,
  SceneComposition(
    id: 'ilot',
    largeur: 1440,
    hauteur: 1087,
    pointInteret: Point(903, 470),
    attraits: {},
  ),
);

/// Avant / après « Le placer » : l'îlot au centre, puis sur le point fort
/// en haut à droite, l'horizon près de la ligne du haut (l'îlot est posé un
/// peu sous l'horizon). Cadres 3:2.
const Rectangle<double> cadreIlotCentre = Rectangle(378, 120, 1050, 700);
const Rectangle<double> cadreIlotTiers = Rectangle(203, 190, 1050, 700);

/// Lac et reflet des montagnes : le second avant / après.
const PhotoIllustration photoSymetrie = PhotoIllustration(
  fichier: 'outil7-symetrie-wp-5846af0fb9.jpg',
  largeur: 1440,
  hauteur: 1080,
  auteur: 'Clickflame Rank Any Site',
  page: 'https://wordpress.org/photos/photo/5846af0fb9/',
  description: _reflet,
);

/// Hauteur de la rive (l'axe du reflet) sur la photo du lac, en px.
const double axeSymetrie = 378;

/// Avant / après « symétrie » : la rive sur la ligne du haut (beaucoup de
/// cailloux), puis au milieu, entre les montagnes et leur reflet. Cadres 3:2.
const Rectangle<double> cadreSymetrieTiers = Rectangle(180, 138, 1080, 720);
const Rectangle<double> cadreSymetrieCentre = Rectangle(180, 18, 1080, 720);

/// Les manches du jeu « Où regarde-t-on ? ».
const List<PhotoComposition> manchesJeu = [
  PhotoComposition(
    PhotoIllustration(
      fichier: 'outil7-lignes-wp-7386ada62e.jpg',
      largeur: 1080,
      hauteur: 1440,
      auteur: 'chrismurillo06',
      page: 'https://wordpress.org/photos/photo/7386ada62e/',
      description: _ponton,
    ),
    SceneComposition(
      id: 'ponton',
      largeur: 1080,
      hauteur: 1440,
      pointInteret: Point(616, 907),
      attraits: {AttraitRegard.lignes},
    ),
    explication: _explicationPonton,
  ),
  PhotoComposition(
    PhotoIllustration(
      fichier: 'outil7-cadre-wp-3036b1e9b2.jpg',
      largeur: 1440,
      hauteur: 1080,
      auteur: 'CHiSA',
      page: 'https://wordpress.org/photos/photo/3036b1e9b2/',
      description: _arche,
    ),
    SceneComposition(
      id: 'arche',
      largeur: 1440,
      hauteur: 1080,
      pointInteret: Point(890, 440),
      attraits: {AttraitRegard.cadre, AttraitRegard.lumiere},
    ),
    explication: _explicationArche,
  ),
  PhotoComposition(
    PhotoIllustration(
      fichier: 'outil7-net-flou-wp-33669cdca1.jpg',
      largeur: 1080,
      hauteur: 1440,
      auteur: 'Marden Moraga',
      page: 'https://wordpress.org/photos/photo/33669cdca1/',
      description: _heliconia,
    ),
    SceneComposition(
      id: 'heliconia',
      largeur: 1080,
      hauteur: 1440,
      pointInteret: Point(540, 605),
      attraits: {AttraitRegard.nettete, AttraitRegard.couleur},
    ),
    explication: _explicationHeliconia,
  ),
];

/// Toutes les photos de l'outil 7, pour les crédits.
List<PhotoIllustration> get photosComposition => [
  sceneRecadreur.photo,
  photoSymetrie,
  for (final m in manchesJeu) m.photo,
];

// Descriptions des photos, dans la langue de l’appli.

String _ilot(Textes t) => t.photoIlot;

String _reflet(Textes t) => t.photoReflet;

String _ponton(Textes t) => t.photoPonton;

String _arche(Textes t) => t.photoArche;

String _heliconia(Textes t) => t.photoHeliconia;

// Réponses du jeu, dans la langue de l’appli.

String _explicationPonton(Textes t) => t.compoExplicationPonton;

String _explicationArche(Textes t) => t.compoExplicationArche;

String _explicationHeliconia(Textes t) => t.compoExplicationHeliconia;
