// Les entrées de « À savoir », en bas d'un outil. Dart pur : les textes d'un
// outil se testent sans Flutter.

import 'typographie.dart';

const String titreASavoir = 'À savoir';

/// Une entrée : le [titre], en gras, finit par deux-points ; le [texte] suit.
typedef PointASavoir = ({String titre, String texte});

/// Les entrées (titre, texte) de [points], typographiées.
List<PointASavoir> pointsASavoir(List<(String, String)> points) => [
  for (final (titre, texte) in points)
    (titre: typographier('$titre : '), texte: typographier(texte)),
];
