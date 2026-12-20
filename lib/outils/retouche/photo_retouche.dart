import '../../calcul/image_lineaire.dart';
import '../../calcul/raw.dart';
import '../../commun/photo_illustration.dart';
import 'image_substitution.dart';

export '../../commun/photo_illustration.dart' show PixelsPhoto;

/// Photo de l'outil 10 : un ciel clair et uni au-dessus d'une plage. Le
/// fichier est recadré en 3:2 (sable du bas retiré) pour l'aperçu.
const photoRetouche = PhotoIllustration(
  fichier: 'outil10-ciel-clair-wp-3496b228c1.jpg',
  largeur: 1440,
  hauteur: 960,
  auteur: 'Rashed Hossain',
  page: 'https://wordpress.org/photos/photo/3496b228c1/',
  description:
      'Plage à marée basse : un ciel pâle et uni au-dessus du sable ridé, '
      'une forêt à droite.',
);

/// Photo en linéaire, avec ses poussières du capteur.
ImageLineaire imagePhotoRetouche(PixelsPhoto photo) {
  final image = lineariserRgba8(photo.rgba, photo.largeur, photo.hauteur);
  ajouterPoussieres(image);
  return image;
}

Future<PixelsPhoto>? _photoChargee;

/// Lit et décode la photo à la taille de l'aperçu, une seule fois.
Future<PixelsPhoto> chargerPhotoRetouche() =>
    _photoChargee ??= decoderPhoto(photoRetouche, largeurApercu, hauteurApercu);
