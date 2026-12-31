import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/scenes_3d.dart';
import 'package:phanelie/commun/blocs_outil.dart';
import 'package:phanelie/commun/curseur_gradue.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/langues/langues.dart';
import 'package:phanelie/outils/scenes_3d/ecran_scene.dart';
import 'package:phanelie/outils/scenes_3d/images_scenes_3d.dart';
import 'package:phanelie/outils/scenes_3d/loupe_scene.dart';
import 'package:phanelie/outils/scenes_3d/textes_scenes_3d.dart';
import 'package:phanelie/outils/scenes_3d/vue_scene.dart';

import '../../commun/aide_widgets.dart';

const scene = SceneId.natureMorte;
final vue = find.byType(VueScene);

/// Laisse se lire l'image choisie, hors du temps simulé.
Future<void> lire(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}

/// Attend que la photo affichée soit celle des réglages.
Future<void> attendre(
  WidgetTester tester,
  PointScene point,
  int ouverture,
) async {
  for (var i = 0; i < 50; i++) {
    if (vue.evaluate().isNotEmpty) {
      final v = tester.widget<VueScene>(vue);
      if (v.point == point && v.ouverture == ouverture) return;
    }
    await lire(tester);
  }
  fail('image ${fichierScene(point, ouverture)} jamais affichée');
}

Future<void> ouvrir(
  WidgetTester tester, {
  ThemeData? theme,
  Langue langue = Langue.fr,
  Size taille = const Size(400, 1600),
  double echelle = 1,
}) async {
  tester.view
    ..physicalSize = taille
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = echelle;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    AppliTraduite(
      langue: langue,
      theme: theme ?? themes['jour'],
      home: const EcranScene(scene: scene),
    ),
  );
  await lire(tester);
}

Future<void> toucher(WidgetTester tester, String texte) async {
  final cible = find.text(texte);
  // Sur un petit écran, le bas de la liste n'est pas encore construit.
  if (cible.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      cible,
      100,
      scrollable: find.byType(Scrollable).last,
    );
  }
  await tester.ensureVisible(cible);
  await tester.pumpAndSettle();
  await tester.tap(cible);
  await tester.pumpAndSettle();
}

Future<void> regler(WidgetTester tester, PointScene point, int o) async {
  await toucher(tester, nomPoint(textes, point));
  if (find.byType(CurseurGradue).evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      find.byType(CurseurGradue),
      100,
      scrollable: find.byType(Scrollable).last,
    );
  }
  final curseur = tester.widget<CurseurGradue>(find.byType(CurseurGradue));
  curseur.onIndex(ouverturesScene.length - 1 - ouverturesScene.indexOf(o));
  await tester.pump();
}

/// Réglages à l'écran, photo non prise.
void verifierReglages(PointScene point, int o) {
  for (final s in PointScene.values) {
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is ChoiceChip &&
            w.selected == (s == point) &&
            (w.label as dynamic).texte == nomPoint(textes, s),
      ),
      findsOneWidget,
    );
  }
  // « Vous réglez », puis le curseur.
  expect(find.text(libelleOuverture(o)), findsNWidgets(2));
  expect(find.text(libelleVitesse(vitessePour(o))), findsOneWidget);
  expect(find.text(textes.sceneDepart), findsOneWidget);
  expect(find.byType(CarteResultat), findsNothing);
}

void main() {
  testWidgets('départ : premier défi, point sur le jardin, f/5.6', (
    tester,
  ) async {
    await ouvrir(tester);
    await attendre(tester, PointScene.jardin, 12);
    expect(find.text(textes.sceneDefiPhoto), findsOneWidget);
    expect(find.text(textes.sceneDefiDetacher), findsOneWidget);
    expect(find.text(textes.sceneImageSynthese), findsOneWidget);
    verifierReglages(PointScene.jardin, 12);
    expect(tester.widget<VueScene>(vue).loupe, isNull);
  });

  testWidgets('chaque réglage montre son image et, déclenché, son retour', (
    tester,
  ) async {
    await ouvrir(tester);
    for (final defi in DefiScene.values) {
      expect(find.text(titreDefi(textes, defi)), findsOneWidget);
      for (final point in PointScene.values) {
        for (final o in ouverturesScene) {
          await regler(tester, point, o);
          verifierReglages(point, o);
          await attendre(tester, point, o);
          await toucher(tester, textes.sceneDeclencher);
          final retour = juger(defi, point, o);
          final carte = tester.widget<CarteResultat>(
            find.byType(CarteResultat),
          );
          expect(carte.message, texteRetour(textes, retour));
          expect(carte.reussi, retour.reussi);
          // La diffraction n'est dite qu'à f/16.
          expect(carte.aide, o == 21 ? aideDiffraction(textes) : isNull);
          expect(find.text(textes.sceneDepart), findsNothing);
        }
      }
      await toucher(tester, textes.sceneAutreDefi);
    }
    // Après le second défi, le premier.
    expect(find.text(textes.sceneDefiDetacher), findsOneWidget);
  });

  testWidgets('changer un réglage efface le retour, déplacer la loupe non', (
    tester,
  ) async {
    await ouvrir(tester);
    await attendre(tester, PointScene.jardin, 12);
    await toucher(tester, textes.sceneDeclencher);
    await tester.tap(vue);
    await tester.pump();
    expect(tester.widget<VueScene>(vue).loupe, isNotNull);
    expect(find.byType(CarteResultat), findsOneWidget);
    await tester.tap(find.byTooltip(textes.ouvrirDiaphragme));
    await tester.pump();
    verifierReglages(PointScene.jardin, 9);
    await toucher(tester, textes.sceneDeclencher);
    await toucher(tester, textes.sceneTasse);
    verifierReglages(PointScene.tasse, 9);
  });

  testWidgets('réinitialiser garde le défi en cours ; en changer ramène aussi '
      'au départ', (tester) async {
    await ouvrir(tester);
    await toucher(tester, textes.sceneAutreDefi);
    for (final action in ['réinitialiser', 'autre défi']) {
      await regler(tester, PointScene.citron, 3);
      await toucher(tester, textes.sceneLoupe);
      await toucher(tester, textes.sceneDeclencher);
      if (action == 'réinitialiser') {
        await tester.tap(find.byTooltip(textes.reglagesDeDepart));
        await tester.pump();
        expect(find.text(textes.sceneDefiDeuxNets), findsOneWidget);
      } else {
        await toucher(tester, textes.sceneAutreDefi);
        expect(find.text(textes.sceneDefiDetacher), findsOneWidget);
      }
      verifierReglages(PointScene.jardin, 12);
      await attendre(tester, PointScene.jardin, 12);
      expect(tester.widget<VueScene>(vue).loupe, isNull, reason: action);
    }
  });

  testWidgets('loupe : sur le sujet choisi, puis à l’endroit touché', (
    tester,
  ) async {
    Offset? loupe() => tester.widget<VueScene>(vue).loupe;
    await ouvrir(tester);
    await attendre(tester, PointScene.jardin, 12);
    for (final s in PointScene.values) {
      await toucher(tester, nomPoint(textes, s));
      expect(loupe(), isNull, reason: 'fermée, elle le reste');
      await toucher(tester, textes.sceneLoupe);
      expect(loupe(), centrePoint(scene, s));
      await toucher(tester, textes.sceneLoupe);
      expect(loupe(), isNull);
    }
    // Toucher la photo l'ouvre, à cet endroit.
    final cadre = tester.getRect(vue);
    final echelle = cadre.width / tailleImageScene.width;
    await tester.tapAt(cadre.topLeft + const Offset(300, 700) * echelle);
    await tester.pump();
    expect(loupe()!.dx, closeTo(300, 0.5));
    expect(loupe()!.dy, closeTo(700, 0.5));
    // Choisir un sujet la ramène sur lui ; l'ouverture ne la bouge pas.
    await toucher(tester, textes.sceneTasse);
    await tester.tap(find.byTooltip(textes.fermerDiaphragme));
    await tester.pump();
    expect(loupe(), centrePoint(scene, PointScene.tasse));
    // La photo et la loupe montrent la même image.
    await attendre(tester, PointScene.tasse, 15);
    final images = tester.widgetList<Image>(
      find.descendant(of: vue, matching: find.byType(Image)),
    );
    expect(images, hasLength(2));
    for (final image in images) {
      expect(
        (image.image as AssetImage).assetName,
        cheminScene(scene, PointScene.tasse, 15),
      );
      expect(image.gaplessPlayback, isTrue);
    }
  });

  testWidgets('l’ancienne image reste jusqu’à ce que la nouvelle soit prête', (
    tester,
  ) async {
    await ouvrir(tester);
    await attendre(tester, PointScene.jardin, 12);
    imageCache
      ..clear()
      ..clearLiveImages();
    await regler(tester, PointScene.citron, 0);
    expect(tester.widget<VueScene>(vue).point, PointScene.jardin);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await attendre(tester, PointScene.citron, 0);
  });

  testWidgets('le retour est amené à l’écran', (tester) async {
    await ouvrir(tester, taille: const Size(360, 640));
    await toucher(tester, textes.sceneDeclencher);
    final carte = tester.getRect(find.byType(CarteResultat));
    expect(carte.bottom, lessThanOrEqualTo(640));
    // La photo reste sous les yeux.
    expect(tester.getRect(vue).top, greaterThan(0));
    expect(tester.getRect(vue).bottom, lessThan(carte.top));
  });

  testWidgets('texte ×2 : un retour plus haut que la place se lit du début', (
    tester,
  ) async {
    await ouvrir(tester, taille: const Size(320, 640), echelle: 2);
    await toucher(tester, textes.sceneAutreDefi);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 2000));
    await tester.pumpAndSettle();
    await regler(tester, PointScene.citron, 21);
    await toucher(tester, textes.sceneDeclencher);
    final carte = tester.getRect(find.byType(CarteResultat));
    final bas = tester.getRect(vue).bottom;
    expect(carte.height, greaterThan(640 - bas));
    expect(carte.top, inInclusiveRange(bas - 1, bas + 20));
  });

  testWidgets(
    'TalkBack : image décrite, une action de loupe par mise au point, retour '
    'annoncé',
    (tester) async {
      final poignee = tester.ensureSemantics();
      await ouvrir(tester);
      await attendre(tester, PointScene.jardin, 12);
      SemanticsData image() => tester
          .getSemantics(find.bySemanticsLabel(descriptionScene(textes, scene)))
          .getSemanticsData();
      expect(image().flagsCollection.isImage, isTrue);
      expect(image().value, etatScene(textes, PointScene.jardin, 12));
      // Toucher la photo n'est pas une action : elle dépend de l'endroit.
      expect(image().hasAction(SemanticsAction.tap), isFalse);
      final actions = {
        for (final id in image().customSemanticsActionIds!)
          CustomSemanticsAction.getAction(id)!.label: id,
      };
      expect(actions.keys, [
        for (final s in PointScene.values) actionLoupe(textes, s),
      ]);
      for (final s in PointScene.values) {
        final noeud = tester.getSemantics(
          find.bySemanticsLabel(descriptionScene(textes, scene)),
        );
        noeud.owner!.performAction(
          noeud.id,
          SemanticsAction.customAction,
          actions[actionLoupe(textes, s)],
        );
        await tester.pump();
        expect(tester.widget<VueScene>(vue).loupe, centrePoint(scene, s));
        expect(image().value, endsWith(actionLoupe(textes, s)));
      }
      expect(
        find.bySemanticsLabel(RegExp('^${textes.sceneVousReglez}\\s')),
        findsOneWidget,
      );
      await toucher(tester, textes.sceneDeclencher);
      expect(
        tester.getSemantics(
          find.text(texteRetour(textes, RetourDefi.detacherPointAuLoin)),
        ),
        isSemantics(isLiveRegion: true),
      );
      poignee.dispose();
    },
  );

  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    for (final langue in [Langue.fr, Langue.en]) {
      for (final (taille, echelle) in const [
        (Size(320, 640), 2.0),
        (Size(640, 320), 1.0),
        (Size(800, 360), 2.0),
      ]) {
        testWidgets('thème $nom, ${langue.name}, $taille, texte ×$echelle : '
            'rien ne déborde, zones de 48 dp', (tester) async {
          final poignee = tester.ensureSemantics();
          await ouvrir(
            tester,
            theme: theme,
            langue: langue,
            taille: taille,
            echelle: echelle,
          );
          await attendre(tester, PointScene.jardin, 12);
          expect(tester.takeException(), isNull);
          final t = tester.element(vue).textes;
          await toucher(tester, t.sceneDeclencher);
          await toucher(tester, t.sceneLoupe);
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await toucher(tester, t.sceneAutreDefi);
          expect(tester.takeException(), isNull);
          poignee.dispose();
        });
      }
    }
  }

  // En dernier : remplace la lecture des images pour la suite du fichier.
  testWidgets('image illisible, puis « Réessayer »', (tester) async {
    imageCache
      ..clear()
      ..clearLiveImages();
    // La liste des assets n'est pas dans les fichiers du projet.
    await tester.runAsync(() => AssetManifest.loadFromAssetBundle(rootBundle));
    premiereLectureEnEchec(cheminScene(scene, PointScene.jardin, 12));
    await ouvrir(tester);
    for (
      var i = 0;
      i < 20 && find.text(textes.reessayer).evaluate().isEmpty;
      i++
    ) {
      await lire(tester);
    }
    expect(find.text(textes.photoIllisible), findsOneWidget);
    expect(vue, findsNothing);
    await tester.tap(find.text(textes.reessayer));
    await attendre(tester, PointScene.jardin, 12);
    expect(find.text(textes.photoIllisible), findsNothing);
  });
}
