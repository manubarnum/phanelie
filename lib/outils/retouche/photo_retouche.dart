import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../../calcul/image_lineaire.dart';
import '../../calcul/raw.dart';
import '../../commun/photo_illustration.dart';
import 'image_substitution.dart';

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

/// Pixels RVBA (sRGB) de la photo, à la taille de l'aperçu. Données simples,
/// envoyées à l'isolate de calcul.
class PixelsPhoto {
  const PixelsPhoto(this.rgba, this.largeur, this.hauteur);

  final Uint8List rgba;
  final int largeur, hauteur;
}

/// Photo en linéaire, avec ses poussières du capteur.
ImageLineaire imagePhotoRetouche(PixelsPhoto photo) {
  // 256 valeurs possibles par canal : une table évite une puissance par
  // valeur.
  final table = Float32List.fromList([
    for (var v = 0; v < 256; v++) srgbVersLineaire(v / 255),
  ]);
  final n = photo.largeur * photo.hauteur;
  final d = Float32List(n * 3);
  for (var p = 0; p < n; p++) {
    d[p * 3] = table[photo.rgba[p * 4]];
    d[p * 3 + 1] = table[photo.rgba[p * 4 + 1]];
    d[p * 3 + 2] = table[photo.rgba[p * 4 + 2]];
  }
  final image = ImageLineaire(
    largeur: photo.largeur,
    hauteur: photo.hauteur,
    donnees: d,
  );
  ajouterPoussieres(image);
  return image;
}

Future<PixelsPhoto>? _photoChargee;

/// Lit et décode la photo à la taille de l'aperçu, une seule fois.
Future<PixelsPhoto> chargerPhotoRetouche() => _photoChargee ??= _charger();

Future<PixelsPhoto> _charger() async {
  final octets = await rootBundle.load(photoRetouche.chemin);
  final codec = await ui.instantiateImageCodec(
    octets.buffer.asUint8List(octets.offsetInBytes, octets.lengthInBytes),
    targetWidth: largeurApercu,
    targetHeight: hauteurApercu,
  );
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  final pixels = await image.toByteData();
  image.dispose();
  return PixelsPhoto(
    pixels!.buffer.asUint8List(),
    largeurApercu,
    hauteurApercu,
  );
}
