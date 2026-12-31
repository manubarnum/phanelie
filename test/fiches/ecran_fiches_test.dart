import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/app/navigation.dart';
import 'package:phanelie/calcul/fiches.dart';
import 'package:phanelie/calcul/identifiants.dart';
import 'package:phanelie/calcul/prise_de_vue.dart' show OrigineReglages;
import 'package:phanelie/commun/carte_fiche_sujet.dart';
import 'package:phanelie/fiches/ecran_fiche_sujet.dart';
import 'package:phanelie/fiches/ecran_liste_fiches.dart';
import 'package:phanelie/outils/balance_blancs/ecran_balance_blancs.dart';
import 'package:phanelie/outils/capteurs/ecran_capteurs.dart';
import 'package:phanelie/outils/collimateurs/ecran_collimateurs.dart';
import 'package:phanelie/outils/composition/ecran_composition.dart';
import 'package:phanelie/outils/exposition/ecran_exposition.dart';
import 'package:phanelie/outils/heure_doree/ecran_heure_doree.dart';
import 'package:phanelie/outils/mesure_lumiere/ecran_mesure_lumiere.dart';
import 'package:phanelie/outils/prise_de_vue/ecran_prise_de_vue.dart';
import 'package:phanelie/outils/profondeur_champ/ecran_profondeur_champ.dart';
import 'package:phanelie/outils/scenes_3d/ecran_scene.dart';
import 'package:phanelie/outils/scenes_3d/vue_scene.dart';
import 'package:phanelie/theme/styles.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../commun/aide_widgets.dart';
import '../commun/donnees_reelles.dart';

final fiches = fichesReelles();

FicheSujet fiche(FicheSujetId id) => fiches.firstWhere((f) => f.id == id);

/// Grand écran : toute une fiche se construit sans défilement paresseux
/// gênant pour les recherches.
void grandEcran(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(800, 3000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> afficherFiche(
  WidgetTester tester,
  FicheSujet f, {
  ThemeData? theme,
  double echelle = 1,
  bool web = false,
}) async {
  await tester.pumpWidget(
    AppliTest(
      theme: theme ?? themes['jour'],
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(echelle)),
        child: EcranFicheSujet(fiche: f, fiches: fiches, web: web),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Fait défiler jusqu'à [cible] puis la touche.
Future<void> defilerEtToucher(WidgetTester tester, Finder cible) async {
  await tester.scrollUntilVisible(
    cible,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  // Une carte construite d'avance peut rester sous le bord de l'écran.
  await tester.ensureVisible(cible);
  await tester.pumpAndSettle();
  await tester.tap(cible);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Liste', () {
    for (final MapEntry(key: nom, value: theme) in themes.entries) {
      testWidgets('thème $nom : 9 cartes dans l’ordre des données', (
        tester,
      ) async {
        grandEcran(tester);
        await tester.pumpWidget(
          AppliTest(
            theme: theme,
            home: EcranListeFiches(fiches: fiches),
          ),
        );
        final cartes = tester.widgetList<CarteFicheSujet>(
          find.byType(CarteFicheSujet),
        );
        expect(cartes.map((c) => c.fiche.id), FicheSujetId.values);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('la carte ouvre sa fiche', (tester) async {
      grandEcran(tester);
      await tester.pumpWidget(
        AppliTest(
          theme: themes['jour'],
          home: EcranListeFiches(fiches: fiches),
        ),
      );
      await tester.tap(find.text('Voir la fiche').at(1));
      await tester.pumpAndSettle();
      final ecran = tester.widget<EcranFicheSujet>(
        find.byType(EcranFicheSujet),
      );
      expect(ecran.fiche.id, FicheSujetId.paysage);
    });

    testWidgets('toucher le titre d’une carte ouvre sa fiche', (tester) async {
      grandEcran(tester);
      await tester.pumpWidget(
        AppliTest(
          theme: themes['jour'],
          home: EcranListeFiches(fiches: fiches),
        ),
      );
      await tester.tap(find.text(fiche(FicheSujetId.macro).titre));
      await tester.pumpAndSettle();
      final ecran = tester.widget<EcranFicheSujet>(
        find.byType(EcranFicheSujet),
      );
      expect(ecran.fiche.id, FicheSujetId.macro);
    });

    testWidgets('lecture en échec une fois : « Réessayer », puis la liste', (
      tester,
    ) async {
      grandEcran(tester);
      var lectures = 0;
      await tester.pumpWidget(
        AppliTest(
          theme: themes['jour'],
          home: EcranListeFiches(
            lire: () => lectures++ == 0
                ? Future.error(const FormatException('JSON illisible'))
                : Future.value(fiches),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(textes.fichesIllisibles), findsOneWidget);
      expect(find.byType(CarteFicheSujet), findsNothing);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text(textes.fichesIllisibles), findsNothing);
      expect(find.byType(CarteFicheSujet), findsWidgets);
      expect(lectures, 2);
    });

    testWidgets('lit les fiches dans les assets', (tester) async {
      await tester.runAsync(() async {
        await tester.pumpWidget(
          AppliTest(theme: themes['jour'], home: const EcranListeFiches()),
        );
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pump();
      expect(find.byType(CarteFicheSujet), findsWidgets);
    });
  });

  group('Fiche', () {
    const avecMode = {
      FicheSujetId.portrait,
      FicheSujetId.paysage,
      FicheSujetId.sportAction,
      FicheSujetId.macro,
      FicheSujetId.nuitEtoiles,
    };

    for (final f in fiches) {
      for (final MapEntry(key: nom, value: theme) in themes.entries) {
        testWidgets('${f.id.name}, thème $nom : sections et essais', (
          tester,
        ) async {
          grandEcran(tester);
          await afficherFiche(tester, f, theme: theme);
          expect(tester.takeException(), isNull);
          expect(find.text('Objectif'), findsWidgets);
          expect(
            find.text('Sur votre boîtier'),
            avecMode.contains(f.id) ? findsOneWidget : findsNothing,
          );
          expect(
            find.textContaining('Correspondance partielle'),
            f.id == FicheSujetId.nuitEtoiles ? findsOneWidget : findsNothing,
          );
          final tableaux = find.byType(Table, skipOffstage: false);
          expect(tableaux, findsNWidgets(f.reglages.length));
          // Jusqu'en bas : la liste se construit au fil du défilement.
          for (var i = 0; i < 5; i++) {
            await tester.drag(
              find.byType(Scrollable).first,
              const Offset(0, -3000),
            );
            await tester.pumpAndSettle();
          }
          expect(find.text('Essayer'), findsWidgets);
        });
      }
    }

    testWidgets('gras et italique mis en forme : aucun astérisque affiché', (
      tester,
    ) async {
      grandEcran(tester);
      final textes = find.textContaining('*', findRichText: true);
      for (final f in fiches) {
        await afficherFiche(tester, f);
        expect(textes, findsNothing, reason: f.id.name);
        for (var i = 0; i < 5; i++) {
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -3000),
          );
          await tester.pumpAndSettle();
          expect(textes, findsNothing, reason: f.id.name);
        }
      }
      // Fiche Architecture : « capteur **vertical** » en gras.
      await afficherFiche(tester, fiche(FicheSujetId.architecture));
      final gras = tester
          .widgetList<RichText>(find.byType(RichText))
          .expand((r) {
            final morceaux = <TextSpan>[];
            r.text.visitChildren((s) {
              if (s is TextSpan) morceaux.add(s);
              return true;
            });
            return morceaux;
          })
          .where((s) => s.text == 'vertical');
      expect(gras, hasLength(1));
      expect(gras.single.style?.fontWeight, FontWeight.w600);
    });

    testWidgets('« Y faire le point » : le bouton attend l’adhérent', (
      tester,
    ) async {
      grandEcran(tester);
      final avecBouton = [
        for (final f in fiches)
          for (final e in f.essais)
            if (e.libelle.contains('Y faire le point')) (f, e),
      ];
      expect(avecBouton, hasLength(3));
      for (final (f, e) in avecBouton) {
        // Nouvel arbre : l'outil ouvert au tour précédent ne reste pas dessus.
        await tester.pumpWidget(const SizedBox());
        await afficherFiche(tester, f);
        final carte = find.ancestor(
          of: find.text(e.libelle),
          matching: find.byType(Card),
        );
        await defilerEtToucher(
          tester,
          find.descendant(of: carte, matching: find.byType(FilledButton)),
        );
        expect(
          find.byType(EcranProfondeurChamp),
          findsOneWidget,
          reason: f.titre,
        );
        expect(find.text('Y faire le point'), findsOneWidget, reason: f.titre);
        if (f.id == FicheSujetId.paysage) {
          // 24 mm, f/11 : net dès 1,67 m, puis dès 86 cm.
          expect(find.text('Net de 1,67\u00A0m à l’infini'), findsOneWidget);
          await tester.tap(find.text('Y faire le point'));
          await tester.pumpAndSettle();
          expect(find.text('Net de 86\u00A0cm à l’infini'), findsOneWidget);
        }
      }
    });

    testWidgets(
      'Filé, essai Exposition : le ND1000 mène à f/11, 8 s, ISO 100',
      (tester) async {
        grandEcran(tester);
        final f = fiche(FicheSujetId.filePoseLongue);
        final e = f.essais.singleWhere((e) => e.outil == OutilId.exposition);
        await afficherFiche(tester, f);
        final carte = find.ancestor(
          of: find.text(e.libelle),
          matching: find.byType(Card),
        );
        await defilerEtToucher(
          tester,
          find.descendant(of: carte, matching: find.byType(FilledButton)),
        );
        expect(find.byType(EcranExposition), findsOneWidget);
        await tester.tap(find.text('ND1000'));
        await tester.pumpAndSettle();
        // ISO verrouillé, ouverture inchangée : seule la vitesse compense.
        expect(
          find.text(
            'Sans filtre → ND1000\u00A0: −10\u00A0IL · donc 1/125 → 8\u00A0s'
            '\u00A0: +10\u00A0IL',
          ),
          findsOneWidget,
        );
        expect(find.text('f/11'), findsWidgets);
        expect(find.text('ISO\u00A0100'), findsWidgets);
      },
    );

    testWidgets('« Titre : texte » : deux-points remis, retenu au titre', (
      tester,
    ) async {
      grandEcran(tester);
      await afficherFiche(tester, fiche(FicheSujetId.sportAction));
      expect(
        find.text('Vitesse rapide\u00A0: c’est elle qui fige.'),
        findsOneWidget,
      );
      // Sans deux-points dans les données : une espace simple.
      await afficherFiche(tester, fiche(FicheSujetId.portrait));
      expect(
        find.text('Mise au point sur le nez ou les cils au lieu de l’œil.'),
        findsOneWidget,
      );
    });

    testWidgets('cartes d’essai espacées de 12 dp', (tester) async {
      grandEcran(tester);
      final f = fiche(FicheSujetId.portrait);
      await afficherFiche(tester, f);
      // Le libellé s'affiche avec une capitale.
      Finder libelle(Essai e) => find.textContaining(e.libelle.substring(1));
      Rect carte(Essai e) => tester.getRect(
        find.ancestor(of: libelle(e), matching: find.byType(Card)),
      );
      await tester.scrollUntilVisible(
        libelle(f.essais[1]),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(carte(f.essais[1]).top - carte(f.essais[0]).bottom, 12);
    });

    testWidgets('tableau : Mono pour les valeurs, pas pour les phrases', (
      tester,
    ) async {
      grandEcran(tester);
      final f = fiche(FicheSujetId.nuitEtoiles);
      await afficherFiche(tester, f);
      String? police(String debut) => tester
          .widget<Text>(
            find.descendant(
              of: find.byType(Table),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Text &&
                    (w.textSpan?.toPlainText() ?? w.data ?? '').startsWith(
                      debut,
                    ),
              ),
            ),
          )
          .style
          ?.fontFamily;
      expect(police('f/\u20602.8 (pleine ouverture)'), policeValeurs);
      expect(police('20\u00A0s'), policeValeurs);
      expect(police('≈\u00A04\u202F000\u00A0K'), policeValeurs);
      expect(police('trépied, retardateur'), isNot(policeValeurs));
      expect(police('manuelle, sur une étoile'), isNot(policeValeurs));
    });

    test('estValeurReglage : chiffre, « ≈ » ou « f/ » en tête', () {
      expect(estValeurReglage('1/250'), isTrue);
      expect(estValeurReglage('≈\u00A02\u00A0m'), isTrue);
      expect(estValeurReglage('f/\u20608'), isTrue);
      expect(estValeurReglage('trépied, télécommande'), isFalse);
      expect(estValeurReglage('au moins 1/500'), isFalse);
    });

    testWidgets('« f/8 » en tête d’un essai reste en minuscule', (
      tester,
    ) async {
      grandEcran(tester);
      var vus = 0;
      for (final f in fiches) {
        await afficherFiche(tester, f);
        for (var i = 0; i < 5; i++) {
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -3000),
          );
          await tester.pumpAndSettle();
        }
        for (final e in f.essais.where((e) => e.libelle.startsWith('f/'))) {
          expect(find.text(e.libelle), findsWidgets, reason: e.libelle);
          vus++;
        }
        expect(find.textContaining('F/'), findsNothing, reason: f.id.name);
      }
      expect(vus, 10);
    });

    testWidgets('texte système agrandi, petit écran : aucun débordement', (
      tester,
    ) async {
      petitEcran(tester);
      for (final f in fiches) {
        await afficherFiche(tester, f, echelle: 2);
        expect(tester.takeException(), isNull, reason: f.id.name);
        // Titre en Fraunces 24 à ×2 : la barre grandit au lieu de le couper.
        expect(
          tester.getSize(find.byType(AppBar)).height,
          greaterThanOrEqualTo(60),
          reason: f.id.name,
        );
        // Toute la fiche, jusqu'au dernier essai ou au défi photo.
        final liste = find.byType(Scrollable).first;
        final position = tester.state<ScrollableState>(liste).position;
        for (var i = 0; i < 300; i++) {
          if (position.pixels >= position.maxScrollExtent) break;
          await tester.drag(liste, const Offset(0, -400));
          await tester.pump();
          expect(tester.takeException(), isNull, reason: f.id.name);
        }
        expect(position.pixels, position.maxScrollExtent, reason: f.id.name);
        expect(
          find.text(f.defi == null ? 'Essayer' : 'Faire la photo'),
          findsWidgets,
          reason: f.id.name,
        );
      }
    });

    testWidgets('défi photo : après les essais, il ouvre la scène ; les '
        'autres fiches n’en ont pas', (tester) async {
      grandEcran(tester);
      tester.view.physicalSize = const Size(800, 6000);
      expect(fiches.where((f) => f.defi != null), isNotEmpty);
      for (final f in fiches) {
        await afficherFiche(tester, f);
        final trouve = f.defi == null ? findsNothing : findsOneWidget;
        expect(find.text('Défi photo'), trouve, reason: f.id.name);
        expect(find.byType(ApercuScene), trouve, reason: f.id.name);
        expect(find.text('Faire la photo'), trouve, reason: f.id.name);
      }
      final f = fiches.firstWhere((f) => f.defi != null);
      await afficherFiche(tester, f);
      final titre = tester.getTopLeft(find.text('Défi photo')).dy;
      expect(tester.getTopLeft(find.text('Essayer').last).dy, lessThan(titre));
      // Présentée comme une image de synthèse, ici aussi.
      expect(find.text(textes.sceneImageSynthese), findsOneWidget);
      await tester.tap(find.text('Faire la photo'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.widget<EcranScene>(find.byType(EcranScene)).scene, f.defi);
    });

    testWidgets('liste, texte ×2 : barre à la taille du titre', (tester) async {
      petitEcran(tester);
      await tester.pumpWidget(
        AppliTest(
          theme: themes['jour'],
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: EcranListeFiches(fiches: fiches),
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(AppBar).last).height,
        greaterThanOrEqualTo(60),
      );
    });

    testWidgets('fiche 9 : deux jeux de réglages titrés', (tester) async {
      grandEcran(tester);
      final f = fiche(FicheSujetId.filePoseLongue);
      await afficherFiche(tester, f);
      for (final jeu in f.reglages) {
        expect(find.text(jeu.titre!), findsOneWidget);
      }
    });

    testWidgets('un lien ouvre la fiche liée', (tester) async {
      grandEcran(tester);
      await afficherFiche(tester, fiche(FicheSujetId.paysage));
      await defilerEtToucher(
        tester,
        find.text('Voir la fiche ${fiche(FicheSujetId.filePoseLongue).titre}'),
      );
      expect(
        tester
            .widget<EcranFicheSujet>(find.byType(EcranFicheSujet).last)
            .fiche
            .id,
        FicheSujetId.filePoseLongue,
      );
    });

    testWidgets('« Essayer » ouvre l’outil avec le préréglage', (tester) async {
      grandEcran(tester);
      final f = fiche(FicheSujetId.portrait);
      final essai = f.essais.firstWhere((e) => e.outil == OutilId.exposition);
      await afficherFiche(tester, f);
      final carte = find.ancestor(
        of: find.textContaining('mode Équivalence'),
        matching: find.byType(Card),
      );
      await defilerEtToucher(
        tester,
        find.descendant(of: carte, matching: find.byType(FilledButton)),
      );
      final ecran = tester.widget<EcranExposition>(
        find.byType(EcranExposition),
      );
      expect(ecran.prereglage, same(essai.prereglage));
    });
  });

  testWidgets('version web : les 5 essais « Prise de vue » sont masqués, pas '
      'les autres', (tester) async {
    // Assez haut pour construire toute la fiche, essais compris.
    tester.view
      ..physicalSize = const Size(800, 9000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var masques = 0;
    for (final f in fiches) {
      final photo = f.essais.where((e) => e.outil == OutilId.priseDeVue).length;
      for (final web in [false, true]) {
        await afficherFiche(tester, f, web: web);
        final attendus = f.essais.length - (web ? photo : 0);
        expect(
          find.widgetWithText(FilledButton, 'Essayer'),
          findsNWidgets(attendus),
          reason: '${f.id}, web : $web',
        );
        expect(
          find.text('Prise de vue'),
          findsNWidgets(web ? 0 : photo),
          reason: '${f.id}, web : $web',
        );
      }
      masques += photo;
    }
    expect(masques, 5);
  });

  group('Navigation', () {
    test(
      'chaque essai des 10 fiches mène au bon écran, avec son préréglage',
      () {
        var essais = 0;
        for (final f in fiches) {
          for (final e in f.essais) {
            essais++;
            expect(
              outilDisponible(e.outil),
              isTrue,
              reason: '${f.id} ${e.outil}',
            );
            final ecran = outilSeul(e.outil, prereglage: e.prereglage);
            switch (ecran) {
              case EcranExposition(:final prereglage) ||
                  EcranProfondeurChamp(:final prereglage) ||
                  EcranCapteurs(:final prereglage) ||
                  EcranBalanceBlancs(:final prereglage) ||
                  EcranCollimateurs(:final prereglage) ||
                  EcranMesureLumiere(:final prereglage):
                expect(prereglage, same(e.prereglage));
              case EcranPriseDeVue(
                :final ouverture,
                :final vitesse,
                :final origine,
              ):
                expect(ouverture, e.prereglage?.ouverture);
                expect(vitesse, e.prereglage?.vitesse);
                // L'écran dit que les réglages viennent de la fiche.
                expect(
                  origine,
                  ouverture == null && vitesse == null
                      ? isNull
                      : OrigineReglages.fiche,
                );
              case EcranHeureDoree() || EcranComposition():
                expect(e.prereglage, isNull);
              default:
                fail('${f.id} : écran inattendu pour ${e.outil}');
            }
          }
        }
        expect(essais, 49);
      },
    );

    test('tous les outils sont disponibles et ont un écran', () {
      for (final o in OutilId.values) {
        expect(outilDisponible(o), isTrue, reason: '$o');
        expect(outilSeul(o), isNotNull, reason: '$o');
      }
    });
  });
}
