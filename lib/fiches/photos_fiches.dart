import '../calcul/identifiants.dart';
import '../commun/photo_illustration.dart';

/// Photos d'illustration des fiches « Par sujet ».
const Map<FicheSujetId, List<PhotoIllustration>> photosFiches = {
  FicheSujetId.portrait: [
    PhotoIllustration(
      fichier: 'fiche-portrait-emmanuel-enkirche.jpg',
      largeur: 1440,
      hauteur: 960,
      auteur: 'Emmanuel Enkirche',
      description:
          'Portrait en buste, de face : le visage et les lunettes sont nets, '
          'l’arbre et la campagne derrière sont flous.',
      licence: LicencePhoto.reservee,
    ),
  ],
  FicheSujetId.paysage: [
    PhotoIllustration(
      fichier: 'fiche-paysage-wp-7736a68302.jpg',
      largeur: 1080,
      hauteur: 1440,
      auteur: 'dumanag',
      page: 'https://wordpress.org/photos/photo/7736a68302/',
      description:
          'Plaine herbeuse semée d’arbres sous un ciel bleu nuageux, '
          'collines au loin, galets au premier plan.',
    ),
  ],
  FicheSujetId.sportAction: [
    PhotoIllustration(
      fichier: 'fiche-sport-unsplash-4ShE4r_WHgM.jpg',
      largeur: 1440,
      hauteur: 960,
      auteur: 'Guy Kawasaki',
      page:
          'https://unsplash.com/photos/silhouette-photography-of-man-surfing-'
          'on-body-of-water-4ShE4r_WHgM',
      description:
          'Surfeur en silhouette à contre-jour, bras écartés, dans une gerbe '
          'd’eau aux gouttes figées.',
      licence: LicencePhoto.unsplash,
    ),
  ],
  FicheSujetId.animaux: [
    PhotoIllustration(
      fichier: 'fiche-animaux-wp-7416a2af01.jpg',
      largeur: 1440,
      hauteur: 960,
      auteur: 'Nilesh Shiragave',
      page: 'https://wordpress.org/photos/photo/7416a2af01/',
      description:
          'Faucon posé sur un rocher parmi des fleurs violettes, '
          'devant un fond flou.',
    ),
  ],
  FicheSujetId.macro: [
    PhotoIllustration(
      fichier: 'fiche-macro-wp-2156af58c2.jpg',
      largeur: 1440,
      hauteur: 809,
      auteur: 'Mutebi Ivan Junior',
      page: 'https://wordpress.org/photos/photo/2156af58c2/',
      description:
          'Gros plan sur une petite fleur rose en boule, '
          'entourée de feuilles vertes.',
    ),
  ],
  FicheSujetId.nuitEtoiles: [
    PhotoIllustration(
      fichier: 'fiche-nuit-unsplash-KtlTvi8leYQ.jpg',
      largeur: 1440,
      hauteur: 960,
      auteur: 'Casey Horner',
      page: 'https://unsplash.com/photos/starry-night-KtlTvi8leYQ',
      description:
          'Voie lactée au-dessus d’une vallée, entre des montagnes en ombre '
          'chinoise.',
      licence: LicencePhoto.unsplash,
    ),
  ],
  FicheSujetId.architecture: [
    PhotoIllustration(
      fichier: 'fiche-architecture-wp-3966a9f261.jpg',
      largeur: 1396,
      hauteur: 1440,
      auteur: 'Silvia Fernanda Marin Giraldo',
      page: 'https://wordpress.org/photos/photo/3966a9f261/',
      description:
          'Dôme de la cathédrale Saint-Paul de Londres sous un ciel bleu, '
          'entre un immeuble de brique et une passerelle métallique.',
    ),
  ],
  FicheSujetId.photoDeRue: [
    PhotoIllustration(
      fichier: 'fiche-rue-wp-77668d4732.jpg',
      largeur: 1080,
      hauteur: 1440,
      auteur: 'Michelle Frechette',
      page: 'https://wordpress.org/photos/photo/77668d4732/',
      description:
          'Rue pavée d’Amsterdam à l’heure bleue : passants, terrasses '
          'éclairées et façades de brique.',
    ),
  ],
  FicheSujetId.filePoseLongue: [
    PhotoIllustration(
      fichier: 'fiche-file-unsplash-EN_oH27Zu-w.jpg',
      largeur: 1440,
      hauteur: 960,
      auteur: 'Marcel Strauß',
      page:
          'https://unsplash.com/photos/panning-photography-of-vehicle-'
          'EN_oH27Zu-w',
      description:
          'Voiture noire en filé : l’avant est net, la rue et la camionnette '
          'derrière elle s’étirent en traînées.',
      licence: LicencePhoto.unsplash,
    ),
    PhotoIllustration(
      fichier: 'fiche-pose-longue-wp-267681435b.jpg',
      largeur: 1080,
      hauteur: 1440,
      auteur: 'abhilashph',
      page: 'https://wordpress.org/photos/photo/267681435b/',
      description:
          'Cascade sur des rochers : l’eau forme un voile blanc soyeux, '
          'les pierres restent nettes.',
    ),
  ],
};
