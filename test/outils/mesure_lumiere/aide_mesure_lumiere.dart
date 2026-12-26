// Ouvrir l'écran « Mesure de la lumière » et s'en servir, dans les tests.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/collimateurs.dart';
import 'package:phanelie/calcul/mesure_lumiere.dart';
import 'package:phanelie/calcul/prereglage.dart';
import 'package:phanelie/commun/photo_illustration.dart';
import 'package:phanelie/commun/precharger_images.dart';
import 'package:phanelie/commun/viseur_collimateurs.dart';
import 'package:phanelie/outils/mesure_lumiere/ecran_mesure_lumiere.dart';
import 'package:phanelie/outils/mesure_lumiere/photo_mesure.dart';
import 'package:phanelie/outils/mesure_lumiere/scenes_mesure.dart';
import 'package:phanelie/outils/mesure_lumiere/textes_mesure_lumiere.dart';
import 'package:phanelie/outils/mesure_lumiere/zone_mesuree.dart';

import '../../commun/aide_widgets.dart';

const defi = Prereglage(modeMesureLumiere: ModeMesureLumiere.defi);

final viseur = find.byType(ViseurCollimateurs);

/// Le réglage du viseur, dans l'arbre lu par TalkBack.
final reglageViseur = find.semantics.byLabel(textes.viseurNom);

/// Pixels de la vraie photo de la Découverte, lus une fois par [lireStatue].
late PixelsPhoto statue;

/// À appeler dans `setUpAll` : le décodage ne se fait pas dans le temps simulé
/// d'un test d'écran.
Future<void> lireStatue() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  statue = await chargerPhotoMesure();
}

/// Ouvre l'écran ; en mode Défi, une fois les photos lues.
Future<void> ouvrir(
  WidgetTester tester, {
  Prereglage? prereglage,
  ThemeData? theme,
  Size taille = const Size(800, 3000),
  double echelle = 1,
  Future<PixelsPhoto> Function()? lirePhoto,
  bool web = false,
}) async {
  tester.view
    ..physicalSize = taille
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = echelle;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    AppliTest(
      theme: theme ?? themes['jour'],
      home: EcranMesureLumiere(
        prereglage: prereglage,
        lirePhoto: lirePhoto ?? () async => statue,
        web: web,
      ),
    ),
  );
  await tester.pump();
  if (prereglage?.modeMesureLumiere == ModeMesureLumiere.defi) {
    await lireDefis(tester);
  }
}

/// Laisse se lire les photos du Défi, hors du temps simulé.
Future<void> lireDefis(WidgetTester tester) async {
  final contexte = tester.element(find.byType(EcranMesureLumiere));
  await tester.runAsync(
    () => prechargerImages(contexte, [
      for (final d in defisMesure) d.photo.chemin,
    ]),
  );
  // La photo affichée, puis la suivante.
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

Future<void> changerMode(WidgetTester tester, ModeMesureLumiere mode) async {
  await tester.tap(find.text(nomModeOutil(textes, mode)));
  await tester.pump();
}

/// Fait défiler la page jusqu'à [cible], que la liste ne construit qu'à son
/// approche.
Future<void> montrer(WidgetTester tester, Finder cible) async {
  await tester.scrollUntilVisible(cible, 100);
  await tester.ensureVisible(cible);
  await tester.pump();
}

Future<void> choisirMesure(WidgetTester tester, ModeMesure mode) async {
  await tester.tap(find.widgetWithText(ChoiceChip, nomMesure(textes, mode)));
  await tester.pump();
}

Future<void> placerSpot(WidgetTester tester, PlaceSpot place) async {
  await tester.tap(find.widgetWithText(ChoiceChip, nomPlace(textes, place)));
  await tester.pump();
}

/// Touche le bouton [nom], puis attend la fin du déplacement du cadre.
Future<void> appuyer(WidgetTester tester, String nom) async {
  await tester.tap(find.widgetWithText(OutlinedButton, nom));
  await tester.pumpAndSettle();
}

/// Place le curseur sur [correction] tiers d'IL.
Future<void> corriger(WidgetTester tester, int correction) async {
  tester.widget<Slider>(find.byType(Slider)).onChanged!(correction + 9);
  await tester.pump();
}

/// Touche le collimateur [i] sur l'image.
Future<void> viserCollimateur(WidgetTester tester, int i) async {
  final cadre = tester.getRect(viseur);
  final c = collimateurs[i];
  await tester.tapAt(
    cadre.topLeft + Offset(c.x * cadre.width, c.y * cadre.height),
  );
  await tester.pump();
}

PhotoExposee photo(WidgetTester tester) =>
    tester.widget<PhotoExposee>(find.byType(PhotoExposee));

PeintreZoneMesuree zone(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((p) => p.painter)
    .whereType<PeintreZoneMesuree>()
    .single;
