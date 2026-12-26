import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/image_lineaire.dart';
import 'package:phanelie/calcul/prereglage.dart';
import 'package:phanelie/calcul/raw.dart';
import 'package:phanelie/commun/curseur_gradue.dart';
import 'package:phanelie/outils/balance_blancs/ecran_balance_blancs.dart';
import 'package:phanelie/outils/compression_jpeg/ecran_compression_jpeg.dart';
import 'package:phanelie/outils/raw/ecran_raw.dart';
import 'package:phanelie/outils/raw/extraits_raw.dart';
import 'package:phanelie/outils/raw/traitement_raw.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../commun/aide_widgets.dart';

const ins = '\u00A0';

/// Vues demandées (dans l'ordre) ; calcul direct, sans isolate.
final List<DemandeVue> demandes = [];

Future<Uint8List> calculer(DemandeVue d, ImageLineaire scene) async {
  demandes.add(d);
  return calculerVue(d, scene);
}

/// Laisse finir le calcul en cours et le décodage des pixels (hors du
/// temps simulé) : un seul calcul à la fois, la dernière demande ensuite.
Future<void> attendre(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump();
  }
}

Future<void> ouvrir(
  WidgetTester tester, {
  ThemeData? theme,
  EtapeRaw? etape,
  bool grand = true,
  Future<Uint8List> Function(DemandeVue, ImageLineaire) calcul = calculer,
}) async {
  if (grand) {
    tester.view
      ..physicalSize = const Size(800, 3000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  await tester.runAsync(() async {
    await chargerScenes();
    await tester.pumpWidget(
      AppliTest(
        theme: theme ?? themes['jour'],
        home: EcranRaw(
          prereglage: etape == null ? null : Prereglage(etapeRaw: etape),
          calculer: calcul,
        ),
      ),
    );
  });
  await attendre(tester);
}

Future<void> toucher(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await attendre(tester);
}

void main() {
  setUp(() {
    demandes.clear();
    SharedPreferences.setMockInitialValues({});
  });

  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    for (final etape in EtapeRaw.values) {
      testWidgets('petit écran, ${etape.name} ($nom)', (tester) async {
        petitEcran(tester);
        await ouvrir(tester, theme: theme, etape: etape, grand: false);
        await tester.drag(find.byType(ListView).first, const Offset(0, -3000));
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('page 1 : l’image s’affiche, exposition et saturation', (
    tester,
  ) async {
    final semantique = tester.ensureSemantics();
    await ouvrir(tester);
    expect(find.text('1. LES PHOTOSITES'), findsOneWidget);
    expect(find.byType(RawImage), findsWidgets);
    expect(find.textContaining('Aucun photosite saturé'), findsOneWidget);
    expect(find.textContaining('(hachurés)'), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp('extrait «${ins}Paysage$ins» agrandi')),
      findsOneWidget,
    );
    semantique.dispose();
    for (var i = 0; i < 6; i++) {
      await toucher(tester, find.byTooltip('Plus de lumière'));
    }
    expect(find.text('+2${ins}IL'), findsOneWidget);
    expect(find.textContaining('des photosites saturés'), findsOneWidget);
    expect(find.textContaining('(hachurés)'), findsOneWidget);
    expect(demandes.last.tiers, 6);
  });

  testWidgets('page 1 : quatre bandes des ombres, dont celle du JPEG (§ 3)', (
    tester,
  ) async {
    await ouvrir(tester);
    for (final libelle in [
      '8${ins}bits sans courbe$ins: 4 niveaux',
      'JPEG, 8${ins}bits avec courbe$ins: 34 niveaux',
      'RAW 12${ins}bits$ins: 64 niveaux',
      'RAW 14${ins}bits$ins: 256 niveaux',
    ]) {
      expect(find.text(libelle), findsOneWidget, reason: libelle);
    }
    // Une bande décodée sous chaque libellé.
    final bandes = find.byWidgetPredicate(
      (w) => w is RawImage && w.fit == BoxFit.fill && w.image?.height == 1,
    );
    expect(bandes, findsNWidgets(4));
  });

  testWidgets('Suivant / Précédent, et cache au retour', (tester) async {
    await ouvrir(tester);
    await toucher(tester, find.text('Suivant'));
    expect(find.text('2. LA MATRICE DE BAYER'), findsOneWidget);
    final n = demandes.length;
    await toucher(tester, find.text('Précédent'));
    expect(find.text('1. LES PHOTOSITES'), findsOneWidget);
    expect(demandes.length, n, reason: 'page déjà calculée : pas de calcul');
  });

  testWidgets('page 3 : méthodes de dématriçage', (tester) async {
    await ouvrir(tester, etape: EtapeRaw.dematricage);
    expect(demandes.last.methode, Dematricage.bilineaire);
    await toucher(tester, find.text('Mosaïque'));
    expect(demandes.last.methode, isNull);
    await toucher(tester, find.text('Plus proche voisin'));
    expect(demandes.last.methode, Dematricage.plusProcheVoisin);
  });

  testWidgets('page 4 : balance appliquée, réglage, lien', (tester) async {
    await ouvrir(tester, etape: EtapeRaw.balanceEtCouleurs);
    await toucher(tester, find.text('Balance appliquée'));
    expect(demandes.last.balance, isTrue);
    await toucher(tester, find.byTooltip('Température plus basse'));
    expect(demandes.last.reglageK, lessThan(lumiereExtraitsK));
    await toucher(tester, find.text('Ouvrir l’outil Balance des blancs'));
    await tester.pumpAndSettle();
    expect(find.byType(EcranBalanceBlancs), findsOneWidget);
  });

  testWidgets('page 4 : régler la température dès l’ouverture applique la '
      'balance (E7)', (tester) async {
    await ouvrir(tester, etape: EtapeRaw.balanceEtCouleurs);
    bool choisie(String nom) => tester
        .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, nom))
        .selected;
    expect(choisie('Brut'), isTrue, reason: 'à l’ouverture');
    expect(choisie('Balance appliquée'), isFalse);
    await toucher(tester, find.byTooltip('Température plus basse'));
    expect(choisie('Brut'), isFalse);
    expect(choisie('Balance appliquée'), isTrue);
    expect(demandes.last.balance, isTrue);
    expect(demandes.last.reglageK, lessThan(lumiereExtraitsK));
  });

  testWidgets('page 5 : dosage de la courbe', (tester) async {
    await ouvrir(tester, etape: EtapeRaw.courbeGamma);
    expect(find.text('Aucune (linéaire)'), findsOneWidget);
    expect(find.text(textes.rawLectureCourbe), findsOneWidget);
    await toucher(tester, find.byTooltip('Plus de courbe'));
    expect(demandes.last.dosage, closeTo(0.05, 1e-9));
  });

  testWidgets('page 6 : photo ratée, assombrie, puis RAW et JPEG', (
    tester,
  ) async {
    await ouvrir(tester, etape: EtapeRaw.rawContreJpeg);
    expect(demandes.last.correction, 0, reason: 'la photo ratée d’abord');
    expect(find.textContaining('trop de lumière'), findsOneWidget);
    await toucher(tester, find.byTooltip('Assombrir'));
    expect(demandes.last.correction, -1);
    expect(find.textContaining('Continuez'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await toucher(tester, find.byTooltip('Assombrir'));
    }
    expect(demandes.last.correction, -4);
    expect(find.textContaining('sont revenus'), findsOneWidget);
    await toucher(tester, find.text('JPEG'));
    expect(demandes.last.format, FormatFichier.jpeg);
    expect(find.textContaining('mauvaise couleur'), findsOneWidget);
  });

  testWidgets('page 6 : deux gestes dans l’ordre, puis « Pourquoi »', (
    tester,
  ) async {
    await ouvrir(tester, etape: EtapeRaw.rawContreJpeg);
    final hauteurs = [
      for (final t in [
        textes.rawTitreCorriger,
        textes.rawTitreComparer,
        textes.rawTitrePourquoi,
      ])
        tester.getTopLeft(find.text(t)).dy,
    ];
    expect(hauteurs, [...hauteurs]..sort());
  });

  testWidgets('page 6 : sous « Pourquoi », le bouton ouvre La compression '
      'JPEG', (tester) async {
    await ouvrir(tester, etape: EtapeRaw.rawContreJpeg);
    final bouton = find.text('Et sur une photo trop sombre$ins?');
    expect(
      tester.getTopLeft(bouton).dy,
      greaterThan(tester.getTopLeft(find.text(textes.rawTitrePourquoi)).dy),
    );
    await toucher(tester, bouton);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(EcranCompressionJpeg), findsOneWidget);
  });

  testWidgets('légende à jour dès les extraits chargés, avant toute image', (
    tester,
  ) async {
    // Calcul qui ne rend jamais d'image : seule l'arrivée des extraits
    // peut mettre la légende à jour.
    await ouvrir(
      tester,
      etape: EtapeRaw.rawContreJpeg,
      calcul: (d, s) {
        demandes.add(d);
        return Completer<Uint8List>().future;
      },
    );
    expect(demandes, isNotEmpty);
    expect(find.textContaining('trop de lumière'), findsOneWidget);
  });

  testWidgets('un seul calcul à la fois ; la même vue demandée deux fois ne '
      'libère pas l’image affichée (E4)', (tester) async {
    // Calculs retenus jusqu'à ce que le test les libère, dans l'ordre.
    final retenus = <(DemandeVue, ImageLineaire, Completer<Uint8List>)>[];
    var enCours = 0, auPlus = 0;
    Future<Uint8List> retenir(DemandeVue d, ImageLineaire scene) {
      final fini = Completer<Uint8List>();
      retenus.add((d, scene, fini));
      auPlus = max(auPlus, ++enCours);
      return fini.future.whenComplete(() => enCours--);
    }

    Future<void> liberer() async {
      final (d, scene, fini) = retenus.removeAt(0);
      fini.complete(calculerVue(d, scene));
      await attendre(tester);
    }

    await ouvrir(tester, calcul: retenir);
    await liberer(); // vue de départ (0 IL)
    final plus = find.byTooltip('Plus de lumière');
    await toucher(tester, plus); // +1/3 : calcul retenu
    await toucher(tester, find.byTooltip('Moins de lumière')); // déjà prête
    await toucher(tester, plus); // +1/3 de nouveau, toujours en calcul
    await liberer(); // +1/3 affichée
    await toucher(tester, plus); // +2/3
    // Le plus ancien calcul retenu se termine, puis l'écran se redessine
    // avec l'image affichée : elle ne doit pas avoir été libérée.
    await liberer();
    await toucher(tester, plus);
    while (retenus.isNotEmpty) {
      await liberer();
    }
    expect(tester.takeException(), isNull);
    expect(auPlus, 1);
    expect(find.text('+1${ins}IL'), findsOneWidget);
  });

  testWidgets('au plus 48 vues gardées : la plus ancienne est recalculée '
      '(E8)', (tester) async {
    await ouvrir(tester);
    ui.Image? affichee() => tester
        .widget<RawImage>(
          find.descendant(
            of: find.byType(VueExtrait),
            matching: find.byType(RawImage),
          ),
        )
        .image;
    // Chaque toucher change la vue : attendre qu'elle soit affichée, pour
    // qu'aucune ne soit sautée.
    Future<void> regler(Finder f) async {
      final avant = affichee();
      await toucher(tester, f);
      for (var i = 0; i < 400 && affichee() == avant; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pump();
      }
      expect(affichee(), isNot(same(avant)));
    }

    final plus = find.byTooltip('Plus de lumière');
    final moins = find.byTooltip('Moins de lumière');
    Finder extrait(ExtraitRaw e) =>
        find.widgetWithText(ChoiceChip, nomExtrait(textes, e));
    // 19 expositions (−3 IL à +3 IL) sur chacun des 3 extraits : 57 vues.
    for (var i = 0; i < 9; i++) {
      await regler(moins);
    }
    for (var i = 0; i < 18; i++) {
      await regler(plus); // Paysage, jusqu'à +3 IL
    }
    await regler(extrait(ExtraitRaw.briques));
    for (var i = 0; i < 18; i++) {
      await regler(moins); // Briques, jusqu'à −3 IL
    }
    await regler(extrait(ExtraitRaw.tissu));
    for (var i = 0; i < 18; i++) {
      await regler(plus); // Tissu, jusqu'à +3 IL
    }
    expect(demandes.toSet(), hasLength(57));
    expect(demandes, hasLength(57), reason: 'chaque vue calculée une fois');
    // Retour à la toute première vue (Paysage, 0 IL) : oubliée, recalculée.
    final premiere = demandes.first;
    await regler(extrait(ExtraitRaw.paysage));
    for (var i = 0; i < 9; i++) {
      await regler(moins);
    }
    expect(demandes.last, premiere);
    expect(demandes.where((d) => d == premiere), hasLength(2));
  });

  testWidgets('extraits photographiques : crédit de l’extrait choisi', (
    tester,
  ) async {
    await ouvrir(tester);
    expect(find.text(ExtraitRaw.paysage.photo.credit(textes)), findsOneWidget);
    await toucher(tester, find.widgetWithText(ChoiceChip, 'Tissu'));
    expect(find.text(ExtraitRaw.tissu.photo.credit(textes)), findsOneWidget);
    expect(find.text(ExtraitRaw.paysage.photo.credit(textes)), findsNothing);
    expect(demandes.last.extrait, ExtraitRaw.tissu);
  });

  testWidgets('extraits illisibles une fois : « Réessayer », puis l’extrait', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(800, 3000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(chargerScenes);
    var lectures = 0;
    await tester.pumpWidget(
      AppliTest(
        theme: themes['jour'],
        home: EcranRaw(
          calculer: calculer,
          lireScenes: () => lectures++ == 0
              ? Future.error(const FormatException('photo illisible'))
              : chargerScenes(),
        ),
      ),
    );
    await tester.pump();
    final sablier = find.descendant(
      of: find.byType(VueExtrait),
      matching: find.byType(CircularProgressIndicator),
    );
    expect(find.text(textes.photoIllisible), findsOneWidget);
    expect(sablier, findsNothing);
    await tester.tap(find.text('Réessayer'));
    final vue = find.byType(InteractiveViewer);
    for (var i = 0; i < 200 && vue.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    expect(vue, findsOneWidget);
    expect(find.text(textes.photoIllisible), findsNothing);
    expect(lectures, 2);
  });

  group('extrait gardé en haut', () {
    void ecran(WidgetTester tester, Size taille) {
      tester.view
        ..physicalSize = taille
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    double defilement(WidgetTester tester) => tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          ),
        )
        .position
        .pixels;

    /// Laisse finir un défilement (élan, retour en butée) sans attendre la
    /// fin de toutes les animations : le sablier tourne tant que l'extrait
    /// n'est pas décodé.
    Future<void> finirDefilement(WidgetTester tester) async {
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    /// Attend (en temps réel, 2 s au plus) que l'extrait soit affiché.
    Future<void> attendreExtrait(WidgetTester tester) async {
      final vue = find.byType(InteractiveViewer);
      for (var i = 0; i < 200 && vue.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      expect(vue, findsOneWidget);
    }

    TransformationController zoom(WidgetTester tester) => tester
        .widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .transformationController!;

    testWidgets('360 × 780, page 6 défilée en bas : extrait au-dessus', (
      tester,
    ) async {
      ecran(tester, const Size(360, 780));
      await ouvrir(tester, etape: EtapeRaw.rawContreJpeg, grand: false);
      final extrait = find.byType(VueExtrait);
      expect(
        find.descendant(of: find.byType(ListView), matching: extrait),
        findsNothing,
      );
      final avant = tester.getRect(extrait);
      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await finirDefilement(tester);
      expect(defilement(tester), greaterThan(0));
      expect(tester.getRect(extrait), avant);
      // Le curseur, plus haut dans la page, se règle avec la photo en vue.
      final reglage = find.widgetWithText(CurseurGradue, 'Assombrir la photo');
      await tester.dragUntilVisible(
        reglage,
        find.byType(ListView),
        const Offset(0, 60),
      );
      await tester.ensureVisible(reglage);
      await finirDefilement(tester);
      expect(tester.getRect(extrait), avant);
      final curseur = tester.getRect(reglage);
      expect(curseur.top, greaterThan(avant.bottom));
      expect(
        curseur.bottom,
        lessThanOrEqualTo(tester.getRect(find.byTooltip('Suivant')).top),
      );
    });

    testWidgets('360 × 640, page 2 : schéma à 16 dp du bord, une couleur '
        'par ligne (E10)', (tester) async {
      ecran(tester, const Size(360, 640));
      await ouvrir(tester, etape: EtapeRaw.matriceBayer, grand: false);
      await tester.scrollUntilVisible(
        find.byType(SchemaBayer),
        100,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.ensureVisible(find.byType(SchemaBayer));
      await finirDefilement(tester);
      final schema = tester.getRect(find.byType(SchemaBayer));
      expect(schema.left, greaterThanOrEqualTo(16));
      final texte = find.text(textes.rawRepartitionBayer);
      expect(tester.getRect(texte).right, lessThanOrEqualTo(360 - 16));
      final lignes = tester
          .renderObject<RenderParagraph>(texte)
          .getBoxesForSelection(
            TextSelection(
              baseOffset: 0,
              extentOffset: textes.rawRepartitionBayer.length,
            ),
          )
          .map((b) => b.top)
          .toSet();
      expect(lignes, hasLength(3), reason: '« 25 % bleu » non coupé');
    });

    testWidgets('360 × 780 : « Suivant » ouvre la page par le haut', (
      tester,
    ) async {
      ecran(tester, const Size(360, 780));
      await ouvrir(tester, grand: false);
      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await finirDefilement(tester);
      expect(defilement(tester), greaterThan(0));
      await toucher(tester, find.byTooltip('Suivant'));
      await finirDefilement(tester);
      expect(defilement(tester), 0);
      final titre = tester.getRect(find.text('2. LA MATRICE DE BAYER'));
      expect(
        titre.top,
        greaterThanOrEqualTo(tester.getRect(find.byType(ListView)).top),
      );
    });

    testWidgets('360 × 780, page 3 : glisser sur l’extrait le déplace', (
      tester,
    ) async {
      ecran(tester, const Size(360, 780));
      await ouvrir(tester, etape: EtapeRaw.dematricage, grand: false);
      await attendreExtrait(tester);
      // Page un peu défilée, en glissant dans la marge sous l'extrait.
      await tester.dragFrom(const Offset(4, 680), const Offset(0, -100));
      await finirDefilement(tester);
      final page = defilement(tester);
      expect(page, greaterThan(0));
      final y = zoom(tester).value.getTranslation().y;
      await tester.drag(find.byType(VueExtrait), const Offset(0, 100));
      await finirDefilement(tester);
      expect(zoom(tester).value.getTranslation().y, greaterThan(y + 50));
      expect(defilement(tester), page);
    });

    testWidgets('zoom placé sur le côté affiché, recalculé à la rotation', (
      tester,
    ) async {
      ecran(tester, const Size(360, 640));
      await ouvrir(tester, etape: EtapeRaw.matriceBayer, grand: false);
      await attendreExtrait(tester);
      // Page 2 : ×4 au centre de l'extrait, soit un décalage de 1,5 côté.
      void verifier(String raison) {
        final cote = tester.getSize(find.byType(VueExtrait)).width;
        final m = zoom(tester).value;
        expect(m.getMaxScaleOnAxis(), closeTo(4, 1e-9), reason: raison);
        expect(
          m.getTranslation().x,
          closeTo(-1.5 * cote, 0.01),
          reason: raison,
        );
        expect(
          m.getTranslation().y,
          closeTo(-1.5 * cote, 0.01),
          reason: raison,
        );
      }

      // Photo rétrécie pour tenir en haut de l'écran.
      expect(tester.getSize(find.byType(VueExtrait)).width, lessThan(328));
      verifier('portrait');
      tester.view.physicalSize = const Size(640, 360);
      await tester.pump();
      await tester.pump();
      expect(tester.getSize(find.byType(VueExtrait)).width, 288);
      verifier('paysage');
    });
  });

  // En dernier : les vraies polices restent chargées.
  for (final (etape, noms) in [
    (EtapeRaw.matriceBayer, ['Valeurs brutes', 'Filtres colorés']),
    (EtapeRaw.dematricage, ['Mosaïque', 'Plus proche voisin', 'Bilinéaire']),
    (EtapeRaw.balanceEtCouleurs, ['Brut', 'Balance appliquée']),
    (EtapeRaw.rawContreJpeg, ['RAW', 'JPEG']),
  ]) {
    testWidgets('320 dp, texte ×2, ${etape.name} : les choix restent entiers, '
        'sur une ligne', (tester) async {
      await chargerPolices(tester);
      tester.view
        ..physicalSize = const Size(320, 6000)
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await ouvrir(tester, etape: etape, grand: false);
      for (final nom in noms) {
        final pastille = find.widgetWithText(ChoiceChip, nom);
        await tester.ensureVisible(pastille);
        await tester.pump();
        final cadre = tester.getRect(pastille);
        expect(cadre.left, greaterThanOrEqualTo(16), reason: nom);
        expect(cadre.right, lessThanOrEqualTo(304), reason: nom);
        final texte = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.descendant(of: pastille, matching: find.text(nom)),
            matching: find.byType(RichText),
          ),
        );
        expect(texte.size.height, lessThan(60), reason: '$nom : une ligne');
        expect(
          texte.getMaxIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(texte.size.width + 0.5),
          reason: '$nom : entier',
        );
      }
      expect(tester.takeException(), isNull);
    });
  }
}
