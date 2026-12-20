import 'dart:math';

import '../../calcul/composition.dart';
import '../../commun/photo_illustration.dart';

// Photos de l'outil 7 et leurs coordonnées, en pixels des fichiers intégrés
// (relevées sur les photos).

/// Une photo et sa scène : point d'intérêt, attraits, explication.
class PhotoComposition {
  const PhotoComposition(this.photo, this.scene);

  final PhotoIllustration photo;
  final SceneComposition scene;
}

const _photoIlot = PhotoIllustration(
  fichier: 'outil7-tiers-wp-2446b145bd.jpg',
  largeur: 1440,
  hauteur: 1087,
  auteur: 'andresper07',
  page: 'https://wordpress.org/photos/photo/2446b145bd/',
  description:
      'Un îlot rocheux coiffé d’un petit arbre, dans une mer agitée, '
      'sous un ciel bleu.',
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
    explication: 'L’îlot et son arbre, seuls au milieu de la mer.',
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
  description:
      'Des montagnes et leur reflet dans un lac calme, la rive caillouteuse '
      'au premier plan.',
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
      description:
          'Un ponton de bois qui s’avance sur un lac, sous un ciel bleu '
          'chargé de nuages.',
    ),
    SceneComposition(
      id: 'ponton',
      largeur: 1080,
      hauteur: 1440,
      pointInteret: Point(616, 907),
      attraits: {AttraitRegard.lignes},
      explication:
          'Les rambardes et les planches du ponton filent toutes vers son '
          'extrémité, au bord du lac : l’œil suit les lignes jusqu’au bout.',
    ),
  ),
  PhotoComposition(
    PhotoIllustration(
      fichier: 'outil7-cadre-wp-3036b1e9b2.jpg',
      largeur: 1440,
      hauteur: 1080,
      auteur: 'CHiSA',
      page: 'https://wordpress.org/photos/photo/3036b1e9b2/',
      description:
          'Une arche de roche sombre, ouverte sur la mer et le ciel, '
          'au bord de l’eau.',
    ),
    SceneComposition(
      id: 'arche',
      largeur: 1440,
      hauteur: 1080,
      pointInteret: Point(890, 440),
      attraits: {AttraitRegard.cadre, AttraitRegard.lumiere},
      explication:
          'L’arche sombre encadre la mer et le ciel : l’œil file vers la '
          'seule ouverture claire de la photo.',
    ),
  ),
  PhotoComposition(
    PhotoIllustration(
      fichier: 'outil7-net-flou-wp-33669cdca1.jpg',
      largeur: 1080,
      hauteur: 1440,
      auteur: 'Marden Moraga',
      page: 'https://wordpress.org/photos/photo/33669cdca1/',
      description:
          'Une fleur d’héliconia rouge, devant un feuillage vert '
          'très flou.',
    ),
    SceneComposition(
      id: 'heliconia',
      largeur: 1080,
      hauteur: 1440,
      pointInteret: Point(540, 605),
      attraits: {AttraitRegard.nettete, AttraitRegard.couleur},
      explication:
          'La fleur rouge est nette sur un fond vert flou : la netteté et '
          'la couleur vive la détachent du reste.',
    ),
  ),
];

/// Toutes les photos de l'outil 7, pour les crédits.
List<PhotoIllustration> get photosComposition => [
  sceneRecadreur.photo,
  photoSymetrie,
  for (final m in manchesJeu) m.photo,
];
