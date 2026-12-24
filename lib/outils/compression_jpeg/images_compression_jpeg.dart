import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../../calcul/compression_jpeg.dart';
import '../../calcul/identifiants.dart';
import '../../calcul/image_lineaire.dart';
import '../../calcul/raw.dart';
import '../../commun/lecture_memorisee.dart';
import '../../commun/photo_illustration.dart';
import '../../fiches/photos_fiches.dart';

/// Dossier des images de l'outil, à part des photos d'illustration.
///
/// Ne jamais recompresser ni optimiser ces fichiers : leurs défauts sont le
/// contenu de l'outil.
const String dossierCompression = 'assets/images/compression';

/// Côté de l'extrait, en pixels.
const int coteCompression = 160;

const _base = '$dossierCompression/outil13-faucon-wp-7416a2af01';

/// L'extrait d'origine, bien exposé et sans perte : il sert à simuler le RAW.
const String cheminScene = '$_base.png';

/// Le JPEG de la prise sombre, à la compression [n].
String cheminJpeg(NiveauCompression n) => '$_base-sombre-${n.name}.jpg';

/// Photo d'où vient l'extrait (fiche Animaux) : auteur et page à créditer.
final PhotoIllustration photoSourceCompression =
    photosFiches[FicheSujetId.animaux]!.single;

/// Images décodées, linéaires.
typedef ImagesCompression = ({
  ImageLineaire scene,
  Map<NiveauCompression, ImageLineaire> jpeg,
});

final _images = LectureMemorisee(_lireImages);

/// Lit et décode les images, une seule fois (de nouveau après un échec).
Future<ImagesCompression> chargerImagesCompression() => _images();

Future<ImagesCompression> _lireImages() async => (
  scene: await _decoder(cheminScene),
  jpeg: {
    for (final n in NiveauCompression.values) n: await _decoder(cheminJpeg(n)),
  },
);

Future<ImageLineaire> _decoder(String chemin) async {
  final octets = await rootBundle.load(chemin);
  final codec = await ui.instantiateImageCodec(
    octets.buffer.asUint8List(octets.offsetInBytes, octets.lengthInBytes),
  );
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  final pixels = await image.toByteData();
  final lineaire = lineariserRgba8(
    pixels!.buffer.asUint8List(),
    image.width,
    image.height,
  );
  image.dispose();
  return lineaire;
}
