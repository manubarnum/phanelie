import 'dart:math';

import 'package:flutter/material.dart';

import '../../calcul/balance_blancs.dart' show matriceAffichage;
import '../../calcul/collimateurs.dart';
import '../../calcul/developpement.dart';
import '../../calcul/image_lineaire.dart';
import '../../calcul/mesure_lumiere.dart';
import '../../calcul/raw.dart';
import '../../commun/lecture_memorisee.dart';
import '../../commun/photo_illustration.dart';
import 'scenes_mesure.dart';

/// Taille de lecture : un cadre y fait 360 px de large, assez pour la mesure
/// et l'histogramme.
const int largeurLecture = 518, hauteurLecture = 345;

final _statue = LectureMemorisee(
  () => decoderPhoto(photoStatue, largeurLecture, hauteurLecture),
);

/// Lit et décode la photo de la Découverte, une seule fois (de nouveau après
/// un échec).
Future<PixelsPhoto> chargerPhotoMesure() => _statue();

/// Ce que devient la photo prise avec un écart d'exposition ; parts de 0 à 1.
typedef RenduPhoto = ({Histogramme histogramme, double brulee, double bouchee});

/// Un cadre de la photo de la Découverte, prêt à être mesuré.
class CadreMesure {
  CadreMesure._(ImageLineaire photo, this.cadre)
    : _image = developper(
        photo,
        ReglagesDeveloppement(
          cadre: Rectangle(
            cadre.left / sceneStatue.largeur,
            cadre.top / sceneStatue.hauteur,
            cadre.width / sceneStatue.largeur,
            cadre.height / sceneStatue.hauteur,
          ),
        ),
      );

  /// En pixels du fichier.
  final Rectangle<double> cadre;

  final ImageLineaire _image;
  late final PlanLuminance _plan = PlanLuminance.depuis(_image);

  /// Ce que vise chaque collimateur : un petit cercle, de la taille du carré
  /// dessiné.
  late final List<Cible> points = _cibles(0.018);

  /// Ce que couvre le cercle du spot autour de chaque collimateur.
  late final List<Cible> cercles = _cibles(
    rayonSpot(cadre.width, cadre.height) / cadre.width,
  );

  List<Cible> _cibles(double rayon) => [
    for (final c in collimateurs)
      cibleVisee(_plan, c.x, c.y, rayon: rayon, seuil: seuilStatue),
  ];

  /// Luminance du cercle du spot autour du [collimateur].
  double luminance(int collimateur) => mesurer(
    _plan,
    ModeMesure.spot,
    collimateur,
    place: PlaceSpot.collimateur,
  );

  /// Écart d'exposition choisi par l'appareil, en tiers d'IL.
  int ecart(ModeMesure mode, int collimateur, PlaceSpot place) =>
      ecartMesure(mesurer(_plan, mode, collimateur, place: place));

  int? _ecartRendu;
  late RenduPhoto _rendu;

  /// La photo prise avec [ecart]. Le dernier résultat est gardé : il ne change
  /// qu'avec l'exposition.
  RenduPhoto rendu(int ecart) {
    if (ecart != _ecartRendu) {
      final parts = partsExtremes(_image, ecart);
      _rendu = (
        histogramme: histogramme(exposer(_image, ecart)),
        brulee: parts.brulee,
        bouchee: parts.bouchee,
      );
      _ecartRendu = ecart;
    }
    return _rendu;
  }
}

/// La photo de la Découverte, dans ses deux cadres.
class PhotoMesuree {
  factory PhotoMesuree(PixelsPhoto pixels) {
    final photo = lineariserRgba8(pixels.rgba, pixels.largeur, pixels.hauteur);
    CadreMesure cadrer(int collimateur) =>
        CadreMesure._(photo, sceneStatue.cadreSurSujet(collimateur));
    return PhotoMesuree._(
      cadrer(sceneStatue.collimateurDepart),
      cadrer(collimateurCentral),
    );
  }

  PhotoMesuree._(this.cadrage, this.visee);

  /// Le cadrage voulu, statue à gauche.
  final CadreMesure cadrage;

  /// Le cadre de la visée, statue au centre.
  final CadreMesure visee;

  late final double _statue = cadrage.luminance(sceneStatue.collimateurDepart);
  late final double _neige = cadrage.luminance(collimateurCentral);

  EtatSujet etatStatue(int ecart) => etatSujet(_statue, ecart);

  EtatSujet etatNeige(int ecart) => etatSujet(_neige, ecart);

  /// Écart au départ : mesure évaluative, collimateur sur la statue.
  late final int ecartDepart = cadrage.ecart(
    ModeMesure.evaluative,
    sceneStatue.collimateurDepart,
    PlaceSpot.centre,
  );
}

/// [photo], ou son [cadre] en pixels du fichier, prise avec un écart
/// d'exposition de [ecart] tiers d'IL. Rendu approché : le gain s'applique à
/// l'image codée en sRGB.
class PhotoExposee extends StatelessWidget {
  const PhotoExposee(this.photo, {super.key, required this.ecart, this.cadre});

  final PhotoIllustration photo;
  final int ecart;
  final Rectangle<double>? cadre;

  @override
  Widget build(BuildContext context) {
    final gain = gainTiers(ecart);
    return ColorFiltered(
      colorFilter: ColorFilter.matrix(
        matriceAffichage((r: gain, g: gain, b: gain)),
      ),
      child: PhotoRecadree(
        photo,
        cadre:
            cadre ??
            Rectangle(0, 0, photo.largeur.toDouble(), photo.hauteur.toDouble()),
      ),
    );
  }
}
