import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/soleil.dart';
import 'package:phanelie/outils/heure_doree/frise_journee.dart';

import '../../commun/aide_widgets.dart';

/// Appel de dessin de la frise : méthode du canevas et ses arguments.
typedef Appel = ({Symbol methode, List<dynamic> arguments});

/// Frise du [jour] à Gournay-en-Bray, sur 360 dp de large.
Future<RenderObject> dessiner(
  WidgetTester tester, {
  required DateTime jour,
  DateTime? maintenant,
  ThemeData? theme,
}) async {
  final cr = creneaux(
    jour,
    lieuParDefaut.latitude,
    lieuParDefaut.longitude,
    decalageLieu: DateTime(jour.year, jour.month, jour.day, 12).timeZoneOffset,
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? themes['jour'],
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 360,
            child: FriseJournee(
              jour: jour,
              latitude: lieuParDefaut.latitude,
              longitude: lieuParDefaut.longitude,
              creneaux: cr,
              maintenant: maintenant,
            ),
          ),
        ),
      ),
    ),
  );
  return tester.renderObject(
    find.descendant(
      of: find.byType(FriseJournee),
      matching: find.byType(CustomPaint),
    ),
  );
}

/// Tous les appels de dessin de [dessin], dans l'ordre.
List<Appel> appels(RenderObject dessin) {
  final liste = <Appel>[];
  expect(
    dessin,
    paints..everything((methode, arguments) {
      liste.add((methode: methode, arguments: arguments));
      return true;
    }),
  );
  return liste;
}

/// Pinceau d'un appel `drawLine` ou `drawCircle` (dernier argument).
Paint pinceau(Appel a) => a.arguments.last as Paint;

/// Couleur du pinceau, en ARVB 8 bits : le pinceau la rend en flottants
/// simple précision, qu'on ne peut pas comparer avec `==`.
int couleur(Appel a) => pinceau(a).color.toARGB32();

void main() {
  // Changement d'heure : la frise couvre la journée entière, de 23 ou de
  // 25 heures, et ses graduations suivent l'heure du téléphone.
  for (final (jour, heures, attendu) in [
    (DateTime(2026, 3, 29), 23, 11 / 23),
    (DateTime(2026, 10, 25), 25, 13 / 25),
  ]) {
    testWidgets('jour de $heures h, le ${jour.day}/${jour.month} : « 12 h » '
        'à ${(attendu * 100).toStringAsFixed(1).replaceFirst('.', ',')} % de la '
        'largeur (§ 5)', (tester) async {
      final liste = appels(await dessiner(tester, jour: jour));
      // Graduations : traits de 4 sous la bande (de y = 68 à y = 72).
      final graduations = [
        for (final a in liste)
          if (a.methode == #drawLine &&
              (a.arguments[0] as Offset).dy == 68 &&
              (a.arguments[1] as Offset).dy == 72)
            (a.arguments[0] as Offset).dx,
      ];
      expect(graduations, hasLength(5));
      // Durée du jour dans le fuseau du poste : 23 ou 25 h en France.
      final minutesJour = DateTime(
        jour.year,
        jour.month,
        jour.day + 1,
      ).difference(jour).inMinutes;
      final midi =
          DateTime(
            jour.year,
            jour.month,
            jour.day,
            12,
          ).difference(jour).inMinutes /
          minutesJour;
      if (minutesJour == heures * 60) expect(midi, closeTo(attendu, 1e-9));
      expect(graduations[2] / 360, closeTo(midi, 1e-3));
      expect(graduations.last, closeTo(360, 1e-6));
    });
  }

  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    testWidgets('repères en encre fixe, or cerné ($nom, E4)', (tester) async {
      final liste = appels(
        await dessiner(
          tester,
          jour: DateTime(2026, 6, 21),
          maintenant: DateTime(2026, 6, 21, 21, 30),
          theme: theme,
        ),
      );
      final lignes = liste.where((a) => a.methode == #drawLine);
      // Contour du lever et du coucher : encre, même en thème nuit.
      final contours = liste.where(
        (a) =>
            a.methode == #drawCircle &&
            pinceau(a).style == PaintingStyle.stroke,
      );
      expect(contours, hasLength(2));
      for (final c in contours) {
        expect(couleur(c), encreFrise.toARGB32());
      }
      // Bords des deux créneaux d'heure dorée : quatre traits encre.
      expect(
        lignes.where(
          (a) =>
              pinceau(a).strokeWidth == 1 &&
              couleur(a) == encreFrise.toARGB32(),
        ),
        hasLength(4),
      );
      // « Maintenant » : trait encre de 5, crème de 2 par-dessus.
      final epais = lignes.where((a) => pinceau(a).strokeWidth == 5).toList();
      expect(epais, hasLength(1));
      expect(couleur(epais.single), encreFrise.toARGB32());
      final dessus = lignes.toList()[lignes.toList().indexOf(epais.single) + 1];
      expect(pinceau(dessus).strokeWidth, 2);
      expect(couleur(dessus), couleurJourFrise.toARGB32());
    });
  }
}
