import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/mesure_lumiere.dart';
import 'package:phanelie/calcul/prereglage.dart';
import 'package:phanelie/commun/avant_apres.dart';
import 'package:phanelie/outils/mesure_lumiere/photo_mesure.dart';
import 'package:phanelie/outils/mesure_lumiere/scenes_mesure.dart';
import 'package:phanelie/outils/mesure_lumiere/textes_mesure_lumiere.dart';

import '../../commun/aide_widgets.dart';
import 'aide_mesure_lumiere.dart';

/// Écarts des photos affichées : sans correction, puis corrigée s'il y en a.
List<int> ecarts(WidgetTester tester) => [
  for (final p in tester.widgetList<PhotoExposee>(find.byType(PhotoExposee)))
    p.ecart,
]..sort();

Future<void> toucher(WidgetTester tester, String nom) async {
  await tester.tap(find.text(nom));
  await tester.pump();
}

/// Vérifie la photo n° [n] : son crédit, la consigne ou le retour sur la
/// correction [validee], ce que montre l'image, et ce qui suit une fois la
/// correction trouvée.
void verifier(
  WidgetTester tester,
  int n, {
  int essai = 0,
  int? validee,
  String retour = '',
  bool trouve = false,
}) {
  final defi = defisMesure[n];
  final sans = defi.scene.ecart(0);
  expect(find.text('Photo ${n + 1} sur 3'), findsOneWidget);
  expect(find.text(defi.photo.credit(textes)), findsOneWidget);
  expect(tester.widget<Slider>(find.byType(Slider)).value, essai + 9);
  for (final p in tester.widgetList<PhotoExposee>(find.byType(PhotoExposee))) {
    expect(p.photo, defi.photo);
  }

  if (validee == null) {
    expect(find.text(defi.consigne(textes)), findsOneWidget);
    expect(find.byType(AvantApres), findsNothing);
    expect(ecarts(tester), [sans]);
  } else {
    expect(find.text(defi.consigne(textes)), findsNothing);
    expect(find.text(retour), findsOneWidget);
    final vue = tester.widget<AvantApres>(find.byType(AvantApres));
    expect((vue.avant as PhotoExposee).ecart, sans);
    expect((vue.apres as PhotoExposee).ecart, sans + validee);
    expect(
      find.byIcon(
        defi.scene.accepte(validee) ? Icons.check_circle : Icons.info_outline,
      ),
      findsOneWidget,
    );
  }
  expect(
    find.text(defi.explication(textes)),
    trouve ? findsOneWidget : findsNothing,
  );
  expect(find.text(textes.voirReponse), trouve ? findsNothing : findsOneWidget);
  expect(
    find.text(n == 2 ? textes.jeuPremierePhoto : textes.photoSuivante),
    trouve ? findsOneWidget : findsNothing,
  );
}

void main() {
  setUpAll(lireStatue);

  testWidgets('départ : la neige sans correction, rien n’est jugé', (
    tester,
  ) async {
    await ouvrir(tester);
    await changerMode(tester, ModeMesureLumiere.defi);
    await lireDefis(tester);
    verifier(tester, 0);
    expect(viseur, findsNothing);
    expect(find.text(textes.mesIntroMiCourse), findsNothing);
    expect(find.text(textes.mesIntro), findsNothing);
  });

  testWidgets('trop peu, trop, puis trouvé : la photo ne change qu’en '
      'validant', (tester) async {
    await ouvrir(tester, prereglage: defi);
    await corriger(tester, 1);
    verifier(tester, 0, essai: 1);
    await toucher(tester, textes.valider);
    verifier(
      tester,
      0,
      essai: 1,
      validee: 1,
      retour:
          'Pas tout à fait\u00A0: avec +1/3\u00A0IL, la neige reste grise. '
          'Corrigez davantage.',
    );

    await corriger(tester, 8);
    // Le retour et l'image restent ceux de l'essai précédent.
    expect(ecarts(tester), [-4, -3]);
    await toucher(tester, textes.valider);
    verifier(
      tester,
      0,
      essai: 8,
      validee: 8,
      retour:
          'Pas tout à fait\u00A0: avec +2\u00A0IL\u00A02/3, la neige brûle et '
          'perd ses détails. Corrigez moins.',
    );

    await corriger(tester, 4);
    await toucher(tester, textes.valider);
    verifier(
      tester,
      0,
      essai: 4,
      validee: 4,
      trouve: true,
      retour:
          'Bien vu\u00A0! Avec +1\u00A0IL\u00A01/3, la neige redevient '
          'claire.',
    );

    // On peut encore essayer : l'explication et la suite restent.
    await corriger(tester, -3);
    await toucher(tester, textes.valider);
    verifier(
      tester,
      0,
      essai: -3,
      validee: -3,
      trouve: true,
      retour:
          'Pas tout à fait\u00A0: avec −1\u00A0IL, la neige est encore plus '
          'sombre. Corrigez dans l’autre sens.',
    );
  });

  testWidgets('valider sans correction : refusé partout', (tester) async {
    for (final (n, effet) in [
      (0, 'la neige reste grise.'),
      (1, 'le chat tire toujours vers le gris.'),
      (2, 'la personne reste trop sombre.'),
    ]) {
      await ouvrir(
        tester,
        prereglage: Prereglage(
          modeMesureLumiere: ModeMesureLumiere.defi,
          sceneMesure: defisMesure[n].scene.id,
        ),
      );
      verifier(tester, n);
      await toucher(tester, textes.valider);
      verifier(
        tester,
        n,
        validee: 0,
        retour: 'Pas tout à fait\u00A0: sans correction, $effet',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('voir la réponse, puis les photos suivantes jusqu’à la '
      'première', (tester) async {
    await ouvrir(tester, prereglage: defi);
    for (final (n, correction, retour) in [
      (0, 4, 'avec +1\u00A0IL\u00A01/3, la neige redevient claire.'),
      (1, -2, 'avec −2/3\u00A0IL, le chat redevient noir.'),
      (2, 4, 'avec +1\u00A0IL\u00A01/3, la personne ressort bien.'),
    ]) {
      verifier(tester, n);
      await toucher(tester, textes.voirReponse);
      verifier(
        tester,
        n,
        essai: correction,
        validee: correction,
        trouve: true,
        retour: 'Réponse\u00A0: $retour',
      );
      await toucher(
        tester,
        n == 2 ? textes.jeuPremierePhoto : textes.photoSuivante,
      );
      await tester.pump();
    }
    verifier(tester, 0);
  });

  testWidgets('chaque mode garde ses réglages ; réinitialiser ne touche que '
      'le mode affiché', (tester) async {
    await ouvrir(tester);
    await corriger(tester, 2);
    await changerMode(tester, ModeMesureLumiere.defi);
    await lireDefis(tester);
    await toucher(tester, textes.voirReponse);
    await toucher(tester, textes.photoSuivante);
    await corriger(tester, 5);
    await changerMode(tester, ModeMesureLumiere.decouverte);
    expect(photo(tester).ecart, -1);
    await changerMode(tester, ModeMesureLumiere.defi);
    verifier(tester, 1, essai: 5);

    await tester.tap(find.byTooltip('Revenir aux réglages de départ'));
    await tester.pump();
    verifier(tester, 0);
    await changerMode(tester, ModeMesureLumiere.decouverte);
    expect(photo(tester).ecart, -1);
  });

  testWidgets('photo illisible : message, puis « Réessayer »', (tester) async {
    imageCache.clear();
    premiereLectureEnEchec(defisMesure.first.photo.chemin);
    await ouvrir(tester, prereglage: defi);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump();
    expect(find.text(textes.photoIllisible), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pump();
    await lireDefis(tester);
    verifier(tester, 0);
  });

  testWidgets('TalkBack : la photo est décrite, le retour annoncé, puis la '
      'comparaison se règle', (tester) async {
    final semantique = tester.ensureSemantics();
    await ouvrir(tester, prereglage: defi);
    final scene = defisMesure.first;
    expect(
      find.semantics.byLabel(
        descriptionSansCorrection(textes, scene.photo.description(textes)),
      ),
      findsOne,
    );
    expect(
      tester.getSemantics(find.text(scene.consigne(textes))),
      isSemantics(label: scene.consigne(textes), isLiveRegion: true),
    );
    await toucher(tester, textes.voirReponse);
    final retour = find.textContaining('Réponse');
    expect(
      tester.getSemantics(retour),
      isSemantics(label: tester.widget<Text>(retour).data, isLiveRegion: true),
    );
    expect(find.text(textes.sansCorrection), findsOneWidget);
    expect(find.text(textes.mesCorrigee), findsOneWidget);
    semantique.dispose();
  });

  testWidgets('zones tactiles ≥ 48 dp, toutes nommées', (tester) async {
    final semantique = tester.ensureSemantics();
    await ouvrir(tester, prereglage: defi);
    for (final suite in [textes.voirReponse, textes.valider]) {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await toucher(tester, suite);
    }
    semantique.dispose();
  });

  for (final MapEntry(key: jourNuit, value: theme) in themes.entries) {
    testWidgets('320 × 640, texte ×2, thème $jourNuit : aucun débordement', (
      tester,
    ) async {
      await ouvrir(
        tester,
        prereglage: defi,
        theme: theme,
        taille: const Size(320, 640),
        echelle: 2,
      );
      expect(
        tester.getSize(find.byType(PhotoExposee)).width,
        greaterThanOrEqualTo(160),
      );
      await montrer(tester, find.text(textes.voirReponse));
      await toucher(tester, textes.voirReponse);
      expect(find.byType(AvantApres), findsOneWidget);
      for (var i = 0; i < 20; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pump();
      }
      expect(find.text(textes.mesLegendeDefi), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  // En dernier : les vraies polices restent chargées.
  testWidgets('360 × 780 : la photo, le retour et la suite se voient sans '
      'défiler', (tester) async {
    await chargerPolices(tester);
    await ouvrir(tester, prereglage: defi, taille: const Size(360, 780));
    expect(tester.getRect(find.text(textes.valider)).bottom, lessThan(780));
    await toucher(tester, textes.voirReponse);
    final image = tester.getRect(find.byType(AvantApres));
    expect(image.width, closeTo(328, 1));
    expect(
      tester.getRect(find.text(textes.photoSuivante)).bottom,
      lessThan(780),
    );
  });

  for (final taille in [const Size(780, 360), const Size(914, 411)]) {
    testWidgets('paysage, ${taille.width.round()} × ${taille.height.round()} : '
        'la photo se voit entière, le retour à côté', (tester) async {
      await chargerPolices(tester);
      const barre = 24.0;
      tester.view.padding = const FakeViewPadding(top: barre, bottom: barre);
      await ouvrir(tester, prereglage: defi, taille: taille);
      final bas = taille.height - barre;
      await toucher(tester, textes.voirReponse);
      final cadre = tester.getRect(find.byType(AvantApres));
      expect(cadre.bottom, lessThan(bas));
      final texte = tester.getRect(find.textContaining('Réponse'));
      expect(texte.left, greaterThan(cadre.right));
      expect(texte.bottom, lessThan(bas));
    });
  }
}
