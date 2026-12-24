// Les entrées de « À savoir » et de « Voir aussi », en bas d'un outil. Dart
// pur : les textes d'un outil se testent sans Flutter.

import '../calcul/identifiants.dart';
import '../calcul/prereglage.dart';
import 'typographie.dart';

const String titreASavoir = 'À savoir';

/// Une entrée : le [titre], en gras, finit par deux-points ; le [texte] suit.
typedef PointASavoir = ({String titre, String texte});

/// Les entrées (titre, texte) de [points], typographiées.
List<PointASavoir> pointsASavoir(List<(String, String)> points) => [
  for (final (titre, texte) in points)
    (titre: typographier('$titre : '), texte: typographier(texte)),
];

const String titreVoirAussi = 'Voir aussi';

/// Un lien vers un autre [outil] : son [apport], ce qu'on y trouve, et l'état
/// dans lequel il s'ouvre.
typedef VoirAussi = ({OutilId outil, String apport, Prereglage? prereglage});

/// « Exposition : régler l'ouverture ».
String texteVoirAussi(VoirAussi lien) {
  final nom = outils.firstWhere((o) => o.id == lien.outil).nom;
  return typographier('$nom : ${lien.apport}');
}
