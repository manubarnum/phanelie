import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/image_lineaire.dart';
import 'package:phanelie/calcul/prereglage.dart';
import 'package:phanelie/calcul/raw.dart';
import 'package:phanelie/outils/balance_blancs/ecran_balance_blancs.dart';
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

/// Laisse le décodage des pixels se faire (hors du temps simulé).
Future<void> attendre(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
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
      MaterialApp(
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
    await ouvrir(tester);
    expect(find.text('1. LES PHOTOSITES'), findsOneWidget);
    expect(find.byType(RawImage), findsWidgets);
    expect(find.textContaining('Aucun photosite saturé'), findsOneWidget);
    for (var i = 0; i < 6; i++) {
      await toucher(tester, find.byTooltip('Plus de lumière'));
    }
    expect(find.text('+2${ins}IL'), findsOneWidget);
    expect(find.textContaining('des photosites saturés'), findsOneWidget);
    expect(demandes.last.tiers, 6);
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

  testWidgets('page 5 : dosage de la courbe', (tester) async {
    await ouvrir(tester, etape: EtapeRaw.courbeGamma);
    expect(find.text('Aucune (linéaire)'), findsOneWidget);
    await toucher(tester, find.byTooltip('Plus de courbe'));
    expect(demandes.last.dosage, closeTo(0.05, 1e-9));
  });

  testWidgets('page 6 : RAW puis JPEG, trop sombre', (tester) async {
    await ouvrir(tester, etape: EtapeRaw.rawContreJpeg);
    expect(demandes.last.correction, -4);
    expect(find.textContaining('dans le RAW'), findsOneWidget);
    await toucher(tester, find.text('JPEG (8${ins}bits)'));
    expect(demandes.last.format, FormatFichier.jpeg);
    expect(find.textContaining('pixels écrêtés dans le JPEG'), findsOneWidget);
    await toucher(tester, find.text('Trop sombre'));
    expect(demandes.last.cas, CasRawJpeg.ombres);
    expect(demandes.last.correction, 6);
    expect(find.text('Prise sous-exposée de 2${ins}IL'), findsOneWidget);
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
    expect(find.textContaining('dans le RAW'), findsOneWidget);
  });

  testWidgets('extraits photographiques : crédit de l’extrait choisi', (
    tester,
  ) async {
    await ouvrir(tester);
    expect(find.text(ExtraitRaw.paysage.photo.credit), findsOneWidget);
    await toucher(tester, find.widgetWithText(ChoiceChip, 'Tissu'));
    expect(find.text(ExtraitRaw.tissu.photo.credit), findsOneWidget);
    expect(find.text(ExtraitRaw.paysage.photo.credit), findsNothing);
    expect(demandes.last.extrait, ExtraitRaw.tissu);
  });
}
