import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/commun/a_savoir.dart';
import 'package:phanelie/commun/viseur_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/bande_distances.dart';
import 'package:phanelie/outils/collimateurs/photos_defi.dart';
import 'package:phanelie/outils/collimateurs/scenes_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/textes_collimateurs.dart';
import 'package:phanelie/outils/collimateurs/vue_mouvement.dart';
import 'package:phanelie/outils/mesure_lumiere/ecran_mesure_lumiere.dart';
import 'package:phanelie/outils/profondeur_champ/ecran_profondeur_champ.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../commun/aide_widgets.dart';
import 'aide_collimateurs.dart';

const auto = ChoixCollimateur.auto;
const unique = ChoixCollimateur.pointUnique;
const zone = ChoixCollimateur.zone;

/// Places dans `sceneBranche.plans`.
const branche = 0, chat = 1, fond = 2;

final photo = find.byType(VueMouvement);

Future<void> choisir(WidgetTester tester, ChoixCollimateur choix) async {
  await tester.tap(find.widgetWithText(ChoiceChip, nomChoix(textes, choix)));
  await tester.pump();
}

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
          .widget<ChoiceChip>(
            find.widgetWithText(ChoiceChip, nomChoix(textes, c)),
          )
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
    find.text(messageMiseAuPoint(textes, photoBranche, choix, collimateur)),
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

Future<void> choisirAf(WidgetTester tester, ModeAf mode) async {
  await tester.tap(find.widgetWithText(ChoiceChip, nomModeAf(textes, mode)));
  await tester.pump();
}

/// Place le curseur du délai sur [i] vingtièmes de seconde.
Future<void> regler(WidgetTester tester, int i) async {
  tester.widget<Slider>(find.byType(Slider)).onChanged!(i.toDouble());
  await tester.pump();
}

/// Vérifie le mode Mouvement : le choix d'AF, le délai ([i] vingtièmes de
/// seconde), la netteté du cycliste, la bande, le message et son icône.
void verifierMouvement(WidgetTester tester, ModeAf mode, int i) {
  final attendu = sceneCycliste.photo(mode, i / 20);
  for (final m in ModeAf.values) {
    expect(
      tester
          .widget<ChoiceChip>(
            find.widgetWithText(ChoiceChip, nomModeAf(textes, m)),
          )
          .selected,
      m == mode,
      reason: m.name,
    );
  }
  expect(find.text(libelleDelai(textes, i / 20)), findsOneWidget);
  final vue = tester.widget<VueMouvement>(photo);
  expect((vue.sujetMm, vue.pointMm), (attendu.sujetMm, attendu.pointMm));
  expect(vue.libelle, descriptionMouvement(textes, net: attendu.net));
  final bande = tester.widget<BandeDistances>(find.byType(BandeDistances));
  expect((bande.sujetMm, bande.pointMm), (attendu.sujetMm, attendu.pointMm));
  expect(
    (bande.zone.procheMm, bande.zone.lointaineMm),
    (attendu.zone.procheMm, attendu.zone.lointaineMm),
  );
  expect(
    find.text(messageMouvement(textes, sceneCycliste, mode, i / 20)),
    findsOneWidget,
  );
  expect(
    find.byIcon(Icons.check_circle),
    attendu.net ? findsOneWidget : findsNothing,
  );
  expect(
    find.byIcon(Icons.info_outline),
    attendu.net ? findsNothing : findsOneWidget,
  );
  expect(
    find.text(textes.mapAideSuivi),
    mode == ModeAf.continu ? findsOneWidget : findsNothing,
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('départ : Auto, la branche nette, f/5.6', (tester) async {
    await ouvrir(tester);
    verifier(tester, auto, 4, net: branche, allumes: {4});
    expect(find.text('f/5.6'), findsOneWidget);
    expect(find.text(textes.mapIntro), findsOneWidget);
    expect(find.text(photoBranche.credit(textes)), findsOneWidget);
    final [_, flouChat, flouFond] = taches(tester);
    expect(flouChat, closeTo(0.01355, 0.0001));
    expect(flouFond, closeTo(0.04741, 0.0001));
  });

  testWidgets('toucher l’image en Auto passe en Point unique ; le '
      'collimateur en haut à droite rend le chat net', (tester) async {
    await ouvrir(tester);
    await viser(tester, 2);
    verifier(tester, unique, 2, net: chat, allumes: {2});
    await viser(tester, 5);
    verifier(tester, unique, 5, net: fond, allumes: {5});
    await viser(tester, 4);
    verifier(tester, unique, 4, net: branche, allumes: {4});
  });

  testWidgets('Zone : réussit autour du collimateur droit, échoue autour du '
      'centre', (tester) async {
    await ouvrir(tester);
    await viser(tester, 5);
    await choisir(tester, zone);
    verifier(tester, zone, 5, net: chat, allumes: {2, 7});
    await viser(tester, 4);
    verifier(tester, zone, 4, net: branche, allumes: {4});
  });

  testWidgets('les pastilles gardent le collimateur choisi, celui du centre '
      'au départ', (tester) async {
    await ouvrir(tester);
    await choisir(tester, unique);
    verifier(tester, unique, 4, net: branche, allumes: {4});
    await viser(tester, 2);
    await choisir(tester, auto);
    verifier(tester, auto, 2, net: branche, allumes: {4});
    await choisir(tester, unique);
    verifier(tester, unique, 2, net: chat, allumes: {2});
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
    verifier(tester, auto, 4, net: branche, allumes: {4});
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
    verifier(tester, auto, 4, net: branche, allumes: {4});

    // Geste interrompu par le système : le flou revient aussi.
    final interrompu = await tester.startGesture(place(tester, 5));
    await tester.pump(const Duration(milliseconds: 600));
    expect(taches(tester), [0, 0, 0]);
    await interrompu.cancel();
    await tester.pump();
    expect(taches(tester), flous);
  });

  testWidgets('appui long, puis un autre mode d’un autre doigt : au retour, le '
      'flou est là', (tester) async {
    await ouvrir(tester);
    final flous = taches(tester);
    final geste = await tester.startGesture(place(tester, 5));
    await tester.pump(const Duration(milliseconds: 600));
    expect(taches(tester), [0, 0, 0]);
    await changerMode(tester, ModeCollimateurs.mouvement);
    await geste.up();
    await changerMode(tester, ModeCollimateurs.decouverte);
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
    verifier(tester, auto, 4, net: branche, allumes: {4});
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
    await tester.tap(find.text(textes.capteurLienProfondeur));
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
      isSemantics(isImage: true, label: textes.photoChatBranche),
    );
    expect(
      reglageViseur.evaluate().single,
      isSemantics(
        isSlider: true,
        value: 'Auto$ins: la branche',
        increasedValue: 'Collimateur droite$ins: le fond',
        decreasedValue: 'Collimateur gauche$ins: le chat et le muret',
        hasTapAction: false,
        hasLongPressAction: false,
      ),
    );
    tester.semantics.increase(reglageViseur);
    await tester.pump();
    verifier(tester, unique, 5, net: fond, allumes: {5});
    expect(
      reglageViseur.evaluate().single,
      isSemantics(value: 'Collimateur droite$ins: le fond'),
    );
    final message = messageMiseAuPoint(textes, photoBranche, unique, 5);
    expect(
      tester.getSemantics(find.text(message)),
      isSemantics(label: message, isLiveRegion: true),
    );
    expect(
      tester.getSemantics(find.text(textes.aSavoirTitre)),
      isSemantics(label: textes.aSavoirTitre, isHeader: true),
    );
    semantique.dispose();
  });

  group('Mouvement', () {
    const ponctuel = ModeAf.ponctuel, continu = ModeAf.continu;

    testWidgets('départ : AF ponctuel, 0,2 s, le cycliste est déjà flou', (
      tester,
    ) async {
      await ouvrir(tester);
      expect(photo, findsNothing);
      await changerMode(tester, ModeCollimateurs.mouvement);
      expect(viseur, findsNothing);
      expect(find.text(introMouvement(textes, sceneCycliste)), findsOneWidget);
      verifierMouvement(tester, ponctuel, 4);
      expect(taches(tester).first, greaterThan(0));
    });

    testWidgets('ouverture directe par un préréglage', (tester) async {
      await ouvrir(tester, prereglage: mouvement);
      verifierMouvement(tester, ponctuel, 4);
    });

    testWidgets('AF ponctuel : net jusqu’à 0,1 s, flou ensuite ; AF continu : '
        'net à tous les délais', (tester) async {
      await ouvrir(tester, prereglage: mouvement);
      final curseur = tester.widget<Slider>(find.byType(Slider));
      expect((curseur.min, curseur.max), (0, 8));
      for (final mode in ModeAf.values) {
        await choisirAf(tester, mode);
        final nets = <int>[];
        for (var i = 0; i <= 8; i++) {
          await regler(tester, i);
          verifierMouvement(tester, mode, i);
          if (find.byIcon(Icons.check_circle).evaluate().isNotEmpty) {
            nets.add(i);
          }
        }
        expect(nets, mode == continu ? List.generate(9, (i) => i) : [0, 1, 2]);
      }
    });

    testWidgets('délai : un vingtième de seconde par appui, de 0 à 0,4 s', (
      tester,
    ) async {
      await ouvrir(tester, prereglage: mouvement);
      Future<bool> appuyer(String aide) async {
        final bouton = find.ancestor(
          of: find.byTooltip(aide),
          matching: find.byType(IconButton),
        );
        if (tester.widget<IconButton>(bouton).onPressed == null) return false;
        await tester.tap(bouton);
        await tester.pump();
        return true;
      }

      for (var i = 5; i <= 8; i++) {
        expect(await appuyer('Allonger le délai'), isTrue);
        verifierMouvement(tester, ponctuel, i);
      }
      expect(await appuyer('Allonger le délai'), isFalse);
      for (var i = 7; i >= 0; i--) {
        expect(await appuyer('Réduire le délai'), isTrue);
        verifierMouvement(tester, ponctuel, i);
      }
      expect(await appuyer('Réduire le délai'), isFalse);
    });

    testWidgets('chaque mode garde ses réglages ; réinitialiser ne touche que '
        'le mode affiché', (tester) async {
      await ouvrir(tester);
      await viser(tester, 5);
      await changerMode(tester, ModeCollimateurs.mouvement);
      await choisirAf(tester, continu);
      await regler(tester, 7);
      await changerMode(tester, ModeCollimateurs.decouverte);
      verifier(tester, unique, 5, net: fond, allumes: {5});
      await changerMode(tester, ModeCollimateurs.mouvement);
      verifierMouvement(tester, continu, 7);

      final reinitialiser = find.byTooltip('Revenir aux réglages de départ');
      await tester.tap(reinitialiser);
      await tester.pump();
      verifierMouvement(tester, ponctuel, 4);
      await changerMode(tester, ModeCollimateurs.decouverte);
      verifier(tester, unique, 5, net: fond, allumes: {5});

      await changerMode(tester, ModeCollimateurs.mouvement);
      await regler(tester, 1);
      await changerMode(tester, ModeCollimateurs.decouverte);
      await tester.tap(reinitialiser);
      await tester.pump();
      verifier(tester, auto, 4, net: branche, allumes: {4});
      await changerMode(tester, ModeCollimateurs.mouvement);
      verifierMouvement(tester, ponctuel, 1);
    });

    testWidgets('lien : Profondeur de champ à 200 mm, f/4, 20 m', (
      tester,
    ) async {
      await ouvrir(tester, prereglage: mouvement);
      await tester.tap(find.text(textes.capteurLienProfondeur));
      await tester.pumpAndSettle();
      final p = tester
          .widget<EcranProfondeurChamp>(find.byType(EcranProfondeurChamp))
          .prereglage!;
      expect((p.focaleEqMm, p.ouverture, p.distanceM), (200, 9, 20));
      expect(find.text('f/4'), findsOneWidget);
      expect(find.text('200${ins}mm'), findsOneWidget);
      expect(find.text('20${ins}m'), findsOneWidget);
    });

    testWidgets('TalkBack : la photo, la bande et le résultat sont décrits', (
      tester,
    ) async {
      final semantique = tester.ensureSemantics();
      await ouvrir(tester, prereglage: mouvement);
      for (final i in [4, 0]) {
        await regler(tester, i);
        final attendu = sceneCycliste.photo(ponctuel, i / 20);
        expect(
          tester.getSemantics(photo),
          isSemantics(
            label: descriptionMouvement(textes, net: attendu.net),
            isImage: true,
          ),
        );
        final message = messageMouvement(
          textes,
          sceneCycliste,
          ponctuel,
          i / 20,
        );
        expect(
          tester.getSemantics(find.text(message)),
          isSemantics(label: message, isLiveRegion: true),
        );
        expect(
          find.semantics.byLabel(
            descriptionBande(
              textes,
              attendu.zone,
              attendu.pointMm,
              attendu.sujetMm,
            ),
          ),
          findsOne,
        );
      }
      semantique.dispose();
    });
  });

  testWidgets('« Voir aussi » mène à la Mesure de la lumière', (tester) async {
    await ouvrir(tester);
    final lien = find.text(
      texteVoirAussi(textes, voirAussiCollimateurs(textes).single),
    );
    await tester.tap(lien);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(EcranMesureLumiere), findsOneWidget);
  });

  // ── Chaque mode, sur chaque écran ──

  // Largeur de l'image à 360 × 780, puis sur un petit écran, texte ×2. Celles
  // du Défi sont verticales, avec leur crédit dessous.
  for (final (nom, prereglage, image, (largeur, petite), fin) in [
    (
      'Découverte',
      null,
      viseur,
      (328, 160),
      texteVoirAussi(textes, voirAussiCollimateurs(textes).last),
    ),
    (
      'Mouvement',
      mouvement,
      photo,
      (328, 160),
      aSavoirMouvement(textes).last.texte,
    ),
    (
      'Défi',
      defi,
      viseur,
      (240, 120),
      legendeDefi(textes, photosDefi.first.scene),
    ),
  ]) {
    testWidgets('$nom, 360 × 780 : l’image reste en haut, la page se lit '
        'jusqu’au bout', (tester) async {
      await ouvrir(
        tester,
        prereglage: prereglage,
        taille: const Size(360, 780),
      );
      final avant = tester.getRect(image);
      expect(avant.width, closeTo(largeur, 5));
      for (var i = 0; i < 8; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, -600));
        await tester.pumpAndSettle();
      }
      expect(tester.getRect(image), avant);
      expect(
        tester.getRect(find.textContaining(fin)).bottom,
        inInclusiveRange(avant.bottom, 780),
      );
    });

    testWidgets('$nom : zones tactiles ≥ 48 dp, toutes nommées', (
      tester,
    ) async {
      final semantique = tester.ensureSemantics();
      await ouvrir(tester, prereglage: prereglage);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantique.dispose();
    });

    for (final MapEntry(key: jourNuit, value: theme) in themes.entries) {
      testWidgets('$nom, 320 × 640, texte ×2, thème $jourNuit : aucun '
          'débordement', (tester) async {
        await ouvrir(
          tester,
          prereglage: prereglage,
          theme: theme,
          taille: const Size(320, 640),
          echelle: 2,
        );
        // L'image rétrécit, mais collimateurs et loupe restent lisibles.
        expect(tester.getSize(image).width, greaterThanOrEqualTo(petite));
        for (var i = 0; i < 25; i++) {
          await tester.drag(find.byType(ListView), const Offset(0, -300));
          await tester.pump();
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  // En dernier : les vraies polices, plus étroites que celle des tests,
  // restent chargées.
  // Un petit et un grand téléphone, avec les barres du système : l'heure en
  // haut, le trait des gestes en bas.
  for (final taille in [const Size(780, 360), const Size(914, 411)]) {
    testWidgets('paysage, ${taille.width.round()} × ${taille.height.round()} : '
        'l’image se voit entière, les réglages et le résultat à côté', (
      tester,
    ) async {
      await chargerPolices(tester);
      const barre = 24.0;
      tester.view.padding = const FakeViewPadding(top: barre, bottom: barre);
      await ouvrir(tester, taille: taille);
      await viser(tester, 5);
      final bas = taille.height - barre;
      void aCote(Finder image, String message) {
        final cadre = tester.getRect(image);
        expect(cadre.bottom, lessThan(bas));
        // Sans place perdue : un petit écran n'en a pas trop.
        expect(cadre.bottom, greaterThan(bas - 8));
        final texte = tester.getRect(find.text(message));
        expect(texte.left, greaterThan(cadre.right));
        // En Mouvement, il suit les réglages : il commence au moins à l'écran.
        final suit = image == photo;
        expect(suit ? texte.top + 40 : texte.bottom, lessThan(bas));
      }

      aCote(viseur, messageMiseAuPoint(textes, photoBranche, unique, 5));
      await changerMode(tester, ModeCollimateurs.mouvement);
      aCote(
        photo,
        messageMouvement(textes, sceneCycliste, ModeAf.ponctuel, 0.2),
      );
      expect(find.byType(Slider).hitTestable(), findsOneWidget);
      await changerMode(tester, ModeCollimateurs.defi);
      await lirePhotos(tester);
      await viser(tester, 5);
      aCote(viseur, retourDefi(textes, photosDefi.first, 5, montre: false));
    });
  }
}
