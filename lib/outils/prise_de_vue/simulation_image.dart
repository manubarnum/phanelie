// Décodage, réduction et rendu des images de l'outil Prise de vue, avec le
// paquet image. Dart pur (aucun import Flutter) : ces fonctions tournent
// dans un isolate.

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../../calcul/traitement_image.dart';

/// Écart relatif maximal entre les rapports largeur/hauteur de la rafale
/// et de la photo pour appliquer à la rafale le masque de la photo (E12).
const double ecartCadreMax = 0.02;

/// Image du paquet image partageant les octets de [image].
img.Image versImage(ImageRgb image) => img.Image.fromBytes(
  width: image.largeur,
  height: image.hauteur,
  bytes: image.octets.buffer,
  bytesOffset: image.octets.offsetInBytes,
  numChannels: 3,
);

/// Copie RGB 8 bits d'une image du paquet image.
ImageRgb depuisImage(img.Image image) {
  final rgb = image.numChannels == 3 && image.bitsPerChannel == 8
      ? image
      : image.convert(numChannels: 3, format: img.Format.uint8);
  return ImageRgb(
    rgb.width,
    rgb.height,
    Uint8List.fromList(rgb.getBytes(order: img.ChannelOrder.rgb)),
  );
}

/// Copie de [image] dont le plus grand côté vaut au plus [cote] ; [image]
/// elle-même si elle est déjà assez petite.
ImageRgb reduire(ImageRgb image, int cote) {
  if (math.max(image.largeur, image.hauteur) <= cote) return image;
  final paysage = image.largeur >= image.hauteur;
  return depuisImage(
    img.copyResize(
      versImage(image),
      width: paysage ? cote : null,
      height: paysage ? null : cote,
      interpolation: img.Interpolation.average,
    ),
  );
}

/// Photo JPEG décodée et redressée selon son EXIF, réduite à [cote] si
/// donné. Lève [FormatException] si le JPEG est illisible.
ImageRgb decoderPhoto(Uint8List jpeg, {int? cote}) {
  final img.Image? image;
  try {
    image = img.decodeJpg(jpeg);
  } on img.ImageException catch (e) {
    throw FormatException('JPEG illisible : ${e.message}');
  }
  if (image == null) throw const FormatException('JPEG illisible');
  final rgb = depuisImage(img.bakeOrientation(image));
  return cote == null ? rgb : reduire(rgb, cote);
}

/// Vrai si une image [l1] × [h1] et une image [l2] × [h2] ont le même
/// rapport largeur/hauteur à [ecartCadreMax] près (E12).
bool memeCadre(int l1, int h1, int l2, int h2) =>
    ((l1 / h1) / (l2 / h2) - 1).abs() <= ecartCadreMax;

/// Simulation dans l'ordre d'un appareil : flou de l'arrière-plan
/// (optique, si [masque]), gain (exposition), grain (ISO), sur une copie de
/// [base] ; encodée en JPEG si [jpeg], sinon en BMP (rapide pour l'aperçu).
Uint8List rendreSimulation(
  ImageRgb base, {
  MasqueSujet? masque,
  double rayon = 0,
  double gain = 1,
  double grain = 0,
  required bool jpeg,
}) {
  final floue = masque == null || rayon <= 0
      ? base
      : flouterArrierePlan(base, masque, rayon);
  // Copie obligatoire : [floue] peut être [base] elle-même (pas de masque,
  // ou rayon de moins de 1 pixel), et le gain et le grain modifient l'image
  // sur place.
  final image = ImageRgb(
    floue.largeur,
    floue.hauteur,
    Uint8List.fromList(floue.octets),
  );
  if (gain != 1) appliquerGain(image, gain);
  if (grain > 0) ajouterGrain(image, grain);
  final sortie = versImage(image);
  return jpeg ? img.encodeJpg(sortie, quality: 92) : img.encodeBmp(sortie);
}
