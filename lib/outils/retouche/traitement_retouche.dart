import 'package:flutter/foundation.dart';

import '../../calcul/raw.dart';
import '../../calcul/retouche.dart';
import '../../commun/calcul_lourd.dart';
import 'image_substitution.dart';
import 'photo_retouche.dart';

/// Ce que l'isolate doit calculer : la liste des opérations à rejouer sur la
/// photo (sans photo : l'image de substitution). Ne contient que des données
/// simples.
@immutable
class DemandeRetouche {
  const DemandeRetouche(this.operations, {this.photo});

  final List<Retouche> operations;
  final PixelsPhoto? photo;
}

/// Pixels RVBA à afficher.
class ResultatRetouche {
  const ResultatRetouche({
    required this.rgba,
    required this.largeur,
    required this.hauteur,
  });

  final Uint8List rgba;
  final int largeur, hauteur;
}

/// Rejoue les opérations sur la photo, puis applique le gamma d'affichage
/// par la table partagée de `raw.dart` (65 ms gagnés par calcul).
/// Fonction de premier niveau, pour `compute`.
ResultatRetouche calculerRetouche(DemandeRetouche d) {
  final photo = d.photo;
  final base = photo == null
      ? imageSubstitutionRetouche()
      : imagePhotoRetouche(photo);
  final sortie = appliquerRetouches(base, d.operations);
  return ResultatRetouche(
    rgba: versRgba8Srgb(sortie),
    largeur: sortie.largeur,
    hauteur: sortie.hauteur,
  );
}

/// [calculerRetouche] dans un isolate, sur la photo intégrée.
Future<ResultatRetouche> retoucherEnIsolate(DemandeRetouche d) async {
  final photo = d.photo ?? await chargerPhotoRetouche();
  return calculerSansFiger(
    calculerRetouche,
    DemandeRetouche(d.operations, photo: photo),
  );
}
