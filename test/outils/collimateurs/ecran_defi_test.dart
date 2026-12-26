import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/commun/viseur_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/photos_defi.dart';
import 'package:phanelie/outils/collimateurs/scenes_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/textes_collimateurs.dart';

import '../../commun/aide_widgets.dart';
import 'aide_collimateurs.dart';

/// Un collimateur qui rend le sujet net, pour chaque photo.
const bons = [4, 8, 0];

/// Vérifie la photo n° [n] : son crédit, la consigne, le seul plan net et les
/// collimateurs allumés après [essai] (`null` : l'Auto), puis le retour et ce
/// qui suit une fois le sujet trouvé.
void verifier(
  WidgetTester tester,
  int n, {
  int? essai,
  bool montre = false,
  bool trouve = false,
}) {
  final photo = photosDefi[n];
  final s = photo.scene;
  expect(find.text('Photo ${n + 1} sur 3'), findsOneWidget);
  expect(find.text(photo.credit(textes)), findsOneWidget);
  expect(find.text(photo.consigne(textes)), findsOneWidget);

  final plan = essai == null ? 0 : s.planVise[essai];
  expect(
    [for (final t in taches(tester)) t == 0],
    [for (var i = 0; i < 3; i++) i == plan],
  );
  expect(tester.widget<ViseurCollimateurs>(viseur).allumes, {
    essai ?? s.planVise.indexOf(0),
  });

  expect(find.byType(Card), essai == null ? findsNothing : findsOneWidget);
  if (essai != null) {
    expect(
      find.text(retourDefi(textes, photo, essai, montre: montre)),
      findsOneWidget,
    );
    final reussi = plan == s.planSujet;
    expect(
      find.byIcon(reussi ? Icons.check_circle : Icons.info_outline),
      findsOneWidget,
    );
  }
  expect(
    find.text(photo.explication(textes)),
    trouve ? findsOneWidget : findsNothing,
  );
  expect(find.text(textes.voirReponse), trouve ? findsNothing : findsOneWidget);
  expect(
    find.text(n == 2 ? textes.jeuPremierePhoto : textes.photoSuivante),
    trouve ? findsOneWidget : findsNothing,
  );
}

Future<void> toucher(WidgetTester tester, String bouton) async {
  await tester.tap(find.text(bouton));
  await tester.pump();
}

/// Trouve le sujet, puis passe à la photo suivante.
Future<void> reussir(WidgetTester tester, int n) async {
  await viser(tester, bons[n]);
  await toucher(
    tester,
    n == 2 ? textes.jeuPremierePhoto : textes.photoSuivante,
  );
}

void main() {
  testWidgets('les trois photos se jouent : l’Auto se trompe, on essaie '
      'chaque collimateur, l’explication vient avec le bon', (tester) async {
    await ouvrir(tester, prereglage: defi);
    for (final (n, photo) in photosDefi.indexed) {
      verifier(tester, n);
      final s = photo.scene;
      final [faux, justes] = [
        for (final juste in [false, true])
          [
            for (var i = 0; i < 9; i++)
              if ((s.planVise[i] == s.planSujet) == juste) i,
          ],
      ];
      for (final i in faux) {
        await viser(tester, i);
        verifier(tester, n, essai: i);
      }
      for (final i in justes) {
        await viser(tester, i);
        verifier(tester, n, essai: i, trouve: true);
      }
      // Une fois le sujet trouvé, on peut encore essayer.
      await viser(tester, faux.first);
      verifier(tester, n, essai: faux.first, trouve: true);
      await toucher(
        tester,
        n == 2 ? textes.jeuPremierePhoto : textes.photoSuivante,
      );
    }
    verifier(tester, 0);
  });

  testWidgets('« Voir la réponse » montre un bon collimateur', (tester) async {
    await ouvrir(tester, prereglage: defi);
    for (final (n, photo) in photosDefi.indexed) {
      // Avant ou après un essai manqué.
      if (n == 1) await viser(tester, 0);
      await toucher(tester, textes.voirReponse);
      final s = photo.scene;
      verifier(
        tester,
        n,
        essai: s.planVise.indexOf(s.planSujet),
        montre: true,
        trouve: true,
      );
      await toucher(
        tester,
        n == 2 ? textes.jeuPremierePhoto : textes.photoSuivante,
      );
    }
  });

  testWidgets('flou d’un 200 mm à f/4 : le même calcul que la Découverte, en '
      'part d’un cadre de 24 mm pour une photo verticale', (tester) async {
    await ouvrir(tester, prereglage: defi);
    // Point à 10 m : les bâtiments à 40 m, les collines à 500 m.
    expect(taches(tester)[1], closeTo(0.03189, 0.0001));
    expect(taches(tester)[2], closeTo(0.04167, 0.0001));
  });

  testWidgets('appui long : tout est net, sans compter comme un essai', (
    tester,
  ) async {
    await ouvrir(tester, prereglage: defi);
    final geste = await tester.startGesture(place(tester, 4));
    await tester.pump(const Duration(milliseconds: 600));
    expect(taches(tester), [0, 0, 0]);
    await geste.up();
    await tester.pump();
    verifier(tester, 0);
  });

  testWidgets('réinitialiser ramène à la première photo ; le mode garde sa '
      'place quand on en change', (tester) async {
    await ouvrir(tester);
    await viser(tester, 5);
    await changerMode(tester, ModeCollimateurs.defi);
    await lirePhotos(tester);
    verifier(tester, 0);
    await reussir(tester, 0);
    await viser(tester, 4);
    verifier(tester, 1, essai: 4);

    await changerMode(tester, ModeCollimateurs.decouverte);
    const unique = ChoixCollimateur.pointUnique;
    final message = messageMiseAuPoint(textes, photoBranche, unique, 5);
    expect(find.text(message), findsOneWidget);
    await changerMode(tester, ModeCollimateurs.defi);
    verifier(tester, 1, essai: 4);

    await tester.tap(find.byTooltip('Revenir aux réglages de départ'));
    await tester.pump();
    verifier(tester, 0);
    await changerMode(tester, ModeCollimateurs.decouverte);
    expect(find.text(message), findsOneWidget);
  });

  testWidgets('TalkBack : le viseur se règle d’un collimateur au suivant ; '
      'consigne et retour sont annoncés', (tester) async {
    final semantique = tester.ensureSemantics();
    await ouvrir(tester, prereglage: defi);
    final photo = photosDefi.first;
    final consigne = photo.consigne(textes);
    expect(
      tester.getSemantics(find.text(consigne)),
      isSemantics(label: consigne, isLiveRegion: true),
    );
    expect(
      tester.getSemantics(viseur),
      isSemantics(isImage: true, label: photo.description(textes)),
    );
    expect(
      reglageViseur.evaluate().single,
      isSemantics(
        isSlider: true,
        value: 'Auto$ins: la clôture',
        increasedValue: 'Collimateur droite$ins: les bâtiments',
        decreasedValue: 'Collimateur gauche$ins: les bâtiments',
        hasTapAction: false,
        hasLongPressAction: false,
      ),
    );
    tester.semantics.increase(reglageViseur);
    await tester.pump();
    verifier(tester, 0, essai: 5, trouve: true);
    final retour = retourDefi(textes, photo, 5, montre: false);
    expect(
      tester.getSemantics(find.text(retour)),
      isSemantics(label: retour, isLiveRegion: true),
    );
    semantique.dispose();
  });

  testWidgets('petit écran, texte ×2 : la photo suivante ramène en haut de la '
      'page', (tester) async {
    await ouvrir(
      tester,
      prereglage: defi,
      taille: const Size(320, 640),
      echelle: 2,
    );
    await viser(tester, bons[0]);
    await tester.scrollUntilVisible(
      find.text(textes.photoSuivante),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text('Photo 1 sur 3'), findsNothing);
    await toucher(tester, textes.photoSuivante);
    expect(
      find.text(nomMode(textes, ModeCollimateurs.defi)).hitTestable(),
      findsOne,
    );
    expect(find.text('Photo 2 sur 3').hitTestable(), findsOne);
  });

  testWidgets('petit écran, texte ×2, vraies polices : chaque photo reste '
      'assez grande pour viser', (tester) async {
    await chargerPolices(tester);
    await ouvrir(
      tester,
      prereglage: defi,
      taille: const Size(320, 640),
      echelle: 2,
    );
    for (var n = 0; n < 3; n++) {
      expect(find.text(photosDefi[n].credit(textes)), findsOneWidget);
      expect(tester.getSize(viseur).width, greaterThanOrEqualTo(140));
      // Au plus près du doigt : les neuf restent distincts.
      for (var i = 0; i < 9; i++) {
        await viser(tester, i);
        expect(tester.widget<ViseurCollimateurs>(viseur).allumes, {i});
      }
      await viser(tester, bons[n]);
      await tester.scrollUntilVisible(
        find.text(n == 2 ? textes.jeuPremierePhoto : textes.photoSuivante),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await toucher(
        tester,
        n == 2 ? textes.jeuPremierePhoto : textes.photoSuivante,
      );
    }
  });

  // En dernier : le canal des fichiers reste remplacé.
  testWidgets('Découverte puis Défi, sablier pendant la lecture ; photo '
      'illisible une fois : « Réessayer », puis la photo et, en Défi, '
      'd’avance, la suivante', (tester) async {
    await tester.runAsync(() => AssetManifest.loadFromAssetBundle(rootBundle));
    imageCache
      ..clear()
      ..clearLiveImages();
    premiereLectureEnEchec(photoBranche.calques[1]);
    Future<void> attendre(Finder f) async {
      for (var i = 0; i < 200 && f.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pump();
      }
      expect(f, findsOneWidget);
    }

    await ouvrir(tester, lire: false);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(viseur, findsNothing);
    expect(find.text(photoBranche.credit(textes)), findsOneWidget);
    await attendre(find.text(textes.photoIllisible));
    await toucher(tester, 'Réessayer');
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await attendre(viseur);

    premiereLectureEnEchec(photosDefi.first.calques[1]);
    await changerMode(tester, ModeCollimateurs.defi);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(viseur, findsNothing);
    expect(find.text(photosDefi.first.consigne(textes)), findsOneWidget);
    expect(find.text(photosDefi.first.credit(textes)), findsOneWidget);

    await attendre(find.text(textes.photoIllisible));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await toucher(tester, 'Réessayer');
    expect(find.text(textes.photoIllisible), findsNothing);
    await attendre(viseur);
    verifier(tester, 0);

    await lirePhotos(tester);
    await reussir(tester, 0);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    verifier(tester, 1);
  });
}
