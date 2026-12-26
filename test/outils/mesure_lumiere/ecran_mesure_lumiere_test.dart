import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/identifiants.dart';
import 'package:phanelie/calcul/mesure_lumiere.dart';
import 'package:phanelie/calcul/raw.dart';
import 'package:phanelie/commun/a_savoir.dart';
import 'package:phanelie/commun/jauge_il.dart';
import 'package:phanelie/commun/photo_illustration.dart';
import 'package:phanelie/commun/viseur_collimateurs.dart';
import 'package:phanelie/commun/vue_histogramme.dart';
import 'package:phanelie/outils/mesure_lumiere/scenes_mesure.dart';
import 'package:phanelie/outils/mesure_lumiere/textes_mesure_lumiere.dart';
import 'package:phanelie/outils/raw/ecran_raw.dart';

import '../../commun/aide_widgets.dart';
import 'aide_mesure_lumiere.dart';

const evaluative = ModeMesure.evaluative;
const ponderee = ModeMesure.ponderee;
const spot = ModeMesure.spot;

/// Début et fin attendus des messages.
const compromis = 'cherche un compromis';
const surNeige = 'Le cercle est sur la neige';
const surStatue = 'Le cercle est sur la statue';
const grise = 'la statue est trop sombre et la neige est grise.';
const brulee = 'la statue est bien exposée, mais la neige est brûlée.';

/// Vérifie l'écart de la photo en tiers d'IL, le message (un début et une fin)
/// et son icône, la vitesse, et ce que montre l'image.
void verifier(
  WidgetTester tester, {
  required int ecart,
  required String debut,
  required String fin,
  required String vitesse,
  ModeMesure mode = evaluative,
  PlaceSpot place = PlaceSpot.centre,
  int collimateur = 3,
  int correction = 0,
  bool vise = false,
}) {
  final p = photo(tester);
  expect(p.ecart, ecart);
  // Statue à gauche, ou au centre pendant la visée.
  expect(p.cadre!.left, closeTo(vise ? 90 : 320, 0.5));

  final message = tester
      .widgetList<Text>(
        find.descendant(of: find.byType(Card), matching: find.byType(Text)),
      )
      .map((t) => t.data!)
      .firstWhere((t) => t.contains('Résultat'));
  expect(message, contains(debut));
  expect(message, endsWith(fin));
  final reussi = fin.contains('bien exposée');
  expect(
    find.byIcon(reussi ? Icons.check_circle : Icons.info_outline),
    findsOneWidget,
  );
  expect(find.textContaining('règle la vitesse'), findsOneWidget);
  expect(find.textContaining('vitesse\u00A0: $vitesse'), findsOneWidget);

  final z = zone(tester);
  expect((z.mode, z.collimateur, z.place), (mode, collimateur, place));
  expect(tester.widget<ViseurCollimateurs>(viseur).allumes, {collimateur});
  expect(find.text(legendeMesure(textes, mode)), findsOneWidget);
  for (final m in ModeMesure.values) {
    expect(
      tester
          .widget<ChoiceChip>(
            find.widgetWithText(ChoiceChip, nomMesure(textes, m)),
          )
          .selected,
      m == mode,
      reason: m.name,
    );
  }
  expect(tester.widget<Slider>(find.byType(Slider)).value, correction + 9);
  final jauge = tester.widget<JaugeIL>(find.byType(JaugeIL));
  expect(jauge.ecartTiers, correction);
  expect(jauge.libelle, libelleCorrection(textes, correction));
}

/// Les boutons de la mémoire, actifs ou non ; `null` : absents.
void verifierBoutons(WidgetTester tester, Set<String>? actifs) {
  for (final nom in [textes.mesViser, textes.mesMemoriser, textes.mesRevenir]) {
    final bouton = find.widgetWithText(OutlinedButton, nom);
    if (actifs == null) {
      expect(bouton, findsNothing);
    } else {
      expect(
        tester.widget<OutlinedButton>(bouton).onPressed != null,
        actifs.contains(nom),
        reason: nom,
      );
    }
  }
}

void main() {
  setUpAll(lireStatue);

  testWidgets('départ : évaluative, la statue trop sombre, 1/125 s', (
    tester,
  ) async {
    await ouvrir(tester);
    verifier(
      tester,
      ecart: -3,
      debut: compromis,
      fin: grise,
      vitesse: '1/125\u00A0s.',
    );
    expect(
      tester.getRect(find.text(textes.mesIntroMiCourse)).bottom,
      lessThan(tester.getRect(find.text(textes.mesIntro)).top),
    );
    expect(find.text(photoStatue.credit(textes)), findsOneWidget);
    expect(find.text(libelleParts(textes, 0, 0)), findsOneWidget);
    // Les choix du spot n'apparaissent qu'avec lui.
    expect(find.text(nomPlace(textes, PlaceSpot.centre)), findsNothing);
    verifierBoutons(tester, null);
  });

  testWidgets('évaluative : le collimateur actif change un peu l’exposition', (
    tester,
  ) async {
    await ouvrir(tester);
    await viserCollimateur(tester, 5);
    verifier(
      tester,
      ecart: -4,
      debut: compromis,
      fin: grise,
      vitesse: '1/125 → 1/160\u00A0s.',
      collimateur: 5,
    );
    expect(find.textContaining('la statue serait floue'), findsOneWidget);
  });

  testWidgets('pondérée : le centre est sur la neige', (tester) async {
    await ouvrir(tester);
    await choisirMesure(tester, ponderee);
    verifier(
      tester,
      ecart: -5,
      debut: 'Le grand cercle est surtout sur la neige.',
      fin: grise,
      vitesse: '1/125 → 1/200\u00A0s.',
      mode: ponderee,
    );
  });

  testWidgets('spot au centre : la statue reste trop sombre, quel que soit le '
      'collimateur', (tester) async {
    await ouvrir(tester);
    await choisirMesure(tester, spot);
    for (final collimateur in [3, 0, 8]) {
      await viserCollimateur(tester, collimateur);
      verifier(
        tester,
        ecart: -5,
        debut: surNeige,
        fin: grise,
        vitesse: '1/125 → 1/200\u00A0s.',
        mode: spot,
        collimateur: collimateur,
      );
    }
    verifierBoutons(tester, {textes.mesViser});
  });

  testWidgets('spot sur le collimateur : la statue est bien exposée, la neige '
      'brûlée', (tester) async {
    await ouvrir(tester);
    await choisirMesure(tester, spot);
    await placerSpot(tester, PlaceSpot.collimateur);
    verifier(
      tester,
      ecart: 4,
      debut: surStatue,
      fin: brulee,
      vitesse: '1/125 → 1/25\u00A0s.',
      mode: spot,
      place: PlaceSpot.collimateur,
    );
    expect(find.textContaining('Brûlé\u00A0: 76\u00A0%'), findsOneWidget);
    verifierBoutons(tester, null);

    // Au bord de la statue, la mesure mélange les deux.
    await viserCollimateur(tester, 6);
    verifier(
      tester,
      ecart: -2,
      debut: 'à cheval',
      fin: 'Résultat\u00A0: la statue est trop sombre.',
      vitesse: '1/125 → 1/100\u00A0s.',
      mode: spot,
      place: PlaceSpot.collimateur,
      collimateur: 6,
    );
  });

  testWidgets('mémoriser : l’exposition de la statue est gardée au '
      'recadrage', (tester) async {
    await ouvrir(tester);
    await choisirMesure(tester, spot);
    await appuyer(tester, textes.mesViser);
    void surLaStatue({required bool vise, required String debut}) => verifier(
      tester,
      ecart: 4,
      debut: debut,
      fin: brulee,
      vitesse: '1/125 → 1/25\u00A0s.',
      mode: spot,
      vise: vise,
    );
    surLaStatue(vise: true, debut: surStatue);
    expect(find.textContaining('avant de revenir au cadrage'), findsOneWidget);
    verifierBoutons(tester, {textes.mesMemoriser, textes.mesRevenir});

    await appuyer(tester, textes.mesMemoriser);
    surLaStatue(vise: true, debut: 'Exposition mémorisée');
    verifierBoutons(tester, {textes.mesRevenir});

    await appuyer(tester, textes.mesRevenir);
    surLaStatue(vise: false, debut: 'Exposition mémorisée');
    expect(find.textContaining('le point est sur la statue.'), findsOneWidget);
    verifierBoutons(tester, {textes.mesViser});

    // La correction s'ajoute à l'exposition mémorisée.
    await corriger(tester, -2);
    expect(photo(tester).ecart, 2);

    // Viser de nouveau recommence la mesure.
    await appuyer(tester, textes.mesViser);
    expect(find.textContaining('Exposition mémorisée'), findsNothing);
    verifierBoutons(tester, {textes.mesMemoriser, textes.mesRevenir});
  });

  testWidgets('sans mémoriser, recadrer rend la main à la neige', (
    tester,
  ) async {
    await ouvrir(tester);
    await choisirMesure(tester, spot);
    await appuyer(tester, textes.mesViser);
    await appuyer(tester, textes.mesRevenir);
    verifier(
      tester,
      ecart: -5,
      debut: surNeige,
      fin: grise,
      vitesse: '1/125 → 1/200\u00A0s.',
      mode: spot,
    );
  });

  testWidgets('changer de mode, ou de place du spot, oublie l’exposition '
      'mémorisée et revient au cadrage', (tester) async {
    await ouvrir(tester);
    await choisirMesure(tester, spot);
    for (final changer in [
      () => choisirMesure(tester, evaluative),
      () => placerSpot(tester, PlaceSpot.collimateur),
    ]) {
      await appuyer(tester, textes.mesViser);
      await appuyer(tester, textes.mesMemoriser);
      await changer();
      await tester.pumpAndSettle();
      expect(photo(tester).cadre!.left, closeTo(320, 0.5));
      await choisirMesure(tester, spot);
      await placerSpot(tester, PlaceSpot.centre);
      expect(photo(tester).ecart, -5);
      verifierBoutons(tester, {textes.mesViser});
    }
  });

  testWidgets('correction : par tiers, de −3 à +3 IL, la statue bien exposée '
      'dès +1 IL 1/3', (tester) async {
    await ouvrir(tester);
    Future<bool> toucher(String aide) async {
      final bouton = find.ancestor(
        of: find.byTooltip(aide),
        matching: find.byType(IconButton),
      );
      if (tester.widget<IconButton>(bouton).onPressed == null) return false;
      await tester.tap(bouton);
      await tester.pump();
      return true;
    }

    for (var i = 1; i <= 4; i++) {
      expect(await toucher('Éclaircir'), isTrue);
    }
    verifier(
      tester,
      ecart: 1,
      debut: 'La correction éclaircit ensuite de 1\u00A0IL\u00A01/3.',
      fin: 'la statue est bien exposée, mais la neige est brûlée par endroits.',
      vitesse: '1/125 → 1/50\u00A0s.',
      correction: 4,
    );
    expect(find.textContaining('Brûlé\u00A0: 14\u00A0%'), findsOneWidget);
    await corriger(tester, 9);
    expect(photo(tester).ecart, 6);
    expect(await toucher('Éclaircir'), isFalse);
    await corriger(tester, -9);
    verifier(
      tester,
      ecart: -12,
      debut: 'La correction assombrit ensuite de 3\u00A0IL.',
      fin: 'la statue est trop sombre et la neige est gris foncé.',
      vitesse: '1/125 → 1/1000\u00A0s.',
      correction: -9,
    );
    expect(await toucher('Assombrir'), isFalse);
  });

  testWidgets('histogramme : celui de la photo affichée, recalculé seulement '
      'si l’exposition change', (tester) async {
    await ouvrir(tester);
    VueHistogramme vue() => tester.widget(find.byType(VueHistogramme));
    final depart = vue().histogramme;
    // Autre collimateur, même exposition : le même histogramme.
    await viserCollimateur(tester, 6);
    expect(vue().histogramme, same(depart));
    await corriger(tester, 9);
    expect(vue().histogramme.luminance.last, greaterThan(0));
    expect(depart.luminance.last, 0);
    expect(find.text('Hautes lumières écrêtées'), findsOneWidget);
  });

  testWidgets('réinitialiser : tout revient au départ', (tester) async {
    await ouvrir(tester);
    await choisirMesure(tester, spot);
    await viserCollimateur(tester, 5);
    await appuyer(tester, textes.mesViser);
    await appuyer(tester, textes.mesMemoriser);
    await corriger(tester, 5);
    await tester.tap(find.byTooltip('Revenir aux réglages de départ'));
    await tester.pumpAndSettle();
    verifier(
      tester,
      ecart: -3,
      debut: compromis,
      fin: grise,
      vitesse: '1/125\u00A0s.',
    );
    // La place du spot et la mémoire aussi.
    await choisirMesure(tester, spot);
    expect(photo(tester).ecart, -5);
    verifierBoutons(tester, {textes.mesViser});
  });

  testWidgets('visée : le cadre glisse, ou saute si les animations sont '
      'réduites', (tester) async {
    double gauche() => photo(tester).cadre!.left;
    await ouvrir(tester);
    await choisirMesure(tester, spot);
    await tester.tap(find.widgetWithText(OutlinedButton, textes.mesViser));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(gauche(), inExclusiveRange(95, 315));
    await tester.pumpAndSettle();
    expect(gauche(), closeTo(90, 0.5));

    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, textes.mesRevenir));
    await tester.pump();
    await tester.pump();
    expect(gauche(), closeTo(320, 0.5));
  });

  testWidgets('photo illisible : message, puis « Réessayer »', (tester) async {
    final lectures = [
      Completer<PixelsPhoto>(),
      Completer<PixelsPhoto>()..complete(statue),
    ];
    var n = 0;
    await ouvrir(tester, lirePhoto: () => lectures[n++].future);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
    lectures.first.completeError(Exception('fichier abîmé'));
    await tester.pump();
    expect(find.text(textes.photoIllisible), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pump();
    await tester.pump();
    expect(photo(tester).ecart, -3);
    expect(find.text(textes.photoIllisible), findsNothing);
  });

  testWidgets('écran quitté pendant la lecture : aucune erreur', (
    tester,
  ) async {
    final lecture = Completer<PixelsPhoto>();
    await ouvrir(tester, lirePhoto: () => lecture.future);
    await tester.pumpWidget(const SizedBox());
    lecture.complete(statue);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('TalkBack : l’image est décrite, le viseur se règle, le résultat '
      'est annoncé', (tester) async {
    final semantique = tester.ensureSemantics();
    await ouvrir(tester);
    expect(
      tester.getSemantics(viseur),
      isSemantics(isImage: true, label: photoStatue.description(textes)),
    );
    expect(
      reglageViseur.evaluate().single,
      isSemantics(
        isSlider: true,
        value: 'Collimateur gauche\u00A0: la statue',
        increasedValue: 'Collimateur centre\u00A0: la neige',
      ),
    );
    tester.semantics.increase(reglageViseur);
    await tester.pump();
    expect(photo(tester).ecart, -4);
    final message = find.textContaining('Résultat');
    expect(
      tester.getSemantics(message),
      isSemantics(label: tester.widget<Text>(message).data, isLiveRegion: true),
    );
    expect(
      tester.getSemantics(find.text(textes.aSavoirTitre)),
      isSemantics(label: textes.aSavoirTitre, isHeader: true),
    );

    // Pendant la visée, la statue est au centre : la valeur suit.
    await choisirMesure(tester, spot);
    await appuyer(tester, textes.mesViser);
    expect(
      reglageViseur.evaluate().single,
      isSemantics(value: 'Collimateur centre\u00A0: la statue'),
    );
    semantique.dispose();
  });

  testWidgets('« Voir aussi » : quatre outils, sans la Prise de vue sur le '
      'web ; le RAW s’ouvre à la page qui en parle', (tester) async {
    for (final web in [false, true]) {
      await ouvrir(tester, web: web);
      await montrer(tester, find.text(textes.voirAussiTitre));
      for (final lien in voirAussiMesure(textes)) {
        expect(
          find.text(texteVoirAussi(textes, lien)),
          web && lien.outil == OutilId.priseDeVue
              ? findsNothing
              : findsOneWidget,
          reason: '${lien.outil.name}, web : $web',
        );
      }
      await tester.pumpWidget(const SizedBox());
    }
    await ouvrir(tester);
    final raw = voirAussiMesure(textes)
        .singleWhere((l) => l.outil == OutilId.raw);
    await montrer(tester, find.text(texteVoirAussi(textes, raw)));
    await tester.tap(find.text(texteVoirAussi(textes, raw)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
      tester.widget<EcranRaw>(find.byType(EcranRaw)).prereglage!.etapeRaw,
      EtapeRaw.rawContreJpeg,
    );
  });

  testWidgets('zones tactiles ≥ 48 dp, toutes nommées', (tester) async {
    final semantique = tester.ensureSemantics();
    await ouvrir(tester);
    await choisirMesure(tester, spot);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantique.dispose();
  });

  for (final MapEntry(key: jourNuit, value: theme) in themes.entries) {
    testWidgets('320 × 640, texte ×2, thème $jourNuit : aucun débordement', (
      tester,
    ) async {
      await ouvrir(
        tester,
        theme: theme,
        taille: const Size(320, 640),
        echelle: 2,
      );
      // L'image rétrécit, mais les collimateurs restent lisibles.
      expect(tester.getSize(viseur).width, greaterThanOrEqualTo(160));
      await montrer(tester, find.text(nomMesure(textes, spot)));
      await choisirMesure(tester, spot);
      expect(zone(tester).mode, spot);
      for (var i = 0; i < 60; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pump();
      }
      expect(
        find.text(texteVoirAussi(textes, voirAussiMesure(textes).last)),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  // En dernier : les vraies polices restent chargées.
  testWidgets('360 × 780 : l’image et le résultat se voient sans défiler, et '
      'l’image reste en haut', (tester) async {
    await chargerPolices(tester);
    await ouvrir(tester, taille: const Size(360, 780));
    final avant = tester.getRect(viseur);
    expect(avant.width, closeTo(328, 1));
    expect(
      tester.getRect(find.textContaining('Résultat')).bottom,
      lessThan(780),
    );
    for (var i = 0; i < 12; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
    }
    expect(tester.getRect(viseur), avant);
    expect(
      tester
          .getRect(
            find.text(texteVoirAussi(textes, voirAussiMesure(textes).last)),
          )
          .bottom,
      inInclusiveRange(avant.bottom, 780),
    );
  });

  for (final taille in [const Size(780, 360), const Size(914, 411)]) {
    testWidgets('paysage, ${taille.width.round()} × ${taille.height.round()} : '
        'l’image se voit entière, le résultat à côté', (tester) async {
      await chargerPolices(tester);
      const barre = 24.0;
      tester.view.padding = const FakeViewPadding(top: barre, bottom: barre);
      await ouvrir(tester, taille: taille);
      final bas = taille.height - barre;
      final cadre = tester.getRect(viseur);
      expect(cadre.bottom, lessThan(bas));
      final texte = tester.getRect(find.textContaining('Résultat'));
      expect(texte.left, greaterThan(cadre.right));
      expect(texte.bottom, lessThan(bas));
    });
  }
}
