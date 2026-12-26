import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/balance_blancs.dart';
import 'package:phanelie/calcul/prereglage.dart';
import 'package:phanelie/commun/curseur_gradue.dart';
import 'package:phanelie/outils/balance_blancs/ecran_balance_blancs.dart';
import 'package:phanelie/outils/balance_blancs/photo_balance_blancs.dart';
import 'package:phanelie/outils/balance_blancs/preferences_balance_blancs.dart';
import 'package:phanelie/outils/balance_blancs/textes_balance_blancs.dart';
import 'package:phanelie/outils/balance_blancs/visuels_balance_blancs.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../commun/aide_widgets.dart';

const ins = '\u00A0';
const fine = '\u202F';

Future<void> ouvrir(
  WidgetTester tester, {
  Prereglage? prereglage,
  ThemeData? theme,
  int manches = manchesDefi,
  ValueChanged<double>? onDefiTermine,
  bool grand = true,
  Future<PixelsPhoto> Function()? lirePhoto,
}) async {
  if (grand) {
    tester.view
      ..physicalSize = const Size(800, 3000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  await tester.pumpWidget(
    AppliTest(
      theme: theme ?? themes['jour'],
      home: EcranBalanceBlancs(
        prereglage: prereglage,
        manches: manches,
        hasard: Random(1),
        onDefiTermine: onDefiTermine,
        lirePhoto: lirePhoto,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> toucher(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Finder pastille(String nom) => find.widgetWithText(ChoiceChip, nom);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PreferencesBalanceBlancs.instance.reinitialiser();
  });

  testWidgets('bougie : lumière de la scène, pas réglage de l’appareil '
      '(décision 22)', (tester) async {
    await ouvrir(tester);
    // Sept lumières de scène, six réglages : une seule pastille « Bougie ».
    expect(find.byType(ChoiceChip), findsNWidgets(13));
    expect(pastille('Bougie'), findsOneWidget);
    expect(pastille('Néon'), findsNWidgets(2));
    // Une fiche à 1 900 K : le réglage commence à 2 500 K, « − » inactif.
    await tester.pumpWidget(const SizedBox());
    await ouvrir(tester, prereglage: const Prereglage(reglageK: 1900));
    expect(find.text('2${fine}500${ins}K'), findsOneWidget);
    final moins = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.remove),
    );
    expect(moins.onPressed, isNull);
  });

  testWidgets('Découverte : aides sous le curseur (§ 3, décision 24)', (
    tester,
  ) async {
    await ouvrir(tester);
    expect(find.text(textes.bbAideReglage), findsOneWidget);
    expect(find.text(textes.bbAideAuto), findsOneWidget);
    // Sous le curseur de température.
    expect(
      tester.getTopLeft(find.text(textes.bbAideReglage)).dy,
      greaterThan(tester.getTopLeft(find.byType(CurseurGradue).first).dy),
    );
  });

  testWidgets('4 000 K demandés par une fiche : réglage libre, pas un néon '
      '(E2)', (tester) async {
    await ouvrir(tester, prereglage: const Prereglage(reglageK: 4000));
    expect(find.text('Réglage libre'), findsOneWidget);
    expect(find.textContaining('Dominante magenta'), findsNothing);
    expect(find.textContaining('Réglage néon'), findsNothing);
    expect(find.text('Préréglage néon'), findsNothing);
    expect(tester.widget<ChoiceChip>(pastille('Néon').last).selected, isFalse);
  });

  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    for (final mode in ModeBalanceBlancs.values) {
      testWidgets('petit écran, mode ${mode.name} ($nom)', (tester) async {
        petitEcran(tester);
        await ouvrir(
          tester,
          theme: theme,
          grand: false,
          prereglage: Prereglage(modeBalanceBlancs: mode),
        );
        await tester.drag(find.byType(ListView).first, const Offset(0, -3000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final mode in ModeBalanceBlancs.values) {
    testWidgets('360 × 780, mode ${mode.name} : la photo reste en haut', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(360, 780)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await ouvrir(
        tester,
        grand: false,
        prereglage: Prereglage(modeBalanceBlancs: mode),
      );
      final photo = find.byType(PhotoBalance);
      final avant = tester.getRect(photo);
      expect(avant.top, greaterThanOrEqualTo(0));
      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(tester.getRect(photo), avant);
      // Le curseur, en bas de page, se règle sous la photo entière.
      final curseur = find.widgetWithText(CurseurGradue, 'Température');
      if (mode != ModeBalanceBlancs.pipette) {
        expect(tester.getRect(curseur).top, greaterThan(avant.bottom));
        expect(tester.getRect(curseur).bottom, lessThanOrEqualTo(780));
      }
    });
  }

  testWidgets('départ : soleil sous le soleil, blancs neutres', (tester) async {
    await ouvrir(tester);
    expect(
      find.text('Réglage accordé à la lumière$ins: les blancs restent blancs.'),
      findsOneWidget,
    );
    expect(find.text('5${fine}500${ins}K'), findsOneWidget);
    final photo = tester.widget<PhotoBalance>(find.byType(PhotoBalance));
    expect(photo.correction.r, closeTo(1, 1e-9));
    expect(photo.correction.b, closeTo(1, 1e-9));
  });

  testWidgets('réglage ampoule en plein soleil : la photo bleuit', (
    tester,
  ) async {
    await ouvrir(tester);
    await toucher(tester, pastille('Ampoule').last);
    expect(
      find.text(
        'Réglage ampoule (3${fine}200${ins}K) en plein soleil '
        '(5${fine}500${ins}K)$ins: la photo bleuit.',
      ),
      findsOneWidget,
    );
    final photo = tester.widget<PhotoBalance>(find.byType(PhotoBalance));
    expect(photo.correction.b, greaterThan(photo.correction.r));
  });

  testWidgets('scène au néon : la teinte se déplie', (tester) async {
    await ouvrir(tester);
    expect(find.text('Teinte'), findsNothing);
    await toucher(tester, pastille('Néon').first);
    expect(find.text('Teinte'), findsOneWidget);
    expect(find.textContaining('Dominante verte'), findsOneWidget);
  });

  testWidgets('curseur : − baisse la température, réglage libre', (
    tester,
  ) async {
    await ouvrir(tester);
    // Un cran ≈ 5 mireds, sous le seuil de dominante (10 mireds).
    for (var i = 0; i < 4; i++) {
      await toucher(tester, find.byTooltip('Température plus basse'));
    }
    expect(find.text('Réglage libre'), findsOneWidget);
    expect(find.textContaining('la photo bleuit'), findsOneWidget);
  });

  testWidgets('préréglage : scène et réglage en kelvins', (tester) async {
    await ouvrir(
      tester,
      prereglage: const Prereglage(sceneK: 3200, reglageK: 5500),
    );
    expect(find.textContaining('sous une ampoule'), findsOneWidget);
    expect(find.textContaining('vire à l’orange'), findsOneWidget);
  });

  testWidgets('appui long : la photo sans dominante', (tester) async {
    await ouvrir(tester);
    await toucher(tester, pastille('Bougie').last);
    final geste = await tester.startGesture(
      tester.getCenter(find.byType(PhotoBalance)),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Sans dominante'), findsOneWidget);
    await geste.up();
    await tester.pump();
    expect(find.text('Sans dominante'), findsNothing);
  });

  group('Défi', () {
    Future<void> jouer(WidgetTester tester, int manches) async {
      for (var i = 1; i <= manches; i++) {
        expect(find.text('MANCHE $i SUR $manches'), findsOneWidget);
        await toucher(tester, find.text('Valider'));
        expect(find.textContaining('Votre réglage$ins:'), findsOneWidget);
        if (i < manches) await toucher(tester, find.text('Manche suivante'));
      }
    }

    testWidgets('partie complète : score, record mémorisé', (tester) async {
      double? score;
      await ouvrir(
        tester,
        prereglage: const Prereglage(modeBalanceBlancs: ModeBalanceBlancs.defi),
        onDefiTermine: (s) => score = s,
      );
      await jouer(tester, manchesDefi);
      expect(score, isNotNull);
      expect(find.textContaining('Écart moyen$ins:'), findsOneWidget);
      expect(find.text('Nouveau record$ins!'), findsOneWidget);
      expect(
        PreferencesBalanceBlancs.instance.meilleurScore.value,
        scoreMemorise(score!),
      );
      await toucher(tester, find.text('Rejouer'));
      expect(find.text('MANCHE 1 SUR 5'), findsOneWidget);
    });

    testWidgets('3 manches (parcours) : pas de record', (tester) async {
      double? score;
      await ouvrir(
        tester,
        manches: 3,
        prereglage: const Prereglage(modeBalanceBlancs: ModeBalanceBlancs.defi),
        onDefiTermine: (s) => score = s,
      );
      await jouer(tester, 3);
      expect(score, isNotNull);
      expect(find.text('Nouveau record$ins!'), findsNothing);
      expect(PreferencesBalanceBlancs.instance.meilleurScore.value, isNull);
    });

    testWidgets('deux appuis sur « Valider » : la manche se termine (E6)', (
      tester,
    ) async {
      await ouvrir(
        tester,
        prereglage: const Prereglage(modeBalanceBlancs: ModeBalanceBlancs.defi),
      );
      await tester.ensureVisible(find.text('Valider'));
      await tester.pumpAndSettle();
      // Deux appuis dans la même image.
      await tester.tap(find.text('Valider'));
      await tester.tap(find.text('Valider'));
      await tester.pumpAndSettle();
      expect(find.text('Manche suivante'), findsOneWidget);
      expect(find.text('Valider'), findsNothing);
      await toucher(tester, find.text('Manche suivante'));
      expect(find.text('MANCHE 2 SUR 5'), findsOneWidget);
    });

    testWidgets('curseur figé après validation', (tester) async {
      await ouvrir(
        tester,
        prereglage: const Prereglage(modeBalanceBlancs: ModeBalanceBlancs.defi),
      );
      await toucher(tester, find.text('Valider'));
      final moins = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.remove),
      );
      expect(moins.onPressed, isNull);
    });
  });

  group('Pipette', () {
    Future<void> toucherPhoto(WidgetTester tester, double x, double y) async {
      final zone = tester.getRect(
        find.descendant(
          of: find.byType(PhotoBalance),
          matching: find.byType(AspectRatio),
        ),
      );
      await tester.tapAt(
        Offset(zone.left + zone.width * x, zone.top + zone.height * y),
      );
      // La photo, décodée hors de l'horloge du test, arrive au tour suivant.
      await tester.runAsync(() async {});
      await tester.pumpAndSettle();
    }

    testWidgets('mur blanc : neutralisé, lumière estimée', (tester) async {
      await ouvrir(
        tester,
        prereglage: const Prereglage(
          modeBalanceBlancs: ModeBalanceBlancs.pipette,
        ),
      );
      await tester.runAsync(chargerPhotoBalanceBlancs);
      expect(find.textContaining('Touchez une zone'), findsOneWidget);
      expect(find.text(photoBalanceBlancs.credit(textes)), findsOneWidget);
      await toucherPhoto(tester, 0.2, 0.75);
      expect(
        find.textContaining('Lumière estimée$ins: environ'),
        findsOneWidget,
      );
      final photo = tester.widget<PhotoBalance>(find.byType(PhotoBalance));
      expect(photo.point, isNotNull);
      expect(photo.correction.b, greaterThan(photo.correction.r));
    });

    testWidgets('ciel sous une lumière chaude : faux gris signalé (E3)', (
      tester,
    ) async {
      await ouvrir(
        tester,
        prereglage: const Prereglage(
          modeBalanceBlancs: ModeBalanceBlancs.pipette,
        ),
      );
      await tester.runAsync(chargerPhotoBalanceBlancs);
      await toucherPhoto(tester, 0.08, 0.1); // ciel
      expect(
        find.textContaining('Cette zone paraît grise, mais elle est colorée'),
        findsOneWidget,
      );
      expect(
        find.textContaining('La lumière est à 3${fine}600${ins}K'),
        findsOneWidget,
      );
      expect(find.textContaining('Lumière estimée'), findsNothing);
    });

    testWidgets('photo illisible une fois : le toucher suivant mesure', (
      tester,
    ) async {
      var lectures = 0;
      await ouvrir(
        tester,
        prereglage: const Prereglage(
          modeBalanceBlancs: ModeBalanceBlancs.pipette,
        ),
        lirePhoto: () => lectures++ == 0
            ? Future.error(StateError('mémoire pleine'))
            : chargerPhotoBalanceBlancs(),
      );
      await tester.runAsync(chargerPhotoBalanceBlancs);
      await toucherPhoto(tester, 0.2, 0.75);
      expect(find.textContaining('Lumière estimée'), findsNothing);
      await toucherPhoto(tester, 0.2, 0.75);
      expect(
        find.textContaining('Lumière estimée$ins: environ'),
        findsOneWidget,
      );
      expect(lectures, 2);
    });

    testWidgets('E13 : une nouvelle mesure efface la précédente', (
      tester,
    ) async {
      await ouvrir(
        tester,
        prereglage: const Prereglage(
          modeBalanceBlancs: ModeBalanceBlancs.pipette,
        ),
      );
      await tester.runAsync(chargerPhotoBalanceBlancs);
      await toucherPhoto(tester, 0.2, 0.75);
      await toucherPhoto(tester, 0.53, 0.82); // gazon
      expect(find.textContaining('Lumière estimée'), findsNothing);
      expect(find.textContaining('trop colorée'), findsOneWidget);
    });

    testWidgets('pastilles « Lumière chaude » et « Lumière froide » '
        '(décision 23)', (tester) async {
      await ouvrir(
        tester,
        prereglage: const Prereglage(
          modeBalanceBlancs: ModeBalanceBlancs.pipette,
        ),
      );
      expect(
        [for (final p in PhotoPipette.values) nomPhotoPipette(textes, p)],
        ['Lumière chaude', 'Lumière froide'],
      );
      expect(pastille('Lumière chaude'), findsOneWidget);
      expect(pastille('Lumière froide'), findsOneWidget);
      expect(
        tester.widget<ChoiceChip>(pastille('Lumière chaude')).selected,
        isTrue,
      );
      expect(find.text('Intérieur'), findsNothing);
      expect(find.text('À l’ombre'), findsNothing);
    });

    testWidgets('TalkBack : photo et zone à toucher en un seul élément (§ 7)', (
      tester,
    ) async {
      final semantique = tester.ensureSemantics();
      await ouvrir(
        tester,
        prereglage: const Prereglage(
          modeBalanceBlancs: ModeBalanceBlancs.pipette,
        ),
      );
      final noeud = tester.getSemantics(
        find.bySemanticsLabel(RegExp('^Photo à corriger')),
      );
      expect(noeud, isSemantics(isImage: true, hasTapAction: true));
      expect(
        noeud.getSemanticsData().label,
        contains(photoBalanceBlancs.description(textes)),
      );
      semantique.dispose();
    });

    testWidgets('changer de photo efface la mesure', (tester) async {
      await ouvrir(
        tester,
        prereglage: const Prereglage(
          modeBalanceBlancs: ModeBalanceBlancs.pipette,
        ),
      );
      await tester.runAsync(chargerPhotoBalanceBlancs);
      await toucherPhoto(tester, 0.2, 0.75);
      await toucher(tester, pastille('Lumière froide'));
      expect(find.textContaining('Lumière estimée'), findsNothing);
      final photo = tester.widget<PhotoBalance>(find.byType(PhotoBalance));
      expect(photo.point, isNull);
    });
  });

  // En dernier : les vraies polices restent chargées.
  testWidgets('320 × 640, texte ×2 : les onglets restent entiers, sur une '
      'ligne', (tester) async {
    await chargerPolices(tester);
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await ouvrir(tester, grand: false);
    final onglets = find.byType(SegmentedButton<ModeBalanceBlancs>);
    final cadre = tester.getRect(onglets);
    final largeur = cadre.width / 3;
    for (final (i, nom) in ['Découverte', 'Défi', 'Pipette'].indexed) {
      final texte = find.descendant(of: onglets, matching: find.text(nom));
      final r = tester.getRect(texte);
      expect(r.left, greaterThanOrEqualTo(cadre.left + i * largeur));
      expect(r.right, lessThanOrEqualTo(cadre.left + (i + 1) * largeur));
      // Une seule ligne : la hauteur du mot le plus court.
      expect(
        tester.getSize(texte).height,
        tester.getSize(find.text('Défi')).height,
        reason: nom,
      );
    }
    expect(tester.takeException(), isNull);
  });
}
