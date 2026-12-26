// Les entrées de « À savoir » et de « Voir aussi », en bas d'un outil. Dart
// pur : les textes d'un outil se testent sans Flutter.

import '../calcul/identifiants.dart';
import '../calcul/prereglage.dart';
import '../langues/langues.dart';
import '../langues/textes_calcul.dart';
import 'typographie.dart';

/// Une entrée : le [titre], en gras, finit par deux-points ; le [texte] suit.
typedef PointASavoir = ({String titre, String texte});

/// Les entrées (titre, texte) de [points], typographiées.
List<PointASavoir> pointsASavoir(Textes t, List<(String, String)> points) => [
  for (final (titre, texte) in points)
    (
      titre:
          '${typographier(t.aSavoirEntree(titre: titre), langue: t.langue)} ',
      texte: typographier(texte, langue: t.langue),
    ),
];

/// Un lien vers un autre [outil] : son [apport], ce qu'on y trouve, et l'état
/// dans lequel il s'ouvre.
typedef VoirAussi = ({OutilId outil, String apport, Prereglage? prereglage});

/// « Exposition : régler l'ouverture ».
String texteVoirAussi(Textes t, VoirAussi lien) => typographier(
  t.voirAussiLien(outil: nomOutil(t, lien.outil), apport: lien.apport),
  langue: t.langue,
);
