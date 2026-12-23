import 'package:flutter/foundation.dart';

import '../../calcul/developpement.dart';
import '../../calcul/raw.dart';
import '../../commun/calcul_lourd.dart';
import '../../commun/photo_illustration.dart';
import 'images_substitution.dart';
import 'photos_developpement.dart';

/// Ce que l'isolate doit calculer. Ne contient que des données simples.
@immutable
class DemandeDeveloppement {
  const DemandeDeveloppement({
    required this.reglages,
    this.jpeg = false,
    this.grande = false,
    this.photo,
  });

  final ReglagesDeveloppement reglages;

  /// Vrai : la photo est d'abord réduite à un JPEG 8 bits écrêté (courbe
  /// sRGB, puis 8 bits, comme un vrai JPEG sans compression).
  final bool jpeg;

  /// Vrai : calcul en grande taille ; sinon aperçu.
  final bool grande;

  /// Photo décodée à la bonne taille ; sans photo, l'image de substitution.
  final PixelsPhoto? photo;
}

/// Pixels RVBA à afficher et histogramme de l'image développée.
class ResultatDeveloppement {
  const ResultatDeveloppement({
    required this.rgba,
    required this.largeur,
    required this.hauteur,
    required this.histogramme,
  });

  final Uint8List rgba;
  final int largeur, hauteur;
  final Histogramme histogramme;
}

/// Développe la photo. Fonction de premier niveau, pour `compute`.
ResultatDeveloppement calculerDeveloppement(DemandeDeveloppement d) {
  final photo = d.photo;
  var image = photo != null
      ? imagePhotoDeveloppement(photo)
      : d.grande
      ? imageSubstitutionDeveloppement(
          largeur: largeurGrande,
          hauteur: hauteurGrande,
        )
      : imageSubstitutionDeveloppement();
  // Les 8 bits se comptent après la courbe sRGB, comme dans un JPEG : les
  // ombres gardent leurs 64 premiers niveaux.
  if (d.jpeg) image = lineariser(quantifier(appliquerGamma(image), 8));
  final sortie = developper(image, d.reglages);
  return ResultatDeveloppement(
    rgba: versRgba8Srgb(sortie),
    largeur: sortie.largeur,
    hauteur: sortie.hauteur,
    histogramme: histogramme(sortie),
  );
}

/// [calculerDeveloppement] dans un isolate, sur la photo intégrée.
Future<ResultatDeveloppement> developperEnIsolate(
  DemandeDeveloppement d,
) async {
  final photo = d.photo ?? await chargerPhotoDeveloppement(grande: d.grande);
  return calculerSansFiger(
    calculerDeveloppement,
    DemandeDeveloppement(
      reglages: d.reglages,
      jpeg: d.jpeg,
      grande: d.grande,
      photo: photo,
    ),
  );
}
