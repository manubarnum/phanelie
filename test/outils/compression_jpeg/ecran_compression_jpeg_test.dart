import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/compression_jpeg.dart';
import 'package:phanelie/calcul/image_lineaire.dart';
import 'package:phanelie/calcul/raw.dart';
import 'package:phanelie/commun/avant_apres.dart';
import 'package:phanelie/outils/compression_jpeg/ecran_compression_jpeg.dart';
import 'package:phanelie/outils/compression_jpeg/images_compression_jpeg.dart';
import 'package:phanelie/outils/compression_jpeg/textes_compression_jpeg.dart';

import '../../commun/aide_widgets.dart';

const ins = '\u00A0';

late ImagesCompression images;

/// Laisse se faire le décodage des vues, hors du temps simulé.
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
  Size taille = const Size(800, 3000),
  double echelle = 1,
  Future<ImagesCompression> Function()? lireImages,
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
      home: EcranCompressionJpeg(lireImages: lireImages ?? () async => images),
    ),
  );
  await attendre(tester);
}

Future<void> toucher(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await attendre(tester);
}

/// Éclaircit la photo jusqu'au bout.
Future<void> eclaircir(WidgetTester tester) async {
  for (var i = 0; i < correctionMax; i++) {
    await toucher(tester, find.byTooltip('Éclaircir'));
  }
}

AvantApres comparaison(WidgetTester tester) =>
    tester.widget<AvantApres>(find.byType(AvantApres));

/// Vérifie que le RAW est à gauche et le JPEG [niveau] à droite, éclaircis
/// de [correction] tiers.
Future<void> verifierVues(
  WidgetTester tester,
  NiveauCompression niveau,
  int correction,
) async {
  final c = comparaison(tester);
  for (final (cote, vue, nom) in [
    (c.avant, vueRaw(images.scene, correction), 'RAW'),
    (c.apres, vueJpeg(images.jpeg[niveau]!, correction), 'JPEG ${niveau.name}'),
  ]) {
    final image = cote as RawImage;
    expect(image.filterQuality, FilterQuality.none);
    final octets = await tester.runAsync(() => image.image!.toByteData());
    final attendus = versRgba8(appliquerGamma(vue));
    expect(
      listEquals(octets!.buffer.asUint8List(), attendus),
      isTrue,
      reason: '$nom, correction $correction',
    );
  }
}

bool listEquals(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

String valeurTrait(WidgetTester tester) =>
    find.semantics.byLabel(textes.avantApresSeparateur).evaluate().single.value;

bool choisi(WidgetTester tester, String nom) =>
    tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, nom)).selected;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async => images = await chargerImagesCompression());

  testWidgets('départ : photo sombre, compression moyenne, trait au milieu, '
      'crédit', (tester) async {
    final semantique = tester.ensureSemantics();
    await ouvrir(tester);
    await verifierVues(tester, NiveauCompression.moyenne, 0);
    expect(find.text(legendeCompression(textes, 0)), findsOneWidget);
    expect(find.text('Éclaircissez d’abord la photo (1).'), findsOneWidget);
    expect(choisi(tester, 'Moyenne'), isTrue);
    expect(find.text('RAW'), findsOneWidget);
    expect(find.text('JPEG'), findsOneWidget);
    expect(find.text(photoSourceCompression.credit(textes)), findsOneWidget);
    expect(valeurTrait(tester), '50 % RAW');
    semantique.dispose();
  });

  testWidgets('éclaircir par tiers, jusqu’à +4 IL', (tester) async {
    await ouvrir(tester);
    IconButton bouton(String aide) => tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip(aide),
        matching: find.byType(IconButton),
      ),
    );
    expect(bouton('Assombrir').onPressed, isNull);
    await toucher(tester, find.byTooltip('Éclaircir'));
    expect(find.text('+1/3${ins}IL'), findsOneWidget);
    expect(find.textContaining('Continuez'), findsOneWidget);
    await verifierVues(tester, NiveauCompression.moyenne, 1);
    for (var i = 1; i < correctionMax; i++) {
      await toucher(tester, find.byTooltip('Éclaircir'));
    }
    expect(find.text('+4${ins}IL'), findsOneWidget);
    expect(bouton('Éclaircir').onPressed, isNull);
    expect(find.textContaining('Photo éclaircie'), findsOneWidget);
    await verifierVues(tester, NiveauCompression.moyenne, correctionMax);
  });

  testWidgets('réglages rapides : la dernière vue demandée s’affiche', (
    tester,
  ) async {
    await ouvrir(tester);
    final curseur = tester.widget<Slider>(find.byType(Slider));
    for (final v in [3.0, 7.0, 12.0, 5.0]) {
      curseur.onChanged!(v);
    }
    await attendre(tester);
    await verifierVues(tester, NiveauCompression.moyenne, 5);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chaque compression a son JPEG et son texte', (tester) async {
    await ouvrir(tester);
    await eclaircir(tester);
    for (final n in NiveauCompression.values) {
      await toucher(
        tester,
        find.widgetWithText(ChoiceChip, nomNiveau(textes, n)),
      );
      expect(choisi(tester, nomNiveau(textes, n)), isTrue);
      expect(
        find.text(resultatCompression(textes, n, correctionMax)),
        findsOneWidget,
      );
      await verifierVues(tester, n, correctionMax);
    }
    expect(find.text(textes.jpegPoids), findsOneWidget);
  });

  testWidgets('trois gestes dans l’ordre, puis « Pourquoi »', (tester) async {
    await ouvrir(tester);
    final hauteurs = [
      for (final t in [
        textes.jpegTitreEclaircir,
        textes.jpegTitreComparer,
        textes.jpegTitreCompression,
        textes.jpegTitrePourquoi,
        textes.jpegExplication,
      ])
        tester.getTopLeft(find.text(t)).dy,
    ];
    expect(hauteurs, [...hauteurs]..sort());
  });

  testWidgets('réinitialiser : tout revient au départ, trait compris', (
    tester,
  ) async {
    final semantique = tester.ensureSemantics();
    await ouvrir(tester);
    await toucher(tester, find.byTooltip('Éclaircir'));
    await toucher(tester, find.widgetWithText(ChoiceChip, 'Forte'));
    final photo = tester.getRect(find.byType(AvantApres));
    await tester.tapAt(photo.centerLeft + Offset(photo.width / 4, 0));
    await tester.pump();
    expect(valeurTrait(tester), '25 % RAW');
    await toucher(tester, find.byTooltip('Revenir aux réglages de départ'));
    expect(valeurTrait(tester), '50 % RAW');
    expect(choisi(tester, 'Moyenne'), isTrue);
    expect(find.text(legendeCompression(textes, 0)), findsOneWidget);
    await verifierVues(tester, NiveauCompression.moyenne, 0);
    semantique.dispose();
  });

  testWidgets('image illisible une fois : « Réessayer », puis la photo', (
    tester,
  ) async {
    var lectures = 0;
    await ouvrir(
      tester,
      lireImages: () => lectures++ == 0
          ? Future.error(const FormatException('image illisible'))
          : Future.value(images),
    );
    expect(find.text(textes.photoIllisible), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    // Régler sans photo ne casse rien.
    await toucher(tester, find.byTooltip('Éclaircir'));
    await toucher(tester, find.text('Réessayer'));
    expect(find.text(textes.photoIllisible), findsNothing);
    expect(lectures, 2);
    await verifierVues(tester, NiveauCompression.moyenne, 1);
  });

  testWidgets('TalkBack : photo décrite, trait réglable, textes annoncés', (
    tester,
  ) async {
    final semantique = tester.ensureSemantics();
    await ouvrir(tester);
    expect(
      tester.getSemantics(find.byType(AvantApres)),
      isSemantics(
        isImage: true,
        label: 'RAW / JPEG$ins: ${textes.jpegDescription}',
      ),
    );
    expect(
      find.semantics.byLabel(textes.avantApresSeparateur).evaluate().single,
      isSemantics(
        isSlider: true,
        value: '50 % RAW',
        increasedValue: '60 % RAW',
        decreasedValue: '40 % RAW',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
    for (final t in [
      legendeCompression(textes, 0),
      resultatCompression(textes, NiveauCompression.moyenne, 0),
    ]) {
      expect(
        tester.getSemantics(find.text(t)),
        isSemantics(label: t, isLiveRegion: true),
      );
    }
    for (final t in [
      textes.jpegTitreEclaircir,
      textes.jpegTitreComparer,
      textes.jpegTitreCompression,
    ]) {
      expect(
        tester.getSemantics(find.text(t)),
        isSemantics(label: t, isHeader: true),
      );
    }
    semantique.dispose();
  });

  testWidgets('360 × 780 : la photo reste en haut, la page défile', (
    tester,
  ) async {
    await ouvrir(tester, taille: const Size(360, 780));
    final photo = find.byType(AvantApres);
    expect(
      find.descendant(of: find.byType(ListView), matching: photo),
      findsNothing,
    );
    final avant = tester.getRect(photo);
    // La liste se construit en défilant : plusieurs glissements.
    for (var i = 0; i < 5; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -1000));
      await tester.pumpAndSettle();
    }
    expect(tester.getRect(photo), avant);
    // La fin de l'explication est lisible.
    final fin = tester.getRect(find.text(textes.jpegExplication)).bottom;
    expect(fin, inInclusiveRange(avant.bottom, 780));
  });

  testWidgets('paysage : glisser verticalement sur la photo fait défiler', (
    tester,
  ) async {
    final semantique = tester.ensureSemantics();
    await ouvrir(tester, taille: const Size(780, 360));
    final photo = find.byType(AvantApres);
    final haut = tester.getRect(photo).top;
    await tester.drag(photo, const Offset(0, -100));
    await tester.pumpAndSettle();
    expect(tester.getRect(photo).top, lessThan(haut - 50));
    expect(valeurTrait(tester), '50 % RAW');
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
      expect(find.byType(AvantApres), findsOneWidget);
      for (var i = 0; i < 20; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    });
  }
}
