import 'dart:math';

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
import 'package:phanelie/theme/couleurs.dart';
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

/// Fait remonter la page jusqu'à [cible], en glissant dans la marge.
Future<void> revoir(WidgetTester tester, Finder cible) async {
  for (var i = 0; i < 80 && cible.evaluate().isEmpty; i++) {
    await tester.dragFrom(const Offset(4, 300), const Offset(0, 250));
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

  testWidgets('chaque avant / après a sa légende visible', (tester) async {
    await ouvrir(tester);
    for (final fin in ['ligne du haut.', 'reflet se répondent.']) {
      await voir(tester, find.textContaining(fin));
      expect(find.textContaining(fin), findsOneWidget);
    }
  });

  testWidgets('petit écran, texte ×2 : aucun débordement', (tester) async {
    await ouvrir(tester, echelle: 2, taille: const Size(320, 640));
    // Jusqu'en bas de la page, en glissant dans la marge.
    await voir(tester, find.text(textesPieges.last));
    expect(tester.takeException(), isNull);
  });

  group('Recadreur', () {
    testWidgets('au départ, l’îlot n’est sur aucun point fort', (tester) async {
      await ouvrir(tester);
      await voir(tester, find.byType(Recadreur));
      expect(find.text(etatRecadreur(null)), findsOneWidget);
    });

    testWidgets('les boutons posent l’îlot sur un point fort', (tester) async {
      await ouvrir(tester);
      await voir(tester, find.byTooltip('Cadre plus grand'));
      // Cadre entier 1 440 × 960 : point fort haut-droite à ≈ 104 px de
      // l'îlot (seuil ≈ 87 px).
      expect(find.text(etatRecadreur(null)), findsOneWidget);
      // Deux crans plus petit (1 166 px de large, seuil ≈ 70 px) : ≈ 57 px.
      await toucherBouton(tester, 'Cadre plus petit', 2);
      expect(find.text(etatRecadreur(1)), findsOneWidget);
      // Puis un pas de 72 px vers le haut : ≈ 128 px du point fort
      // haut-droite, ≈ 131 px du point fort bas-droite.
      await toucherBouton(tester, 'Cadre vers le haut');
      expect(find.text(etatRecadreur(null)), findsOneWidget);
    });

    testWidgets(
      '« Réinitialiser » remet le cadre sans faire remonter la page',
      (tester) async {
        await ouvrir(tester);
        await voir(tester, find.byTooltip('Cadre plus petit'));
        await toucherBouton(tester, 'Cadre plus petit', 2);
        expect(find.text(etatRecadreur(1)), findsOneWidget);
        double defilement() => tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .pixels;
        final avant = defilement();
        expect(avant, greaterThan(0));

        await tester.tap(
          find.byTooltip('Réinitialiser le recadreur et le jeu'),
        );
        await tester.pump();
        expect(find.text(etatRecadreur(null)), findsOneWidget);
        expect(defilement(), avant);
      },
    );

    Rectangle<double> cadre(WidgetTester tester) {
      final peintre = find.descendant(
        of: image(Recadreur),
        matching: find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is PeintreCadre,
        ),
      );
      return (tester.widget<CustomPaint>(peintre).painter! as PeintreCadre)
          .cadre;
    }

    testWidgets('pincer agrandit le cadre dans le rapport des écarts', (
      tester,
    ) async {
      await ouvrir(tester);
      await voir(tester, find.byTooltip('Cadre plus petit'));
      await toucherBouton(tester, 'Cadre plus petit', 5);
      // 1 440 × 0,9⁵ ≈ 850,3 px.
      expect(cadre(tester).width, closeTo(1440 * pow(0.9, 5), 0.1));
      await voir(tester, image(Recadreur));
      final centre = tester.getCenter(image(Recadreur));
      final a = await tester.startGesture(centre - const Offset(50, 0));
      final b = await tester.startGesture(
        centre + const Offset(50, 0),
        pointer: 2,
      );
      // Écart de 100 px porté à 150 px : × 1,5, soit ≈ 1 275,5 px.
      await b.moveTo(centre + const Offset(100, 0));
      await tester.pump();
      expect(cadre(tester).width, closeTo(1275.5, 1));
      await a.up();
      await b.up();
    });

    testWidgets('deux doigts confondus ne lèvent rien', (tester) async {
      await ouvrir(tester);
      await voir(tester, find.byTooltip('Cadre plus petit'));
      await toucherBouton(tester, 'Cadre plus petit', 5);
      await voir(tester, image(Recadreur));
      final centre = tester.getCenter(image(Recadreur));
      final a = await tester.startGesture(centre - const Offset(50, 0));
      final b = await tester.startGesture(
        centre + const Offset(50, 0),
        pointer: 2,
      );
      final avant = cadre(tester);
      // Le second doigt rejoint le premier : écart nul.
      await b.moveTo(centre - const Offset(50, 0));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(cadre(tester), avant);
      await a.up();
      await b.up();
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
      // L'image entière à l'écran (la photo du ponton est en hauteur).
      await voir(tester, image(JeuRegard));
      final zone = tester.getRect(image(JeuRegard));
      final e = zone.width / manchesJeu.first.scene.largeur;
      return zone.topLeft + Offset(x * e, y * e);
    }

    final scene = manchesJeu.first.scene;

    testWidgets('une touche juste, puis une touche fausse', (tester) async {
      await ouvrir(tester);
      final juste = await pointImage(
        tester,
        scene.pointInteret.x,
        scene.pointInteret.y,
      );
      await tester.tapAt(juste);
      await tester.pump();
      expect(find.text(retourJeu(reussie: true)), findsOneWidget);
      expect(find.text(scene.explication), findsOneWidget);
      expect(find.text('Les lignes'), findsWidgets);

      await voir(tester, find.text('Recommencer'));
      await tester.tap(find.text('Recommencer'));
      await tester.pump();
      await tester.tapAt(await pointImage(tester, 200, 200));
      await tester.pump();
      expect(find.text(retourJeu(reussie: false)), findsOneWidget);
      expect(find.text(scene.explication), findsOneWidget);
    });

    test('cercle de réponse : cerne blanc le jour, noir la nuit', () {
      expect(PeintreReponse.cerne(CouleursPhanelie.jour.accent), Colors.white);
      expect(PeintreReponse.cerne(CouleursPhanelie.nuit.accent), Colors.black);
    });

    testWidgets('TalkBack : la photo n’a pas d’action « toucher »', (
      tester,
    ) async {
      // Le double appui de TalkBack toucherait la photo en (0, 0) : la
      // voie accessible est « Voir la réponse ».
      final semantique = tester.ensureSemantics();
      await ouvrir(tester);
      await voir(tester, image(JeuRegard));
      final noeud = tester.getSemantics(image(JeuRegard));
      expect(noeud.label, contains(manchesJeu.first.photo.description));
      // L'action se loge dans un nœud enfant (celui de l'image) : on
      // parcourt tout le sous-arbre.
      final actions = <SemanticsAction>{};
      void parcourir(SemanticsNode n) {
        final data = n.getSemanticsData();
        actions.addAll(SemanticsAction.values.where(data.hasAction));
        n.visitChildren((enfant) {
          parcourir(enfant);
          return true;
        });
      }

      parcourir(noeud);
      expect(actions, isNot(contains(SemanticsAction.tap)));
      semantique.dispose();
    });

    testWidgets('« Réinitialiser » ramène le jeu à la première photo', (
      tester,
    ) async {
      await ouvrir(tester);
      await voir(tester, find.text('Voir la réponse'));
      await tester.tap(find.text('Voir la réponse'));
      await tester.pump();
      await voir(tester, find.text('Photo suivante'));
      await tester.tap(find.text('Photo suivante'));
      await tester.pump();
      expect(find.text('Photo 2 sur ${manchesJeu.length}'), findsOneWidget);

      await tester.tap(find.byTooltip('Réinitialiser le recadreur et le jeu'));
      await tester.pump();
      expect(find.text('Photo 1 sur ${manchesJeu.length}'), findsOneWidget);
    });

    testWidgets('« Voir la réponse » donne l’explication sans toucher', (
      tester,
    ) async {
      await ouvrir(tester);
      await voir(tester, find.text('Voir la réponse'));
      await tester.tap(find.text('Voir la réponse'));
      await tester.pump();
      expect(find.text(scene.explication), findsOneWidget);
    });

    testWidgets('les trois manches, puis retour à la première', (tester) async {
      await ouvrir(tester);
      for (var i = 0; i < manchesJeu.length; i++) {
        await voir(tester, find.text('Voir la réponse'));
        expect(find.text('Photo ${i + 1} sur ${manchesJeu.length}'), findsOne);
        await tester.tap(find.text('Voir la réponse'));
        await tester.pump();
        expect(find.text(manchesJeu[i].scene.explication), findsOneWidget);
        expect(find.text(manchesJeu[i].photo.credit), findsOneWidget);
        final suivant = find.text(
          i < manchesJeu.length - 1
              ? 'Photo suivante'
              : 'Revenir à la première photo',
        );
        await voir(tester, suivant);
        await tester.tap(suivant);
        await tester.pump();
      }
      expect(find.text('Photo 1 sur ${manchesJeu.length}'), findsOneWidget);
      expect(find.text(scene.explication), findsNothing);
    });
  });

  testWidgets('le recadreur et le jeu gardent leur état au défilement', (
    tester,
  ) async {
    // Petit écran : le recadreur et le jeu sortent de la zone gardée par
    // la liste quand on descend jusqu'aux pièges.
    await ouvrir(tester, taille: const Size(400, 800));
    await voir(tester, find.byTooltip('Cadre plus petit'));
    await toucherBouton(tester, 'Cadre plus petit', 2);
    expect(find.text(etatRecadreur(1)), findsOneWidget);
    await voir(tester, find.text('Voir la réponse'));
    await tester.tap(find.text('Voir la réponse'));
    await tester.pump();
    await voir(tester, find.text('Photo suivante'));
    await tester.tap(find.text('Photo suivante'));
    await tester.pump();
    expect(find.text('Photo 2 sur ${manchesJeu.length}'), findsOneWidget);
    // Fin des effets d'encre, qui gardent les boutons touchés en vie.
    await tester.pumpAndSettle();

    // En bas de la page, le recadreur est sorti de la zone gardée par la
    // liste ; en haut, le jeu aussi.
    await voir(tester, find.text(textesPieges.last));
    await revoir(tester, find.text(titrePointInteret));

    await voir(tester, find.byType(Recadreur));
    expect(find.text(etatRecadreur(1)), findsOneWidget);
    await voir(tester, image(JeuRegard));
    expect(find.text('Photo 2 sur ${manchesJeu.length}'), findsOneWidget);
  });

  testWidgets('paysage : images à 60 % de la hauteur de l’écran au plus', (
    tester,
  ) async {
    // Téléphone en paysage : 0,6 × 360 = 216 dp.
    await ouvrir(tester, taille: const Size(800, 360));
    await voir(tester, image(Recadreur));
    expect(tester.getSize(image(Recadreur)).height, lessThanOrEqualTo(216));
    await voir(tester, image(JeuRegard));
    expect(tester.getSize(image(JeuRegard)).height, lessThanOrEqualTo(216));
    expect(tester.takeException(), isNull);
  });

  group('Rappels', () {
    Future<void> monter(WidgetTester tester, Widget enfant) async {
      tester.view
        ..physicalSize = const Size(800, 1400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(enveloppe(enfant));
      await tester.pumpAndSettle();
    }

    testWidgets('onPointFort : un appel à chaque changement', (tester) async {
      final appels = <int?>[];
      await monter(
        tester,
        Recadreur(scene: sceneRecadreur, onPointFort: appels.add),
      );
      await toucherBouton(tester, 'Cadre plus petit', 2);
      expect(appels, [1]);
      await toucherBouton(tester, 'Cadre vers le haut');
      expect(appels, [1, null]);
    });

    testWidgets('onReussite : un appel sur touche juste, aucun sinon', (
      tester,
    ) async {
      var appels = 0;
      await monter(
        tester,
        JeuRegard(manches: manchesJeu, onReussite: () => appels++),
      );
      final scene = manchesJeu.first.scene;
      Offset point(double x, double y) {
        final zone = tester.getRect(image(JeuRegard));
        final e = zone.width / scene.largeur;
        return zone.topLeft + Offset(x * e, y * e);
      }

      await tester.tapAt(point(scene.pointInteret.x, scene.pointInteret.y));
      await tester.pump();
      expect(appels, 1);

      await tester.ensureVisible(find.text('Recommencer'));
      await tester.tap(find.text('Recommencer'));
      await tester.pump();
      await tester.ensureVisible(image(JeuRegard));
      await tester.tapAt(point(200, 200));
      await tester.pump();
      expect(appels, 1);
    });

    test('PeintreReponse : redessiné si le point ou le rayon change', () {
      PeintreReponse peintre({double x = 100, double rayon = 50}) =>
          PeintreReponse(
            interet: Point(x, 100),
            rayon: rayon,
            touche: null,
            echelle: 1,
            accent: Colors.purple,
          );
      expect(peintre().shouldRepaint(peintre()), isFalse);
      expect(peintre(x: 200).shouldRepaint(peintre()), isTrue);
      expect(peintre(rayon: 80).shouldRepaint(peintre()), isTrue);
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
      expect(noeud().label, 'Avant / après\u00A0: essai');
      expect(noeud().increasedValue, '60 % avant');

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
