import 'package:flutter/foundation.dart';

import '../../calcul/developpement.dart';
import '../../calcul/image_lineaire.dart';
import '../../calcul/raw.dart';
import 'images_substitution.dart';

/// Ce que l'isolate doit calculer. Ne contient que des données simples.
@immutable
class DemandeDeveloppement {
  const DemandeDeveloppement({
    required this.reglages,
    this.jpeg = false,
    this.grande = false,
  });

  final ReglagesDeveloppement reglages;

  /// Vrai : la photo est d'abord réduite à un JPEG 8 bits écrêté.
  final bool jpeg;

  /// Vrai : calcul en grande taille ; sinon aperçu.
  final bool grande;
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

/// Développe la photo de substitution. Fonction de premier niveau, pour
/// `compute`.
ResultatDeveloppement calculerDeveloppement(DemandeDeveloppement d) {
  var image = d.grande
      ? imageSubstitutionDeveloppement(
          largeur: largeurGrande,
          hauteur: hauteurGrande,
        )
      : imageSubstitutionDeveloppement();
  if (d.jpeg) image = quantifier(image, 8);
  final sortie = developper(image, d.reglages);
  return ResultatDeveloppement(
    rgba: versRgba8(appliquerGamma(sortie)),
    largeur: sortie.largeur,
    hauteur: sortie.hauteur,
    histogramme: histogramme(sortie),
  );
}

/// [calculerDeveloppement] dans un isolate.
Future<ResultatDeveloppement> developperEnIsolate(DemandeDeveloppement d) =>
    compute(calculerDeveloppement, d);
