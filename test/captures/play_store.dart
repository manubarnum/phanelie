// Captures de la fiche Play Store, dans une langue : huit images de
// 1 080 × 1 920 px, une légende au-dessus de chaque écran. Sans le suffixe
// `_test`, ce fichier ne fait pas partie de la suite ordinaire. Sous Linux :
//
//   LANGUE=en CAPTURES=/chemin/en flutter test --no-pub \
//     test/captures/play_store.dart
//
// Règles de Google suivies ici : écrans réels de l'appli, 9:16, sans
// transparence, légende sur moins de 20 % de l'image, ni appel à l'action, ni
// prix, ni classement. Photos montrées : CC0 seulement, donc ni la voiture du
// filé (logo du constructeur visible), ni les photos d'Emmanuel Enkirche.

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/boussole.dart';
import 'package:phanelie/commun/cles_preferences.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/langues/genere/textes.dart';
import 'package:phanelie/langues/langues_proposees.dart';
import 'package:phanelie/outils/heure_doree/ecran_heure_doree.dart';
import 'package:phanelie/outils/parcours/donnees_parcours.dart';
import 'package:phanelie/theme/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../commun/aide_widgets.dart';
import '../commun/donnees_reelles.dart';
import '../commun/ecrans.dart';

final Directory sortie = Directory(
  Platform.environment['CAPTURES'] ?? 'build/play_store',
);
final Langue langue =
    langueDeCode(Platform.environment['LANGUE'], languesTraduites) ?? Langue.fr;

/// Taille de l'écran simulé (dp), légende comprise : × 2,5 = 1 080 × 1 920.
const Size taille = Size(432, 768);
const double densite = 2.5;

/// Hauteur de la légende : 15 % de l'image.
const double hauteurLegende = 114;

/// Captures, dans l'ordre de la fiche : écran, thème et légende.
const List<(String, bool nuit, Map<Langue, String>)> captures = [
  (
    'outil-exposition',
    false,
    {
      Langue.fr: 'Changez un réglage, voyez ce qu’il change',
      Langue.en: 'Change a setting, see what it changes',
    },
  ),
  (
    'outil-profondeurChamp',
    false,
    {
      Langue.fr: 'Sachez ce qui sera net, et ce qui sera flou',
      Langue.en: 'Know what will be sharp, and what will blur',
    },
  ),
  (
    'outil-collimateurs-defi',
    false,
    {
      Langue.fr: 'Choisissez où faire la mise au point',
      Langue.en: 'Choose where to focus',
    },
  ),
  (
    'outil-mesureLumiere-contreJour',
    true,
    {
      Langue.fr: 'Réussissez vos photos à contre-jour',
      Langue.en: 'Handle backlit subjects',
    },
  ),
  (
    'heure-doree',
    false,
    {
      Langue.fr: 'Trouvez l’heure de la belle lumière',
      Langue.en: 'Find the hours of beautiful light',
    },
  ),
  (
    'outil-developpement-exposition',
    true,
    {
      Langue.fr: 'Développez un RAW, étape par étape',
      Langue.en: 'Develop a RAW file, step by step',
    },
  ),
  (
    'fiche-animaux',
    false,
    {
      Langue.fr: 'Partez avec les bons réglages pour chaque sujet',
      Langue.en: 'Start with the right settings for each subject',
    },
  ),
  (
    'parcours-triangleExposition',
    false,
    {
      Langue.fr: 'Apprenez en douze étapes, quiz compris',
      Langue.en: 'Learn in twelve steps, with quizzes',
    },
  ),
];

/// Appuis sur « + » (ou sur « − » si négatif) avant la capture : à zéro, ces
/// deux réglages ne montreraient aucun effet.
const Map<String, int> appuis = {
  'outil-mesureLumiere-contreJour': 5,
  'outil-developpement-exposition': -4,
};

/// Heure dorée d'une grande ville : la fiche s'adresse à toute l'Europe.
Widget _heureDoree() => EcranHeureDoree(
  horloge: () => DateTime(2026, 6, 21, 10),
  lectures: ({required latitude, required longitude}) =>
      Stream.value(LectureBoussole.indisponible),
);

const Map<String, Object> _amsterdam = {
  'nom': 'Amsterdam',
  'latitude': 52.37,
  'longitude': 4.89,
  'pays': 'NL',
  'fuseau': 'Europe/Amsterdam',
};

void main() {
  sortie.createSync(recursive: true);
  final fiches = fichesReelles(langue: langue);
  final parcours = DonneesParcours(
    etapes: etapesReelles(langue: langue),
    fiches: fiches,
  );

  setUpAll(() => chargerDonnees(langue: langue));
  setUp(reinitialiser);

  for (final (i, (nom, nuit, legendes)) in captures.indexed) {
    testWidgets(nom, (tester) async {
      SharedPreferences.setMockInitialValues({
        ClesPreferences.heureDoreeDernierLieu: jsonEncode(_amsterdam),
      });
      await chargerPolices(tester);
      await tester.runAsync(
        () => (FontLoader(
          'MaterialIcons',
        )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load(),
      );
      addTearDown(tester.view.reset);
      tester.view
        ..devicePixelRatio = densite
        ..physicalSize = taille * densite;
      // Ombres réelles, et non le trait noir qui les remplace dans les tests.
      debugDisableShadows = false;

      final ecran = nom == 'heure-doree'
          ? _heureDoree
          : ecrans(fiches, parcours)[nom]!;
      final navigation = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        _Capture(
          legende: legendes[langue]!,
          appli: AppliTraduite(
            langue: langue,
            navigatorKey: navigation,
            debugShowCheckedModeBanner: false,
            theme: nuit ? themeNuit : themeJour,
            home: const Scaffold(),
          ),
        ),
      );
      // Ouvert depuis un autre écran, comme dans l'appli : flèche de retour.
      navigation.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => ecran()),
      );
      await stabiliser(tester);
      final n = appuis[nom] ?? 0;
      for (var j = 0; j < n.abs(); j++) {
        await tester.tap(find.byIcon(n > 0 ? Icons.add : Icons.remove));
        await stabiliser(tester);
      }
      if (nom == 'outil-mesureLumiere-contreJour') {
        // Le résultat ne s'affiche qu'une fois la correction validée.
        final valider = find.widgetWithText(
          FilledButton,
          lookupTextes(localeDe(langue)).valider,
        );
        await tester.ensureVisible(valider);
        await stabiliser(tester);
        await tester.tap(valider);
        await stabiliser(tester);
        // Retour en haut : le bouton a pu faire défiler l'écran.
        for (final e in find.byType(Scrollable).evaluate()) {
          ((e as StatefulElement).state as ScrollableState).position.jumpTo(0);
        }
        await stabiliser(tester);
      }
      expect(tester.takeException(), isNull);
      expect(sabliers, 0);

      final couche = tester.binding.renderViews.first.debugLayer!;
      await tester.runAsync(() async {
        final image = await (couche as OffsetLayer).toImage(
          Offset.zero & (taille * densite),
        );
        expect((image.width, image.height), (1080, 1920));
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('${sortie.path}/${i + 1}-$nom.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
        image.dispose();
      });
      debugDisableShadows = true;
    });
  }

  test('légendes : une par langue traduite, sans mot interdit', () {
    for (final (nom, _, legendes) in captures) {
      expect(legendes.keys, contains(langue), reason: nom);
      expect(
        legendes[langue],
        isNot(
          matches(
            RegExp(r'\b(free|best|new|top|gratuit)\b', caseSensitive: false),
          ),
        ),
      );
    }
  });
}

const TextStyle _styleLegende = TextStyle(
  fontFamily: 'Fraunces',
  fontVariations: [FontVariation('wght', 600)],
  fontSize: 27,
  height: 1.2,
  color: Color(0xFFF2EFE8),
);

/// Plus petite largeur qui garde le même nombre de lignes : pas de mot seul
/// sur la dernière.
double _largeurEquilibree(String texte, double maximum) {
  final peintre = TextPainter(
    text: TextSpan(text: texte, style: _styleLegende),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: maximum);
  final hauteur = peintre.height;
  expect(hauteur, lessThan(hauteurLegende), reason: texte);
  var largeur = maximum;
  while (largeur > 100) {
    peintre.layout(maxWidth: largeur - 4);
    if (peintre.height > hauteur) break;
    largeur -= 4;
  }
  peintre.dispose();
  return largeur;
}

/// L'écran de l'appli sous sa légende.
class _Capture extends StatelessWidget {
  const _Capture({required this.legende, required this.appli});

  final String legende;
  final Widget appli;

  @override
  Widget build(BuildContext context) {
    final ecran = Size(taille.width, taille.height - hauteurLegende);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            height: hauteurLegende,
            color: const Color(0xFF3A4519),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: SizedBox(
              width: _largeurEquilibree(legende, taille.width - 2 * 28),
              child: Text(
                legende,
                textAlign: TextAlign.center,
                style: _styleLegende,
              ),
            ),
          ),
          SizedBox.fromSize(
            size: ecran,
            child: MediaQuery(
              data: MediaQueryData(size: ecran, devicePixelRatio: densite),
              child: appli,
            ),
          ),
        ],
      ),
    );
  }
}
