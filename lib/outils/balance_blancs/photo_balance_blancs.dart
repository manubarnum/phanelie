// Photo de l'outil Balance des blancs et pixels mesurés par la pipette.

import 'dart:typed_data';

import '../../calcul/balance_blancs.dart';
import '../../calcul/raw.dart' show lineaireVersSrgb, srgbVersLineaire;
import '../../commun/lecture_memorisee.dart';
import '../../commun/photo_illustration.dart';
import '../../langues/langues.dart';

export '../../commun/photo_illustration.dart' show PixelsPhoto;

/// Photo de l'outil 4 : un bâtiment blanc et gris sous un ciel bleu, plein
/// de zones neutres pour la pipette. Le fichier est recadré en 3:2 (bas de
/// la photo retiré).
const photoBalanceBlancs = PhotoIllustration(
  fichier: 'outil4-neutres-wp-7276b2105d.jpg',
  largeur: 1440,
  hauteur: 960,
  auteur: 'Rashed Hossain',
  page: 'https://wordpress.org/photos/photo/7276b2105d/',
  description: _mosquee,
);

/// Photos de la pipette : la photo prise sous une lumière que l'appareil,
/// réglé sur soleil, ne compense pas. Le bâtiment est dehors, en plein
/// soleil : les noms disent la lumière, pas le lieu (décision 23).
enum PhotoPipette {
  chaude('Lumière chaude', 3600),
  froide('Lumière froide', 8000);

  const PhotoPipette(this.nom, this.lumiereK);

  final String nom;

  /// Lumière de la scène, en kelvins.
  final double lumiereK;

  /// Multiplicateurs de la dominante (appareil réglé sur soleil).
  Rvb get dominante =>
      coefficients(lumiereK, PrereglageLumiere.soleil.kelvin, 0);
}

/// Taille des pixels mesurés par la pipette.
const int largeurPixelsPipette = 300;
const int hauteurPixelsPipette = 200;

/// Pixels de [photo] (sRGB 8 bits) sous les multiplicateurs linéaires
/// [dominante], bornés au blanc comme dans un JPEG.
PixelsPhoto pixelsSousDominante(PixelsPhoto photo, Rvb dominante) {
  // Une table par canal : octet d'origine → octet sous la dominante.
  Uint8List table(double m) => Uint8List.fromList([
    for (var v = 0; v < 256; v++)
      (lineaireVersSrgb(srgbVersLineaire(v / 255) * m) * 255).round(),
  ]);
  final tables = [table(dominante.r), table(dominante.g), table(dominante.b)];
  final source = photo.rgba;
  final rgba = Uint8List(source.length);
  for (var p = 0; p < source.length; p += 4) {
    rgba[p] = tables[0][source[p]];
    rgba[p + 1] = tables[1][source[p + 1]];
    rgba[p + 2] = tables[2][source[p + 2]];
    rgba[p + 3] = 255;
  }
  return PixelsPhoto(rgba, photo.largeur, photo.hauteur);
}

final _photo = LectureMemorisee(
  () => decoderPhoto(
    photoBalanceBlancs,
    largeurPixelsPipette,
    hauteurPixelsPipette,
  ),
);

/// Lit et décode la photo à la taille de la pipette, une seule fois (de
/// nouveau après un échec).
Future<PixelsPhoto> chargerPhotoBalanceBlancs() => _photo();

// Descriptions des photos, dans la langue de l’appli.

String _mosquee(Textes t) => t.photoMosquee;
