import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/avant_apres.dart';
import 'package:phanelie/outils/capteurs/ecran_capteurs.dart';
import 'package:phanelie/outils/composition/ecran_composition.dart';
import 'package:phanelie/outils/composition/jeu_regard.dart';
import 'package:phanelie/outils/composition/recadreur.dart';
import 'package:phanelie/outils/composition/scenes_composition.dart';
import 'package:phanelie/outils/composition/textes_composition.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../commun/aide_widgets.dart';

Future<void> ouvrir(
  WidgetTester tester, {
  ThemeData? theme,
  double echelle = 1,
  Size taille = const Size(800, 1400),
}) async {
  tester.view
    ..physicalSize = taille
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? themes['jour'],
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(echelle)),
          child: const EcranComposition(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Fait défiler la page jusqu'à [cible], en glissant dans la marge de
/// gauche : le recadreur garde les gestes qui commencent sur son image.
Future<void> voir(WidgetTester tester, Finder cible) async {
  for (var i = 0; i < 80 && cible.evaluate().isEmpty; i++) {
    await tester.dragFrom(const Offset(4, 300), const Offset(0, -250));
    await tester.pump();
  }
  await tester.ensureVisible(cible.first);
  await tester.pump();
}

/// Zone d'image d'un [Recadreur] ou d'un [JeuRegard].
Finder image(Type type) =>
    find.descendant(of: find.byType(type), matching: find.byType(AspectRatio));

Future<void> toucherBouton(
  WidgetTester tester,
  String aide, [
  int fois = 1,
]) async {
  for (var i = 0; i < fois; i++) {
    await tester.tap(find.byTooltip(aide));
    await tester.pump();
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    testWidgets('thème $nom : les quatre sections s’affichent', (tester) async {
      await ouvrir(tester, theme: theme);
      expect(tester.takeException(), isNull);
      for (final t in [
        titrePointInteret,
        titrePlacer,
        titreMettreEnValeur,
        titrePieges,
      ]) {
        await voir(tester, find.text(t));
        expect(find.text(t), findsOneWidget);
      }
    });
  }

  testWidgets('petit écran, texte ×2 : aucun débordement', (tester) async {
    await ouvrir(tester, echelle: 2, taille: const Size(320, 640));
    // Jusqu'en bas de la page, en glissant dans la marge.
    await voir(tester, find.text(textesPieges.last));
    expect(tester.takeException(), isNull);
  });

  group('Recadreur', () {
    testWidgets('le sujet centré n’est sur aucun point fort', (tester) async {
      await ouvrir(tester);
      await voir(tester, find.byType(Recadreur));
      expect(find.text(etatRecadreur(null)), findsOneWidget);
    });

    testWidgets('les boutons posent l’arbre sur un point fort', (tester) async {
      await ouvrir(tester);
      await voir(tester, find.byTooltip('Cadre plus grand'));
      // Largeur 3 000 × 0,9⁵ ≈ 1 771 px (seuil ≈ 106 px), pas de 150 px.
      await toucherBouton(tester, 'Cadre plus petit', 5);
      // Un pas à droite : point fort haut-gauche à ≈ 154 px du sujet.
      await toucherBouton(tester, 'Cadre vers la droite');
      expect(find.text(etatRecadreur(null)), findsOneWidget);
      // Deux pas : ≈ 53 px.
      await toucherBouton(tester, 'Cadre vers la droite');
      expect(find.text(etatRecadreur(0)), findsOneWidget);
      // Puis deux pas vers le haut : ≈ 247 px.
      await toucherBouton(tester, 'Cadre vers le haut', 2);
      expect(find.text(etatRecadreur(null)), findsOneWidget);
    });

    testWidgets('changer de format ne lève rien', (tester) async {
      await ouvrir(tester);
      await voir(tester, find.byType(Recadreur));
      for (final f in ['1:1', '16:9', '4:3', '3:2']) {
        await tester.tap(find.text(f));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('glisser sur l’image déplace le cadre sans faire défiler', (
      tester,
    ) async {
      await ouvrir(tester);
      await voir(tester, find.byType(Recadreur));
      await toucherBouton(tester, 'Cadre plus petit', 5);
      final defilement = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .pixels;
      final peintre = find.descendant(
        of: image(Recadreur),
        matching: find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is PeintreCadre,
        ),
      );
      final avant =
          (tester.widget<CustomPaint>(peintre).painter! as PeintreCadre).cadre;
      await tester.drag(image(Recadreur), const Offset(0, -60));
      await tester.pump();
      final apres =
          (tester.widget<CustomPaint>(peintre).painter! as PeintreCadre).cadre;
      expect(apres.top, lessThan(avant.top));
      expect(
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .pixels,
        defilement,
      );
    });
  });

  group('Jeu', () {
    Future<Offset> pointImage(WidgetTester tester, double x, double y) async {
      await voir(tester, find.text('Voir la réponse'));
      final zone = tester.getRect(image(JeuRegard));
      final e = zone.width / sceneJeu.largeur;
      return zone.topLeft + Offset(x * e, y * e);
    }

    testWidgets('une touche juste, puis une touche fausse', (tester) async {
      await ouvrir(tester);
      final juste = await pointImage(
        tester,
        sceneJeu.pointInteret.x,
        sceneJeu.pointInteret.y,
      );
      await tester.tapAt(juste);
      await tester.pump();
      expect(find.text(retourJeu(reussie: true)), findsOneWidget);
      expect(find.text(sceneJeu.explication), findsOneWidget);
      expect(find.text('La lumière'), findsWidgets);

      await voir(tester, find.text('Recommencer'));
      await tester.tap(find.text('Recommencer'));
      await tester.pump();
      await tester.tapAt(await pointImage(tester, 200, 200));
      await tester.pump();
      expect(find.text(retourJeu(reussie: false)), findsOneWidget);
      expect(find.text(sceneJeu.explication), findsOneWidget);
    });

    testWidgets('« Voir la réponse » donne l’explication sans toucher', (
      tester,
    ) async {
      await ouvrir(tester);
      await voir(tester, find.text('Voir la réponse'));
      await tester.tap(find.text('Voir la réponse'));
      await tester.pump();
      expect(find.text(sceneJeu.explication), findsOneWidget);
    });
  });

  testWidgets('le lien vers Capteurs et focales ouvre l’outil 3', (
    tester,
  ) async {
    await ouvrir(tester);
    await voir(tester, find.text('Capteurs et focales'));
    await tester.tap(find.text('Capteurs et focales'));
    await tester.pumpAndSettle();
    expect(find.byType(EcranCapteurs), findsOneWidget);
  });

  group('AvantApres', () {
    Widget comparaison() => SizedBox(
      width: 300,
      child: AvantApres(
        description: 'essai',
        avant: Container(color: Colors.red),
        apres: Container(color: Colors.blue),
      ),
    );

    testWidgets('libellés, séparateur et appui long', (tester) async {
      final semantique = tester.ensureSemantics();
      await tester.pumpWidget(enveloppe(comparaison()));
      expect(find.text('Avant'), findsOneWidget);
      expect(find.text('Après'), findsOneWidget);
      final zone = find.byType(AvantApres);
      SemanticsNode noeud() => tester.getSemantics(zone);
      expect(noeud().value, '50 % avant');

      await tester.tapAt(tester.getTopLeft(zone) + const Offset(75, 50));
      await tester.pump();
      expect(noeud().value, '25 % avant');

      final geste = await tester.startGesture(tester.getCenter(zone));
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      expect(find.text('Après'), findsNothing);
      await geste.up();
      await tester.pump();
      expect(find.text('Après'), findsOneWidget);
      semantique.dispose();
    });
  });
}
