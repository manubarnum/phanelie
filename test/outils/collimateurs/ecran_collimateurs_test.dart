import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/collimateurs.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/commun/viseur_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/ecran_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/scenes_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/textes_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/vue_trois_plans.dart';
import 'package:phanelie/outils/profondeur_champ/ecran_profondeur_champ.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../commun/aide_widgets.dart';

const ins = '\u00A0';

const auto = ChoixCollimateur.auto;
const unique = ChoixCollimateur.pointUnique;
const zone = ChoixCollimateur.zone;

/// Places dans `sceneBranche.plans`.
const branche = 0, chat = 1, fond = 2;

final viseur = find.byType(ViseurCollimateurs);

Future<void> ouvrir(
  WidgetTester tester, {
  ThemeData? theme,
  Size taille = const Size(800, 3000),
  double echelle = 1,
}) async {
  tester.view
    ..physicalSize = taille
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = echelle;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? themes['jour'],
      home: const EcranCollimateurs(),
    ),
  );
}

/// Place du collimateur [i] à l'écran.
Offset place(WidgetTester tester, int i) {
  final cadre = tester.getRect(viseur);
  final c = collimateurs[i];
  return cadre.topLeft + Offset(c.x * cadre.width, c.y * cadre.height);
}

Future<void> viser(WidgetTester tester, int i) async {
  await tester.tapAt(place(tester, i));
  await tester.pump();
}

Future<void> choisir(WidgetTester tester, ChoixCollimateur choix) async {
  await tester.tap(find.widgetWithText(ChoiceChip, nomChoix(choix)));
  await tester.pump();
}

List<double> taches(WidgetTester tester) =>
    tester.widget<VueTroisPlans>(find.byType(VueTroisPlans)).taches;

/// Vérifie le choix, les collimateurs allumés, le seul plan net, le message
/// et son icône.
void verifier(
  WidgetTester tester,
  ChoixCollimateur choix,
  int collimateur, {
  required int net,
  required Set<int> allumes,
}) {
  for (final c in ChoixCollimateur.values) {
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, nomChoix(c)))
          .selected,
      c == choix,
      reason: c.name,
    );
  }
  expect(tester.widget<ViseurCollimateurs>(viseur).allumes, allumes);
  expect(
    [for (final t in taches(tester)) t == 0],
    [for (var i = 0; i < 3; i++) i == net],
  );
  expect(
    find.text(messageMiseAuPoint(sceneBranche, choix, collimateur)),
    findsOneWidget,
  );
  expect(
    find.byIcon(Icons.check_circle),
    net == chat ? findsOneWidget : findsNothing,
  );
  expect(
    find.byIcon(Icons.info_outline),
    net == chat ? findsNothing : findsOneWidget,
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('départ : Auto, la branche nette, f/5.6', (tester) async {
    await ouvrir(tester);
    verifier(tester, auto, 4, net: branche, allumes: {1, 3, 4});
    expect(find.text('f/5.6'), findsOneWidget);
    expect(find.text(introDecouverte), findsOneWidget);
    final [_, flouChat, flouFond] = taches(tester);
    expect(flouChat, closeTo(0.01355, 0.0001));
    expect(flouFond, closeTo(0.04741, 0.0001));
  });

  testWidgets('toucher l’image en Auto passe en Point unique ; le '
      'collimateur droit rend le chat net', (tester) async {
    await ouvrir(tester);
    await viser(tester, 5);
    verifier(tester, unique, 5, net: chat, allumes: {5});
    await viser(tester, 0);
    verifier(tester, unique, 0, net: fond, allumes: {0});
    await viser(tester, 4);
    verifier(tester, unique, 4, net: branche, allumes: {4});
  });

  testWidgets('Zone : réussit autour du collimateur droit, échoue autour du '
      'centre', (tester) async {
    await ouvrir(tester);
    await viser(tester, 5);
    await choisir(tester, zone);
    verifier(tester, zone, 5, net: chat, allumes: {2, 5, 7});
    await viser(tester, 4);
    verifier(tester, zone, 4, net: branche, allumes: {1, 4});
  });

  testWidgets('les pastilles gardent le collimateur choisi, celui du centre '
      'au départ', (tester) async {
    await ouvrir(tester);
    await choisir(tester, unique);
    verifier(tester, unique, 4, net: branche, allumes: {4});
    await viser(tester, 5);
    await choisir(tester, auto);
    verifier(tester, auto, 5, net: branche, allumes: {1, 3, 4});
    await choisir(tester, unique);
    verifier(tester, unique, 5, net: chat, allumes: {5});
  });

  testWidgets('ouverture : de f/2.8 à f/22, le flou suit', (tester) async {
    await ouvrir(tester);
    IconButton bouton(String aide) => tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip(aide),
        matching: find.byType(IconButton),
      ),
    );
    final flou = taches(tester)[chat];
    await tester.tap(find.byTooltip('Ouvrir le diaphragme'));
    await tester.pump();
    expect(find.text('f/5'), findsOneWidget);
    expect(taches(tester)[chat], greaterThan(flou));

    final curseur = tester.widget<Slider>(find.byType(Slider));
    expect((curseur.min, curseur.max), (0, 18));
    curseur.onChanged!(18);
    await tester.pump();
    expect(find.text('f/2.8'), findsOneWidget);
    expect(bouton('Ouvrir le diaphragme').onPressed, isNull);
    expect(taches(tester)[chat], closeTo(2 * flou, 1e-6));

    tester.widget<Slider>(find.byType(Slider)).onChanged!(0);
    await tester.pump();
    expect(find.text('f/22'), findsOneWidget);
    expect(bouton('Fermer le diaphragme').onPressed, isNull);
    // Fermer ne suffit pas : le chat reste flou, le message aussi.
    expect(taches(tester)[chat], closeTo(0.00339, 0.0001));
    verifier(tester, auto, 4, net: branche, allumes: {1, 3, 4});
  });

  testWidgets('appui long : tout est net tant que le doigt reste posé, sans '
      'changer de collimateur', (tester) async {
    await ouvrir(tester);
    final flous = taches(tester);
    final geste = await tester.startGesture(place(tester, 5));
    await tester.pump(const Duration(milliseconds: 600));
    expect(taches(tester), [0, 0, 0]);
    await geste.up();
    await tester.pump();
    expect(taches(tester), flous);
    verifier(tester, auto, 4, net: branche, allumes: {1, 3, 4});

    // Geste interrompu par le système : le flou revient aussi.
    final interrompu = await tester.startGesture(place(tester, 5));
    await tester.pump(const Duration(milliseconds: 600));
    expect(taches(tester), [0, 0, 0]);
    await interrompu.cancel();
    await tester.pump();
    expect(taches(tester), flous);
  });

  testWidgets('réinitialiser : tout revient au départ', (tester) async {
    await ouvrir(tester);
    await viser(tester, 5);
    await choisir(tester, zone);
    await tester.tap(find.byTooltip('Fermer le diaphragme'));
    await tester.pump();
    expect(find.text('f/5.6'), findsNothing);
    await tester.tap(find.byTooltip('Revenir aux réglages de départ'));
    await tester.pump();
    verifier(tester, auto, 4, net: branche, allumes: {1, 3, 4});
    expect(find.text('f/5.6'), findsOneWidget);
    // Le collimateur aussi est oublié : le centre, donc la branche.
    await choisir(tester, unique);
    verifier(tester, unique, 4, net: branche, allumes: {4});
  });

  testWidgets('lien : Profondeur de champ à 400 mm, à 15 m, à l’ouverture en '
      'cours', (tester) async {
    await ouvrir(tester);
    await tester.tap(find.byTooltip('Fermer le diaphragme'));
    await tester.pump();
    await tester.tap(find.text(lienProfondeur));
    await tester.pumpAndSettle();
    final p = tester
        .widget<EcranProfondeurChamp>(find.byType(EcranProfondeurChamp))
        .prereglage!;
    expect(p.focaleEqMm, 400);
    expect(p.ouverture, Reglage.ouverture.indexMax - 11); // f/6.3
    expect(p.distanceM, 15);
    expect(find.text('f/6.3'), findsOneWidget);
    expect(find.text('400${ins}mm'), findsOneWidget);
    expect(find.text('15${ins}m'), findsOneWidget);
  });

  testWidgets('TalkBack : le viseur se règle et quitte Auto, le résultat est '
      'annoncé', (tester) async {
    final semantique = tester.ensureSemantics();
    await ouvrir(tester);
    expect(
      tester.getSemantics(viseur),
      isSemantics(
        isSlider: true,
        label: descriptionBranche,
        value: 'Auto$ins: la branche',
        increasedValue: 'Collimateur droite$ins: le chat',
        decreasedValue: 'Collimateur gauche$ins: la branche',
        hasTapAction: false,
        hasLongPressAction: false,
      ),
    );
    tester.semantics.increase(find.semantics.byLabel(descriptionBranche));
    await tester.pump();
    verifier(tester, unique, 5, net: chat, allumes: {5});
    expect(
      tester.getSemantics(viseur),
      isSemantics(value: 'Collimateur droite$ins: le chat'),
    );
    final message = messageMiseAuPoint(sceneBranche, unique, 5);
    expect(
      tester.getSemantics(find.text(message)),
      isSemantics(label: message, isLiveRegion: true),
    );
    expect(
      tester.getSemantics(find.text(titreASavoir)),
      isSemantics(label: titreASavoir, isHeader: true),
    );
    semantique.dispose();
  });

  testWidgets('360 × 780 : l’image reste en haut, « À savoir » se lit '
      'jusqu’au bout', (tester) async {
    await ouvrir(tester, taille: const Size(360, 780));
    final avant = tester.getRect(viseur);
    expect(avant.width, 328);
    for (var i = 0; i < 8; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
    }
    expect(tester.getRect(viseur), avant);
    final fin = find.textContaining(aSavoirDecouverte.last.texte);
    expect(tester.getRect(fin).bottom, inInclusiveRange(avant.bottom, 780));
  });

  testWidgets('paysage : le résultat se voit à côté de l’image', (
    tester,
  ) async {
    await ouvrir(tester, taille: const Size(780, 360));
    await viser(tester, 5);
    final message = find.text(messageMiseAuPoint(sceneBranche, unique, 5));
    expect(tester.getRect(message).bottom, lessThan(360));
    expect(
      tester.getRect(message).left,
      greaterThan(tester.getRect(viseur).right),
    );
  });

  testWidgets('zones tactiles ≥ 48 dp, toutes nommées', (tester) async {
    final semantique = tester.ensureSemantics();
    await ouvrir(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantique.dispose();
  });

  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    testWidgets('320 × 640, texte ×2, thème $nom : aucun débordement', (
      tester,
    ) async {
      await ouvrir(
        tester,
        theme: theme,
        taille: const Size(320, 640),
        echelle: 2,
      );
      // L'image rétrécit, mais les collimateurs restent distincts.
      expect(tester.getSize(viseur).width, greaterThan(120));
      await viser(tester, 5);
      for (var i = 0; i < 25; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    });
  }
}
