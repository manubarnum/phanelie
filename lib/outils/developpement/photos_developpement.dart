import 'dart:math';
import 'dart:typed_data';

import '../../calcul/developpement.dart';
import '../../calcul/image_lineaire.dart';
import '../../calcul/raw.dart';
import '../../commun/lecture_memorisee.dart';
import '../../commun/photo_illustration.dart';
import '../../langues/langues.dart';
import 'images_substitution.dart';

/// Photo de l'outil 9 : un ciel de contre-jour, des arbres en silhouette.
/// Le fichier est recadré en 3:2 (bas de la photo d'origine).
const photoDeveloppement = PhotoIllustration(
  fichier: 'outil9-contre-jour-wp-706af0ae93.jpg',
  largeur: 1440,
  hauteur: 960,
  auteur: 'mrahat9',
  page: 'https://wordpress.org/photos/photo/706af0ae93/',
  description: _soleilVoile,
);

/// Photo des verticales fuyantes (page Recadrage).
const photoVerticales = PhotoIllustration(
  fichier: 'outil9-verticales-wp-5696ac096c.jpg',
  largeur: 1440,
  hauteur: 1440,
  auteur: 'gavande1',
  page: 'https://wordpress.org/photos/photo/5696ac096c/',
  description: _eglise,
);

/// Correction de la photo des verticales : point de fuite relevé sur la
/// photo, au croisement d'une gouttière et de l'arête d'un mur.
const redressementPhotoVerticales = RedressementVerticales(
  xFuite: 918,
  distance: 2235,
  hauteur: 1440,
);

/// Le « RAW » simulé est exposé 2 tiers d'IL plus haut que le JPEG : les
/// nuages les plus clairs dépassent le blanc, mais restent récupérables.
const int gainRawTiers = 2;

/// Amplitude du bruit ajouté (linéaire) : visible dans les ombres
/// éclaircies.
const double bruitRaw = 0.012;

/// Défauts de la prise de vue simulés sur la photo, que les étapes 1 et 2
/// corrigent : horizon penché de 2,5° et légère distorsion en barillet
/// (décision 14). « Redresser » à +2,5° et « Distorsion » à +0,1 les
/// effacent.
const defautsPhotoDeveloppement = ReglagesDeveloppement(
  angleDeg: -2.5,
  distorsion: -0.1,
);

/// « RAW » simulé à partir de la photo : linéaire, penché et distordu
/// ([defautsPhotoDeveloppement]), exposé de [gainRawTiers], vignetage de
/// l'objectif, bruit, quantifié sur 14 bits.
ImageLineaire imagePhotoDeveloppement(PixelsPhoto photo) {
  final l = photo.largeur, h = photo.hauteur;
  final d = developper(
    lineariserRgba8(photo.rgba, l, h),
    defautsPhotoDeveloppement,
  ).donnees;
  final gain = gainTiers(gainRawTiers);
  final hasard = Random(42);
  final sortie = Float32List(d.length);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < l; x++) {
      // Vignetage, comme sur l'image de substitution.
      final dx = (x + 0.5) / l - 0.5, dy = (y + 0.5) / h - 0.5;
      final vignette = 1 - 0.35 * (dx * dx + dy * dy) / 0.5;
      final p = (y * l + x) * 3;
      for (var c = 0; c < 3; c++) {
        final bruit = (hasard.nextDouble() - 0.5) * bruitRaw;
        sortie[p + c] = max(0, d[p + c] * gain * vignette + bruit);
      }
    }
  }
  return quantifier(
    ImageLineaire(largeur: l, hauteur: h, donnees: sortie),
    14,
    blanc: blancRaw,
  );
}

final _apercu = LectureMemorisee(
  () => decoderPhoto(photoDeveloppement, largeurApercu, hauteurApercu),
);
final _grande = LectureMemorisee(
  () => decoderPhoto(photoDeveloppement, largeurGrande, hauteurGrande),
);

/// Lit et décode la photo, à la taille de l'aperçu ou en grand, une fois
/// (de nouveau après un échec).
Future<PixelsPhoto> chargerPhotoDeveloppement({bool grande = false}) =>
    grande ? _grande() : _apercu();

// Descriptions des photos, dans la langue de l’appli.

String _soleilVoile(Textes t) => t.photoSoleilVoile;

String _eglise(Textes t) => t.photoEglise;
