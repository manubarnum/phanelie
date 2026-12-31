import '../calcul/identifiants.dart';
import '../commun/photo_illustration.dart';
import '../langues/langues.dart';

/// Photos d'illustration des fiches « Par sujet ».
const Map<FicheSujetId, List<PhotoIllustration>> photosFiches = {
  FicheSujetId.portrait: [
    PhotoIllustration(
      fichier: 'fiche-portrait-emmanuel-enkirche.jpg',
      largeur: 1440,
      hauteur: 960,
      auteur: 'Emmanuel Enkirche',
      description: _portrait,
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
      description: _paysage,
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
      description: _surfeur,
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
      description: _faucon,
    ),
  ],
  FicheSujetId.macro: [
    PhotoIllustration(
      fichier: 'fiche-macro-wp-2156af58c2.jpg',
      largeur: 1440,
      hauteur: 809,
      auteur: 'Mutebi Ivan Junior',
      page: 'https://wordpress.org/photos/photo/2156af58c2/',
      description: _fleur,
    ),
  ],
  FicheSujetId.nuitEtoiles: [
    PhotoIllustration(
      fichier: 'fiche-nuit-unsplash-KtlTvi8leYQ.jpg',
      largeur: 1440,
      hauteur: 960,
      auteur: 'Casey Horner',
      page: 'https://unsplash.com/photos/starry-night-KtlTvi8leYQ',
      description: _voieLactee,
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
      description: _cathedrale,
    ),
  ],
  FicheSujetId.photoDeRue: [
    PhotoIllustration(
      fichier: 'fiche-rue-wp-77668d4732.jpg',
      largeur: 1080,
      hauteur: 1440,
      auteur: 'Michelle Frechette',
      page: 'https://wordpress.org/photos/photo/77668d4732/',
      description: _rue,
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
      description: _voiture,
      licence: LicencePhoto.unsplash,
    ),
    PhotoIllustration(
      fichier: 'fiche-pose-longue-wp-267681435b.jpg',
      largeur: 1080,
      hauteur: 1440,
      auteur: 'abhilashph',
      page: 'https://wordpress.org/photos/photo/267681435b/',
      description: _cascade,
    ),
  ],
  FicheSujetId.natureMorte: [
    PhotoIllustration(
      fichier: 'fiche-nature-morte-unsplash-f6UNiOH7uBo.jpg',
      largeur: 1440,
      hauteur: 960,
      auteur: 'Sixteen Miles Out',
      page:
          'https://unsplash.com/photos/two-coffee-cups-sitting-on-top-of-a-'
          'wooden-table-f6UNiOH7uBo',
      description: _tasses,
      licence: LicencePhoto.unsplash,
    ),
  ],
};

// Descriptions des photos, dans la langue de l’appli.

String _portrait(Textes t) => t.photoPortrait;

String _paysage(Textes t) => t.photoPaysage;

String _surfeur(Textes t) => t.photoSurfeur;

String _faucon(Textes t) => t.photoFaucon;

String _fleur(Textes t) => t.photoFleur;

String _voieLactee(Textes t) => t.photoVoieLactee;

String _cathedrale(Textes t) => t.photoCathedrale;

String _rue(Textes t) => t.photoRue;

String _voiture(Textes t) => t.photoVoiture;

String _cascade(Textes t) => t.photoCascade;

String _tasses(Textes t) => t.photoTasses;
