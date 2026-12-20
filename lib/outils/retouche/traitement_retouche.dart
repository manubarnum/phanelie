import 'package:flutter/foundation.dart';

import '../../calcul/image_lineaire.dart';
import '../../calcul/raw.dart';
import '../../calcul/retouche.dart';
import 'image_substitution.dart';

/// Ce que l'isolate doit calculer : la liste des opérations à rejouer sur la
/// photo de substitution. Ne contient que des données simples.
@immutable
class DemandeRetouche {
  const DemandeRetouche(this.operations);

  final List<Retouche> operations;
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

/// Rejoue les opérations sur la photo de substitution, puis applique le
/// gamma d'affichage. Fonction de premier niveau, pour `compute`.
ResultatRetouche calculerRetouche(DemandeRetouche d) {
  final sortie = appliquerRetouches(imageSubstitutionRetouche(), d.operations);
  return ResultatRetouche(
    rgba: versRgba8(appliquerGamma(sortie)),
    largeur: sortie.largeur,
    hauteur: sortie.hauteur,
  );
}

/// [calculerRetouche] dans un isolate.
Future<ResultatRetouche> retoucherEnIsolate(DemandeRetouche d) =>
    compute(calculerRetouche, d);
