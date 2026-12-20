import '../calcul/identifiants.dart';
import '../commun/photo_illustration.dart';

/// Photos d'illustration des fiches « Par sujet ». Une fiche sans photo n'en
/// affiche pas (portrait : photo à venir). « Filé et pose longue » n'a que
/// la pose longue : aucune photo CC0 de filé trouvée.
const Map<FicheSujetId, List<PhotoIllustration>> photosFiches = {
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
      fichier: 'fiche-sport-wp-948679a7ac.jpg',
      largeur: 1440,
      hauteur: 960,
      auteur: 'Pablo Moratinos',
      page: 'https://wordpress.org/photos/photo/948679a7ac/',
      description:
          'Match de football féminin : la gardienne plonge sur le ballon '
          'devant son but, entourée de joueuses.',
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
      fichier: 'fiche-nuit-wp-5856af2a45.jpg',
      largeur: 1440,
      hauteur: 778,
      auteur: 'Clickflame.com et Anthony Limpert',
      page: 'https://wordpress.org/photos/photo/5856af2a45/',
      description:
          'Lune voilée de nuages au-dessus d’un lac, la nuit ; '
          'les rives boisées en silhouette.',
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
