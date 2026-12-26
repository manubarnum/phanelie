import '../../commun/photo_illustration.dart';
import '../../langues/langues.dart';

/// Photo de l'outil 3 : un arbre au bord d'un lac, au centre de l'image,
/// que gardent tous les cadres. Le fichier est une bande 3:2 de la photo
/// d'origine (en portrait), centrée sur le tronc.
const photoCapteurs = PhotoIllustration(
  fichier: 'outil3-capteurs-wp-5436a15ca3.jpg',
  largeur: 1440,
  hauteur: 960,
  auteur: 'Tilak Bahadur Karki',
  page: 'https://wordpress.org/photos/photo/5436a15ca3/',
  description: _arbre,
);

// Descriptions des photos, dans la langue de l’appli.

String _arbre(Textes t) => t.photoArbre;
