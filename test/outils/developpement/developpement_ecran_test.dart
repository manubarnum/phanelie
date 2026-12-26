import 'dart:async';
import 'dart:io' show sleep;
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/composition.dart' show FormatCadre;
import 'package:phanelie/calcul/developpement.dart';
import 'package:phanelie/commun/avant_apres.dart';
import 'package:phanelie/commun/calcul_lourd.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/commun/vue_histogramme.dart';
import 'package:phanelie/outils/developpement/ecran_developpement.dart';
import 'package:phanelie/outils/developpement/editeur_courbe.dart';
import 'package:phanelie/outils/developpement/images_substitution.dart';
import 'package:phanelie/outils/developpement/photos_developpement.dart';
import 'package:phanelie/outils/developpement/textes_developpement.dart';
import 'package:phanelie/outils/developpement/traitement_developpement.dart';

import '../../commun/aide_widgets.dart';

const ins = espaceInsecable;

final List<DemandeDeveloppement> demandes = [];

Future<ResultatDeveloppement> calculer(DemandeDeveloppement d) async {
  demandes.add(d);
  return calculerDeveloppement(d);
}

/// Laisse les calculs et le décodage se faire (hors du temps simulé).
Future<void> attendre(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }
}

Future<void> ouvrir(
  WidgetTester tester, {
  ThemeData? theme,
  Size taille = const Size(800, 3000),
  double echelle = 1,
  EtapeDeveloppement? etape,
  Future<ResultatDeveloppement> Function(DemandeDeveloppement) calcul =
      calculer,
  bool web = false,
}) async {
  tester.view
    ..physicalSize = taille
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.runAsync(() async {
    await tester.pumpWidget(
      AppliTest(
        theme: theme ?? themes['jour'],
        // Taille du texte appliquée à toutes les routes, comme le réglage
        // système (« En grand » est poussé).
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(echelle)),
          child: child!,
        ),
        home: EcranDeveloppement(etape: etape, calculer: calcul, web: web),
      ),
    );
  });
  await attendre(tester);
}

/// Fait défiler dans la marge, en bas de l'écran (la photo est gardée en
/// haut, l'éditeur de courbe garde ses gestes), jusqu'à ce que [f] soit
/// construit.
Future<void> voir(WidgetTester tester, Finder f) async {
  final bas =
      tester.view.physicalSize.height / tester.view.devicePixelRatio - 60;
  for (var i = 0; i < 80 && f.evaluate().isEmpty; i++) {
    await tester.dragFrom(Offset(4, bas), const Offset(0, -250));
    await tester.pump();
  }
}

/// Attend (en temps réel, 2 s au plus) que [condition] soit vraie. L'écran
/// ne lance qu'un calcul à la fois : un réglage changé pendant un calcul
/// n'est demandé qu'à la fin de celui-ci, après le décodage de son image,
/// dont la durée varie.
Future<void> attendreQue(
  WidgetTester tester,
  bool Function() condition,
  String raison,
) async {
  for (var i = 0; i < 200 && !condition(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  expect(condition(), isTrue, reason: raison);
}

Future<void> toucher(WidgetTester tester, Finder f) async {
  await voir(tester, f);
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await attendre(tester);
}

/// La photo du développement, et non l'avant / après des verticales
/// (page Recadrage), visible aussi pendant le chargement de la photo.
final photoPrincipale = find.byWidgetPredicate(
  (w) =>
      w is AvantApres &&
      w.description.startsWith(photoDeveloppement.description(textes)),
);

void main() {
  setUp(demandes.clear);

  for (final web in [true, false]) {
    testWidgets(
      web
          ? 'web : un calcul long attend la fin du geste'
          : 'Android : un calcul long suit le geste en direct',
      (tester) async {
        // Plus long que le seuil, en temps réel comme dans un navigateur.
        Future<ResultatDeveloppement> lent(DemandeDeveloppement d) {
          sleep(PauseGeste.seuil + const Duration(milliseconds: 20));
          return calculer(d);
        }

        await ouvrir(
          tester,
          etape: EtapeDeveloppement.balanceBlancs,
          calcul: lent,
          web: web,
        );
        final curseur = find.byType(Slider).first;
        void regler(double v) => tester.widget<Slider>(curseur).onChanged!(v);
        final s = tester.widget<Slider>(curseur);
        double a(double part) => s.min + part * (s.max - s.min);

        // Chaque calcul affiche un nouvel histogramme : il est alors fini, et
        // le suivant peut partir. Compter des tours d'attente ne suffit pas
        // quand la machine est chargée.
        Histogramme? affiche() => find.byType(VueHistogramme).evaluate().isEmpty
            ? null
            : tester
                  .widget<VueHistogramme>(find.byType(VueHistogramme).first)
                  .histogramme;
        Future<void> calculFini(Histogramme? avant, String raison) =>
            attendreQue(tester, () => !identical(affiche(), avant), raison);

        await calculFini(null, 'ouverture');
        var avant = affiche();
        regler(a(0.2)); // aucun calcul mesuré : en direct
        await calculFini(avant, 'premier');
        demandes.clear();

        avant = affiche();
        regler(a(0.4));
        await tester.pump(PauseGeste.repos ~/ 2);
        expect(demandes, hasLength(web ? 0 : 1));
        if (!web) await calculFini(avant, 'deuxième');
        avant = affiche();
        regler(a(0.8));
        // Le temps simulé avance : le geste est fini.
        await tester.pump(PauseGeste.repos);
        await tester.pump(PauseGeste.repos);
        await calculFini(avant, 'dernier');
        expect(demandes, hasLength(web ? 1 : 2));
        // Le dernier réglage est toujours celui qui s'affiche.
        final derniere = demandes.last.reglages.temperatureK;
        demandes.clear();
        avant = affiche();
        regler(a(0.8));
        await tester.pump(PauseGeste.repos);
        await tester.pump(PauseGeste.repos);
        await calculFini(avant, 'le même réglage');
        expect(demandes.single.reglages.temperatureK, derniere);
      },
    );
  }

  group('Image de substitution et traitement', () {
    test('« RAW » avec marge au-dessus du blanc, sans dépasser 2', () {
      final im = imageSubstitutionDeveloppement();
      expect(im.largeur, largeurApercu);
      expect(im.hauteur, hauteurApercu);
      final maxi = im.donnees.reduce(max);
      expect(maxi, greaterThan(1.2));
      expect(maxi, lessThanOrEqualTo(blancRaw));
    });

    test('ciel brûlé au départ, retrouvé à −2 IL sur le RAW seulement', () {
      int brules(DemandeDeveloppement d) =>
          calculerDeveloppement(d).histogramme.luminance.last;
      const neutres = ReglagesDeveloppement.neutres;
      final total = largeurApercu * hauteurApercu;
      expect(
        brules(const DemandeDeveloppement(reglages: neutres)) / total,
        greaterThan(seuilEcretage),
      );
      const moins2 = ReglagesDeveloppement(expositionTiers: -6);
      expect(brules(const DemandeDeveloppement(reglages: moins2)), 0);
      // Le JPEG a écrêté : à −2 IL, son ciel est un aplat gris uniforme.
      final jpeg = calculerDeveloppement(
        const DemandeDeveloppement(reglages: moins2, jpeg: true),
      ).histogramme.luminance;
      final raw = calculerDeveloppement(
        const DemandeDeveloppement(reglages: moins2),
      ).histogramme.luminance;
      expect(jpeg.reduce(max), greaterThan(raw.reduce(max)));
    });

    test('JPEG 8 bits : les ombres gardent leurs niveaux (§ 3)', () {
      int classesSombres(bool jpeg) => calculerDeveloppement(
        DemandeDeveloppement(
          reglages: ReglagesDeveloppement.neutres,
          jpeg: jpeg,
        ),
      ).histogramme.vert.take(64).where((n) => n > 0).length;
      // Quantifié en linéaire, il n'en restait que 13 sur 64.
      expect(classesSombres(true), greaterThanOrEqualTo(60));
      expect(classesSombres(false), greaterThanOrEqualTo(60));
    });

    test('RVBA aux dimensions du résultat (recadrage compris)', () {
      final r = calculerDeveloppement(
        DemandeDeveloppement(
          reglages: ReglagesDeveloppement(
            cadre: const Rectangle(0.25, 0.25, 0.5, 0.5),
          ),
        ),
      );
      expect(r.largeur, lessThan(largeurApercu));
      expect(r.rgba.length, r.largeur * r.hauteur * 4);
    });
  });

  group('Textes', () {
    test('valeurs et repères', () {
      expect(valeurSignee(textes, 0.5), '+0,5');
      expect(valeurSignee(textes, -0.25), '−0,25');
      expect(valeurSignee(textes, 0), '0');
      expect(libelleKelvins(textes, 5500), '5${espaceFine}500${ins}K');
      expect(libelleAngle(textes, -2.5), '−2,5°');
      expect(libellePourcent(textes, 0.8), '80$ins%');
      expect(reperePage(textes, 0), 'Étape 1 sur 8');
      expect(reperePage(textes, 8), textes.devTitreLibre);
    });

    test('explications des étapes (§ 3, décision 15)', () {
      String e(EtapeDeveloppement x) => explicationEtape(textes, x);
      final recadrage = e(EtapeDeveloppement.recadrage);
      expect(recadrage, isNot(contains('perdu')));
      expect(
        recadrage,
        contains(
          'Ce qui sort du cadre disparaît de l’image finale, avec ses '
          'pixels$ins: recadrez avec mesure. Le fichier RAW, lui, reste '
          'entier$ins: on peut toujours revenir en arrière.',
        ),
      );
      final objectif = e(EtapeDeveloppement.correctionsObjectif);
      expect(
        objectif,
        contains(
          'Le logiciel sait souvent le faire tout seul$ins: il reconnaît '
          'l’objectif et applique son profil.',
        ),
      );
      expect(
        objectif,
        contains('Il efface aussi les franges colorées au bord des branches.'),
      );
      expect(
        e(EtapeDeveloppement.exposition),
        contains(
          'retrouve ses nuages, tant que le capteur n’était pas saturé lui '
          'aussi',
        ),
      );
      final hl = e(EtapeDeveloppement.hautesLumieresOmbres);
      expect(hl, contains('en touchant peu au reste'));
      expect(hl, isNot(contains('sans toucher')));
      expect(
        e(EtapeDeveloppement.tonalites),
        'Les points noir et blanc fixent le plus sombre et le plus clair de '
        'l’image. Le contraste écarte les tons clairs des tons sombres. La '
        'courbe le dose plus finement.',
      );
      expect(
        e(EtapeDeveloppement.couleurs),
        endsWith(
          'Essayez$ins: baissez la luminance des bleus, le ciel se renforce.',
        ),
      );
    });
  });

  group('VueHistogramme', () {
    testWidgets('repères d’écrêtage avec libellé', (tester) async {
      final classes = List<int>.filled(256, 10)
        ..[0] = 100
        ..[255] = 100;
      await tester.pumpWidget(
        enveloppe(
          VueHistogramme(Histogramme(classes, classes, classes, classes)),
        ),
      );
      expect(find.text('Ombres bouchées'), findsOneWidget);
      expect(find.text('Hautes lumières écrêtées'), findsOneWidget);
      final net = List<int>.filled(256, 10);
      await tester.pumpWidget(
        enveloppe(VueHistogramme(Histogramme(net, net, net, net))),
      );
      expect(find.text('Ombres bouchées'), findsNothing);
      expect(find.text('Hautes lumières écrêtées'), findsNothing);
    });

    // 10 000 pixels, tous au milieu sauf 1 % sur un canal.
    List<int> milieu() => List<int>.filled(256, 0)..[128] = 10000;
    List<int> unPourCent(int classe) => milieu()
      ..[128] = 9900
      ..[classe] = 100;

    testWidgets('bleu seul à 255 sur 1 % : hautes lumières signalées', (
      tester,
    ) async {
      await tester.pumpWidget(
        enveloppe(
          VueHistogramme(
            Histogramme(milieu(), milieu(), milieu(), unPourCent(255)),
          ),
        ),
      );
      expect(find.text('Hautes lumières écrêtées'), findsOneWidget);
      expect(find.text('Ombres bouchées'), findsNothing);
    });

    testWidgets('bleu seul à 0 sur 1 % : ombres non signalées', (tester) async {
      await tester.pumpWidget(
        enveloppe(
          VueHistogramme(
            Histogramme(milieu(), milieu(), milieu(), unPourCent(0)),
          ),
        ),
      );
      expect(find.text('Ombres bouchées'), findsNothing);
      expect(find.text('Hautes lumières écrêtées'), findsNothing);
    });

    test('moins de 2 classes : assertion', () {
      expect(
        () => PeintreHistogramme(
          const [5],
          trait: const Color(0xFF000000),
          fond: const Color(0xFFFFFFFF),
        ),
        throwsAssertionError,
      );
    });
  });

  group('EditeurCourbe', () {
    Future<List<Point<double>>> monter(
      WidgetTester tester,
      List<Point<double>> depart,
    ) async {
      var points = depart;
      await tester.pumpWidget(
        enveloppe(
          StatefulBuilder(
            builder: (context, setState) => EditeurCourbe(
              points: points,
              onChanged: (p) => setState(() => points = p),
            ),
          ),
        ),
      );
      return points;
    }

    testWidgets('toucher ajoute un point, les boutons remplacent la courbe', (
      tester,
    ) async {
      List<Point<double>>? recu;
      await tester.pumpWidget(
        enveloppe(
          EditeurCourbe(points: courbeIdentite, onChanged: (p) => recu = p),
        ),
      );
      final zone = find.byType(CustomPaint).last;
      final r = tester.getRect(
        find.descendant(
          of: find.byType(EditeurCourbe),
          matching: find.byType(AspectRatio),
        ),
      );
      await tester.tapAt(r.topLeft + Offset(r.width * 0.5, r.height * 0.3));
      await tester.pump();
      expect(recu, hasLength(3));
      expect(recu![1].x, closeTo(0.5, 0.01));
      expect(recu![1].y, closeTo(0.7, 0.01));
      expect(zone, findsOneWidget);

      await tester.tap(find.text('Courbe en S'));
      expect(recu, courbeEnS);
      await tester.tap(find.text('Droite'));
      expect(recu, courbeIdentite);
    });

    testWidgets('glisser hors d’un point fait défiler la page (E2)', (
      tester,
    ) async {
      var points = courbeIdentite;
      await tester.pumpWidget(
        enveloppe(
          Column(
            children: [
              const SizedBox(height: 150),
              EditeurCourbe(
                points: const [Point(0, 0), Point(0.3, 0.5), Point(1, 1)],
                onChanged: (p) => points = p,
              ),
              const SizedBox(height: 1500),
            ],
          ),
        ),
      );
      final r = tester.getRect(
        find.descendant(
          of: find.byType(EditeurCourbe),
          matching: find.byType(AspectRatio),
        ),
      );
      final page = tester.state<ScrollableState>(find.byType(Scrollable));
      // Glissement vertical de 150 dp, loin du point.
      await tester.dragFrom(
        r.topLeft + Offset(r.width * 0.8, r.height * 0.7),
        const Offset(0, -150),
      );
      await tester.pumpAndSettle();
      expect(page.position.pixels, greaterThan(100));
      expect(points, courbeIdentite, reason: 'aucun point ajouté');
      // Parti du point, le glissement le déplace et la page ne bouge pas.
      final avant = page.position.pixels;
      final r2 = tester.getRect(
        find.descendant(
          of: find.byType(EditeurCourbe),
          matching: find.byType(AspectRatio),
        ),
      );
      await tester.dragFrom(
        r2.topLeft + Offset(r2.width * 0.3, r2.height * 0.5),
        const Offset(0, -40),
      );
      await tester.pumpAndSettle();
      expect(page.position.pixels, avant);
      expect(points, hasLength(3));
      expect(points[1].y, greaterThan(0.6));
    });

    testWidgets('gestes expliqués, points comptés pour TalkBack (E2, § 7)', (
      tester,
    ) async {
      await monter(tester, courbeIdentite);
      expect(find.text(textes.devAideCourbe), findsOneWidget);
      expect(
        textes.devAideCourbe,
        'Toucher ajoute un point, glisser le déplace, un appui long le '
        'retire.',
      );
      expect(
        find.bySemanticsLabel(descriptionCourbe(textes, 0)),
        findsOneWidget,
      );
      expect(descriptionCourbe(textes, 0), contains('aucun point ajouté'));
      expect(descriptionCourbe(textes, 1), contains('1 point ajouté.'));
      expect(descriptionCourbe(textes, 2), contains('2 points ajoutés.'));
    });

    testWidgets('un point glissé reste entre ses voisins', (tester) async {
      await monter(tester, const [Point(0, 0), Point(0.5, 0.5), Point(1, 1)]);
      final r = tester.getRect(
        find.descendant(
          of: find.byType(EditeurCourbe),
          matching: find.byType(AspectRatio),
        ),
      );
      final depart = r.topLeft + Offset(r.width * 0.5, r.height * 0.5);
      await tester.dragFrom(depart, Offset(r.width, -r.height * 0.2));
      await tester.pump();
      final peintre =
          tester
                  .widget<CustomPaint>(
                    find.byWidgetPredicate(
                      (w) => w is CustomPaint && w.painter is PeintreCourbe,
                    ),
                  )
                  .painter!
              as PeintreCourbe;
      expect(peintre.points, hasLength(3));
      expect(peintre.points[1].x, closeTo(1 - ecartMinimal, 1e-9));
      expect(peintre.points[1].y, greaterThan(0.5));
    });
  });

  group('Écran', () {
    for (final MapEntry(key: nom, value: theme) in themes.entries) {
      testWidgets('thème $nom : les 9 pages dans l’ordre', (tester) async {
        await ouvrir(tester, theme: theme);
        for (var i = 0; i < nombrePages; i++) {
          if (i < EtapeDeveloppement.values.length) {
            expect(find.text(reperePage(textes, i)), findsOneWidget);
          }
          if (i < EtapeDeveloppement.values.length) {
            expect(
              find.text(titreEtape(textes, EtapeDeveloppement.values[i])),
              findsWidgets,
            );
            await toucher(tester, find.text('Suivant'));
          }
        }
        expect(find.text('Suivant'), findsNothing);
        for (final e in EtapeDeveloppement.values) {
          await voir(tester, find.text(titreEtape(textes, e)));
          expect(find.text(titreEtape(textes, e)), findsWidgets);
        }
        expect(find.byType(VueHistogramme), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('doigt posé 120 ms sur « Redresser », puis page défilée : '
        'réglage inchangé', (tester) async {
      await ouvrir(tester, taille: const Size(360, 780));
      // Tant que la photo se calcule, l'indicateur d'attente tourne et
      // pumpAndSettle expire.
      await attendreQue(
        tester,
        () => photoPrincipale.evaluate().isNotEmpty,
        'photo affichée',
      );
      final redresser = find.byWidgetPredicate(
        (w) => w is Slider && w.min == -10 && w.max == 10,
      );
      await voir(tester, redresser);
      await tester.ensureVisible(redresser);
      await tester.pumpAndSettle();
      final piste = tester.getRect(redresser);
      final nbDemandes = demandes.length;
      final geste = await tester.startGesture(
        Offset(piste.left + piste.width * 0.8, piste.center.dy),
      );
      await tester.pump(const Duration(milliseconds: 120));
      await geste.moveBy(const Offset(0, -150));
      await tester.pump();
      await geste.up();
      await attendre(tester);
      expect(tester.widget<Slider>(redresser).value, 0);
      expect(
        demandes.skip(nbDemandes).map((d) => d.reglages.angleDeg),
        everyElement(0),
      );
    });

    testWidgets('360 × 780, étape 7 défilée en bas : photo et histogramme '
        'à l’écran', (tester) async {
      await ouvrir(tester, taille: const Size(360, 780));
      await attendreQue(
        tester,
        () => photoPrincipale.evaluate().isNotEmpty,
        'photo affichée',
      );
      for (var i = 0; i < 6; i++) {
        await toucher(tester, find.text('Suivant'));
      }
      expect(find.text(reperePage(textes, 6)), findsOneWidget);
      await voir(tester, find.text('Suivant'));
      await tester.ensureVisible(find.text('Suivant'));
      await tester.pump();
      for (final f in [photoPrincipale, find.byType(VueHistogramme)]) {
        expect(
          find.descendant(of: find.byType(ListView), matching: f),
          findsNothing,
        );
        final r = tester.getRect(f);
        expect(r.top, greaterThanOrEqualTo(0));
        expect(r.bottom, lessThanOrEqualTo(780));
      }
      // Le dernier curseur de la page se règle sous la photo.
      final dernier = tester.getRect(find.byType(Slider).last);
      expect(
        dernier.top,
        greaterThan(tester.getRect(find.byType(VueHistogramme)).bottom),
      );
      expect(dernier.bottom, lessThanOrEqualTo(780));
    });

    testWidgets('360 × 780 : « Suivant » ouvre la page par le haut', (
      tester,
    ) async {
      await ouvrir(tester, taille: const Size(360, 780));
      await attendreQue(
        tester,
        () => photoPrincipale.evaluate().isNotEmpty,
        'photo affichée',
      );
      final avant = tester.getRect(photoPrincipale);
      for (var i = 0; i < EtapeDeveloppement.values.length - 1; i++) {
        await toucher(tester, find.text('Suivant'));
        final repere = tester.getRect(find.text(reperePage(textes, i + 1)));
        expect(
          repere.top,
          greaterThanOrEqualTo(tester.getRect(find.byType(ListView)).top),
          reason: reperePage(textes, i + 1),
        );
        // La photo, gardée en haut, n'a pas bougé.
        expect(tester.getRect(photoPrincipale), avant);
      }
    });

    testWidgets('ouvert sur l’exposition (parcours) : « Étape 4 sur 8 »', (
      tester,
    ) async {
      await ouvrir(tester, etape: EtapeDeveloppement.exposition);
      expect(find.text(reperePage(textes, 3)), findsOneWidget);
      expect(reperePage(textes, 3), 'Étape 4 sur 8');
      expect(find.byTooltip('Moins de lumière'), findsOneWidget);
    });

    testWidgets(
      'photo illisible à l’ouverture : « Réessayer », puis la photo',
      (tester) async {
        var appels = 0;
        await ouvrir(
          tester,
          calcul: (d) async {
            if (++appels == 1) throw StateError('mémoire pleine');
            return calculer(d);
          },
        );
        expect(find.text(textes.photoIllisible), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        await tester.tap(find.text('Réessayer'));
        await attendreQue(
          tester,
          () => photoPrincipale.evaluate().isNotEmpty,
          'photo affichée après « Réessayer »',
        );
        expect(find.text(textes.photoIllisible), findsNothing);
      },
    );

    testWidgets(
      'calcul en échec pendant un réglage : l’outil reste utilisable',
      (tester) async {
        var appels = 0;
        await ouvrir(
          tester,
          etape: EtapeDeveloppement.exposition,
          calcul: (d) async {
            if (++appels == 2) throw StateError('mémoire pleine');
            return calculer(d);
          },
        );
        await toucher(tester, find.byTooltip('Moins de lumière'));
        await attendreQue(
          tester,
          () => find.text(textes.devReglageNonApplique).evaluate().isNotEmpty,
          'échec signalé',
        );
        await toucher(tester, find.byTooltip('Moins de lumière'));
        await attendreQue(
          tester,
          () => demandes.last.reglages.expositionTiers == -2,
          'nouveau calcul demandé après l’échec',
        );
        expect(appels, 3);
      },
    );

    testWidgets('exposition par tiers, puis réinitialisation', (tester) async {
      await ouvrir(tester);
      for (var i = 0; i < 3; i++) {
        await toucher(tester, find.text('Suivant'));
      }
      expect(find.text(reperePage(textes, 3)), findsOneWidget);
      await toucher(tester, find.byTooltip('Moins de lumière'));
      await attendreQue(
        tester,
        () => demandes.last.reglages.expositionTiers == -1,
        'exposition à −1 tiers demandée',
      );
      await toucher(tester, find.text(textes.devPartirJpeg));
      await attendreQue(
        tester,
        () =>
            demandes.last.jpeg && demandes.last.reglages.expositionTiers == -1,
        'JPEG demandé, exposition gardée',
      );
      await toucher(tester, find.byTooltip('Réinitialiser tous les réglages'));
      await attendreQue(
        tester,
        () =>
            identical(demandes.last.reglages, ReglagesDeveloppement.neutres) &&
            !demandes.last.jpeg,
        'réglages neutres et RAW demandés',
      );
    });

    test('taille du cadre : 13 cadres différents pour 13 crans (E7)', () {
      for (final f in FormatCadre.values) {
        final cadres = {
          for (var i = 0; i <= 12; i++) cadreRecadrage(f, 0.4 + i * 0.05),
        };
        expect(cadres, hasLength(13), reason: '$f');
        for (final c in cadres) {
          expect(c.left, greaterThanOrEqualTo(0));
          expect(c.top, greaterThanOrEqualTo(0));
          expect(c.left + c.width, lessThanOrEqualTo(1 + 1e-9));
          expect(c.top + c.height, lessThanOrEqualTo(1 + 1e-9));
          expect(
            c.width * largeurApercu / (c.height * hauteurApercu),
            closeTo(f.rapport, 0.02),
            reason: '$f',
          );
        }
      }
      // À 100 %, le plus grand cadre : toute la hauteur en 1:1.
      final carre = cadreRecadrage(FormatCadre.carre, 1);
      expect(carre.height, closeTo(1, 1e-9));
      expect(carre.width * largeurApercu, closeTo(hauteurApercu, 1e-6));
      // 1:1 à 70 % et à 85 % : deux cadres différents (même cadre avant).
      expect(
        cadreRecadrage(FormatCadre.carre, 0.7),
        isNot(cadreRecadrage(FormatCadre.carre, 0.85)),
      );
    });

    testWidgets('recadré en 1:1 à 60 %, étape 2 : « Avant » au même cadre '
        '(E4)', (tester) async {
      await ouvrir(tester);
      await attendreQue(
        tester,
        () => photoPrincipale.evaluate().isNotEmpty,
        'photo affichée',
      );
      await toucher(tester, find.text('1:1'));
      final taille = find.byWidgetPredicate(
        (w) => w is Slider && w.min == 0.4 && w.max == 1,
      );
      tester.widget<Slider>(taille).onChanged!(0.6);
      await attendreQue(
        tester,
        () =>
            demandes.last.reglages.cadre != null &&
            (demandes.last.reglages.cadre!.height - 0.6).abs() < 0.01,
        'cadre 1:1 à 60 % demandé',
      );
      // AvantApres empile « Après », puis « Avant » découpée par-dessus.
      List<ui.Image> images() => [
        for (final e
            in find
                .descendant(
                  of: photoPrincipale,
                  matching: find.byType(RawImage),
                )
                .evaluate())
          (e.widget as RawImage).image!,
      ];
      ui.Image apres() => images().first;
      ui.Image avant() => images().last;
      // Au recadrage, « Avant » reste la photo entière.
      await attendreQue(tester, () => apres().width == 204, 'après recadré');
      expect(avant().width, largeurApercu);
      await toucher(tester, find.text('Suivant'));
      await attendreQue(
        tester,
        () => avant().width == apres().width,
        '« Avant » au même cadre que « Après »',
      );
      expect(avant().width, 204);
      expect(avant().height, apres().height);
      // Retour au recadrage : « Avant » redevient la photo entière.
      await toucher(tester, find.text('Précédent'));
      await attendreQue(
        tester,
        () => avant().width == largeurApercu,
        '« Avant » entière au recadrage',
      );
    });

    testWidgets('JPEG choisi à l’étape 4, puis « Suivant » : retour au RAW '
        '(E6)', (tester) async {
      await ouvrir(tester, etape: EtapeDeveloppement.exposition);
      await attendreQue(
        tester,
        () => photoPrincipale.evaluate().isNotEmpty,
        'photo affichée',
      );
      final interrupteur = find.widgetWithText(
        SwitchListTile,
        textes.devPartirJpeg,
      );
      await toucher(tester, find.text(textes.devPartirJpeg));
      await attendreQue(tester, () => demandes.last.jpeg, 'JPEG demandé');
      await toucher(tester, find.text('Suivant'));
      expect(find.text(reperePage(textes, 4)), findsOneWidget);
      await attendreQue(
        tester,
        () => !demandes.last.jpeg,
        'RAW redemandé à l’étape 5',
      );
      await toucher(tester, find.text('Précédent'));
      expect(tester.widget<SwitchListTile>(interrupteur).value, isFalse);
      // Développement libre : le départ en JPEG reste possible, et le crédit
      // de la photo le dit.
      for (var i = 0; i < 5; i++) {
        await toucher(tester, find.text('Suivant'));
      }
      expect(find.text(textes.devTitreLibre), findsWidgets);
      final credit = textes.devCreditJpeg(
        credit: photoDeveloppement.credit(textes),
      );
      expect(find.text(credit), findsNothing);
      await toucher(tester, find.text(textes.devPartirJpeg));
      await attendreQue(tester, () => demandes.last.jpeg, 'JPEG demandé');
      expect(find.text(credit), findsOneWidget);
      expect(
        textes.devCreditJpeg(credit: photoDeveloppement.credit(textes)),
        contains('JPEG 8 bits'),
      );
    });

    testWidgets('recadrage : un format donne un cadre valide', (tester) async {
      await ouvrir(tester);
      await toucher(tester, find.text('1:1'));
      await attendreQue(
        tester,
        () => demandes.isNotEmpty && demandes.last.reglages.cadre != null,
        'cadre 1:1 demandé',
      );
      final c = demandes.last.reglages.cadre!;
      expect(c.left, greaterThanOrEqualTo(0));
      expect(c.left + c.width, lessThanOrEqualTo(1 + 1e-9));
      expect(c.width * largeurApercu, closeTo(c.height * hauteurApercu, 1));
      await toucher(tester, find.text('Image entière'));
      await attendreQue(
        tester,
        () => demandes.last.reglages.cadre == null,
        'image entière demandée',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('petit écran, texte ×2 : aucun débordement', (tester) async {
      await ouvrir(tester, taille: const Size(320, 640), echelle: 2);
      for (var i = 0; i < nombrePages - 1; i++) {
        await toucher(tester, find.text('Suivant'));
        expect(
          tester.takeException(),
          isNull,
          reason: reperePage(textes, i + 1),
        );
      }
    });

    testWidgets('« En grand », texte ×2 : barre à la taille du titre', (
      tester,
    ) async {
      await ouvrir(tester, echelle: 2);
      for (var i = 0; i < nombrePages - 1; i++) {
        await toucher(tester, find.text('Suivant'));
      }
      await toucher(tester, find.text('Voir en grand'));
      await attendreQue(
        tester,
        () => find.text('En grand').evaluate().isNotEmpty,
        'écran « En grand » ouvert',
      );
      expect(
        tester.getSize(find.byType(AppBar).last).height,
        greaterThanOrEqualTo(60),
      );
    });

    testWidgets('« Voir en grand », puis « Précédent » pendant le calcul : '
        'rien ne s’ouvre (E10)', (tester) async {
      final grand = Completer<void>();
      var fini = false;
      await ouvrir(
        tester,
        calcul: (d) async {
          if (!d.grande) return calculer(d);
          await grand.future;
          final r = await calculer(d);
          fini = true;
          return r;
        },
      );
      for (var i = 0; i < nombrePages - 1; i++) {
        await toucher(tester, find.text('Suivant'));
      }
      await toucher(tester, find.text('Voir en grand'));
      await toucher(tester, find.text('Précédent'));
      grand.complete();
      await attendreQue(tester, () => fini, 'grande image calculée');
      // Le temps du décodage : sans la correction, l'écran s'ouvrait ici.
      for (
        var i = 0;
        i < 100 && find.text('En grand').evaluate().isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      expect(find.text('En grand'), findsNothing);
      expect(find.text(reperePage(textes, 7)), findsOneWidget);
    });

    testWidgets('couleurs ouvertes sur les bleus (E11)', (tester) async {
      await ouvrir(tester, etape: EtapeDeveloppement.couleurs);
      await voir(tester, find.text('Bleus$ins: teinte'));
      expect(find.text('Bleus$ins: teinte'), findsOneWidget);
      expect(find.text('Rouges$ins: teinte'), findsNothing);
      final bleus = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Bleus'),
      );
      expect(bleus.selected, isTrue);
    });

    testWidgets('« En grand » : la photo décrite pour TalkBack (§ 7)', (
      tester,
    ) async {
      final semantique = tester.ensureSemantics();
      await ouvrir(tester);
      for (var i = 0; i < nombrePages - 1; i++) {
        await toucher(tester, find.text('Suivant'));
      }
      await toucher(tester, find.text('Voir en grand'));
      await attendreQue(
        tester,
        () => find.text('En grand').evaluate().isNotEmpty,
        'écran « En grand » ouvert',
      );
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(photoDeveloppement.description(textes)),
        findsOneWidget,
      );
      semantique.dispose();
    });

    testWidgets('page Recadrage : avant / après des verticales, crédits', (
      tester,
    ) async {
      await ouvrir(tester);
      // Le crédit paraît avec la photo, dont le calcul peut être lent.
      await attendreQue(
        tester,
        () =>
            find.text(photoDeveloppement.credit(textes)).evaluate().isNotEmpty,
        'photo affichée',
      );
      expect(find.text(photoDeveloppement.credit(textes)), findsOneWidget);
      await voir(tester, find.text(textes.devTitreVerticales));
      expect(find.text(textes.devTitreVerticales), findsOneWidget);
      expect(find.text(photoVerticales.credit(textes)), findsOneWidget);
      // L'image redressée : un Transform avec perspective.
      final perspective = find.byWidgetPredicate(
        (w) => w is Transform && w.transform.entry(3, 1) != 0,
      );
      expect(perspective, findsOneWidget);
    });

    testWidgets('développement libre : pas d’avant / après des verticales', (
      tester,
    ) async {
      await ouvrir(tester);
      for (var i = 0; i < nombrePages - 1; i++) {
        await toucher(tester, find.text('Suivant'));
      }
      expect(find.text(reperePage(textes, nombrePages - 1)), findsOneWidget);
      expect(
        find.text(textes.devTitreVerticales, skipOffstage: false),
        findsNothing,
      );
    });
  });
}
