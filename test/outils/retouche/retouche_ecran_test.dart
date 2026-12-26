import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/image_lineaire.dart';
import 'package:phanelie/calcul/raw.dart';
import 'package:phanelie/calcul/retouche.dart';
import 'package:phanelie/commun/avant_apres.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/outils/retouche/ecran_retouche.dart';
import 'package:phanelie/outils/retouche/image_substitution.dart';
import 'package:phanelie/outils/retouche/textes_retouche.dart';
import 'package:phanelie/outils/retouche/traitement_retouche.dart';
import 'package:phanelie/outils/retouche/zone_retouche.dart';

import '../../commun/aide_widgets.dart';

const ins = espaceInsecable;

final List<DemandeRetouche> demandes = [];

Future<ResultatRetouche> calculer(DemandeRetouche d) async {
  demandes.add(d);
  return calculerRetouche(d);
}

/// Opérations de la dernière demande de calcul.
List<Retouche> get dernieres => demandes.last.operations;

/// Laisse les calculs et le décodage se faire (hors du temps simulé) :
/// l'aperçu de 1 024 px demande plusieurs tours de boucle.
Future<void> attendre(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 2)),
    );
    await tester.pump();
  }
}

Future<void> ouvrir(
  WidgetTester tester, {
  ThemeData? theme,
  Size taille = const Size(800, 3000),
  double echelle = 1,
  Future<ResultatRetouche> Function(DemandeRetouche) calcul = calculer,
}) async {
  tester.view
    ..physicalSize = taille
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.runAsync(() async {
    await tester.pumpWidget(
      AppliTest(
        theme: theme ?? themes['jour'],
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(echelle)),
            child: EcranRetouche(calculer: calcul),
          ),
        ),
      ),
    );
  });
  await attendre(tester);
}

/// Position à l'écran du pixel [p] de l'image.
Offset ecran(WidgetTester tester, Point<double> p) {
  final zone = tester.getRect(find.byType(ZoneRetouche));
  final e = zone.width / largeurApercu;
  return zone.topLeft + Offset(p.x * e, p.y * e);
}

Future<void> choisir(WidgetTester tester, ModeRetouche m) async {
  await tester.tap(find.widgetWithText(ChoiceChip, nomMode(textes, m)));
  await attendre(tester);
}

/// Point de la marge en bas de l'écran, sous la photo gardée en haut : un
/// glissement parti de là fait défiler la page.
Offset marge(WidgetTester tester) => Offset(
  4,
  tester.view.physicalSize.height / tester.view.devicePixelRatio - 60,
);

Future<void> toucher(WidgetTester tester, Finder f) async {
  for (var i = 0; i < 60 && f.evaluate().isEmpty; i++) {
    await tester.dragFrom(marge(tester), const Offset(0, -250));
    await tester.pump();
  }
  // Laisse finir le défilement inertiel des glissements.
  await tester.pump(const Duration(seconds: 2));
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await attendre(tester);
}

double luminance(ResultatRetouche r, Point<double> p) {
  final i = (p.y.round() * r.largeur + p.x.round()) * 4;
  return (r.rgba[i] + r.rgba[i + 1] + r.rgba[i + 2]) / 3;
}

void main() {
  setUp(() {
    demandes.clear();
  });

  group('Conversion écran → image', () {
    test(
      'image en contain dans une zone plus haute : bandes en haut et bas',
      () {
        // 200 × 100 dans 100 × 100 : échelle 0,5, marge verticale de 25.
        const zone = Size(100, 100);
        expect(echelleContain(zone, 200, 100), 0.5);
        expect(
          pointImage(const Offset(50, 50), zone, 200, 100),
          const Point(100.0, 50.0),
        );
        expect(
          pointImage(const Offset(0, 25), zone, 200, 100),
          const Point(0.0, 0.0),
        );
        expect(pointImage(const Offset(50, 10), zone, 200, 100), isNull);
        expect(pointImage(const Offset(50, 90), zone, 200, 100), isNull);
      },
    );

    test('bord droit et bas bornés au dernier pixel', () {
      const zone = Size(100, 50);
      expect(
        pointImage(const Offset(100, 50), zone, 200, 100),
        const Point(199.0, 99.0),
      );
    });
  });

  group('Textes', () {
    test('« Limites » : règles des concours par section, IA (décision 11)', () {
      final texte = paragraphesLimites(textes).join(' ');
      expect(texte, contains('Fédération photographique de France'));
      expect(texte, contains('la nature et le reportage'));
      expect(texte, contains('un montage est accepté'));
      expect(texte, contains('IA sont interdites partout'));
      expect(texte, contains('lisez toujours le règlement'.substring(1)));
      // Le panorama assemble deux photos de la même scène réelle.
      expect(texte, contains('assembler deux scènes'));
      expect(texte, isNot(contains('la plupart des règlements')));
    });
  });

  group('Textes, comparaison', () {
    test(
      '« Comparer » activé : comment retoucher de nouveau, selon le mode',
      () {
        expect(
          consigneComparer(textes, ModeRetouche.pinceau),
          'Pour peindre, coupez la comparaison.',
        );
        expect(
          consigneComparer(textes, ModeRetouche.taches),
          'Pour effacer une poussière, coupez la comparaison.',
        );
        expect(
          consigneComparer(textes, ModeRetouche.degrade),
          'Pour poser un dégradé, coupez la comparaison.',
        );
        expect(consigneComparer(textes, ModeRetouche.limites), isNull);
      },
    );
  });

  group('Textes, filtre dégradé', () {
    test('ses limites : ciel brûlé, ce qui dépasse l’horizon (§ 3)', () {
      final texte = explicationMode(textes, ModeRetouche.degrade);
      expect(texte, contains('Il ne ramène pas un ciel brûlé'));
      expect(texte, contains('seul le vrai filtre l’aurait sauvé'));
      expect(texte, contains('Ce qui dépasse l’horizon s’assombrit aussi'));
    });
  });

  group('Trait du pinceau', () {
    test('trait continu : les points manquants sont ajoutés (E2)', () {
      final points = traitContinu(const [Point(0, 0), Point(100, 0)], 5);
      expect(points, hasLength(21));
      for (var i = 1; i < points.length; i++) {
        expect(
          points[i].distanceTo(points[i - 1]),
          lessThanOrEqualTo(5 + 1e-9),
        );
      }
      expect(points.last, const Point(100.0, 0.0));
      // Points trop proches omis, comme avant.
      expect(traitContinu(const [Point(0, 0), Point(2, 0)], 5), [
        const Point(0.0, 0.0),
      ]);
    });
  });

  group('Conversion pour l’écran', () {
    test('table partagée avec le développement : un niveau d’écart au plus '
        '(§ 6)', () {
      const ops = [
        RetoucheDegrade(
          arrivee: Point(512, 0),
          depart: Point(512, 300),
          gainIL: -1,
        ),
      ];
      final sortie = appliquerRetouches(imageSubstitutionRetouche(), ops);
      final rgba = calculerRetouche(const DemandeRetouche(ops)).rgba;
      expect(rgba, versRgba8Srgb(sortie));
      final exact = versRgba8(appliquerGamma(sortie));
      var ecart = 0;
      for (var i = 0; i < rgba.length; i++) {
        ecart = max(ecart, (rgba[i] - exact[i]).abs());
      }
      expect(ecart, lessThanOrEqualTo(1));
    });
  });

  group('Photo de substitution', () {
    test('côté long de 1 024 px, en 3:2', () {
      final im = imageSubstitutionRetouche();
      expect(im.largeur, 1024);
      expect(im.hauteur, 683);
    });

    test(
      'poussières plus sombres que le ciel voisin, effacées par la tache',
      () {
        final avant = calculerRetouche(const DemandeRetouche([]));
        final rayon = rayonTacheRelatif * hauteurApercu;
        final ops = <Retouche>[];
        for (final p in poussieres()) {
          final voisin = Point(p.x + 3 * rayon, p.y);
          expect(luminance(avant, p), lessThan(luminance(avant, voisin) - 20));
          ops.add(
            RetoucheTache(
              centre: p,
              rayon: rayon,
              source: sourceParDefaut(p, rayon, largeurApercu, hauteurApercu),
            ),
          );
        }
        final apres = calculerRetouche(DemandeRetouche(ops));
        for (final p in poussieres()) {
          final voisin = Point(p.x + 3 * rayon, p.y);
          expect(luminance(apres, p), closeTo(luminance(apres, voisin), 3));
        }
      },
    );
  });

  group('Écran', () {
    for (final MapEntry(key: nom, value: theme) in themes.entries) {
      testWidgets('thème $nom : les 4 pages', (tester) async {
        await ouvrir(tester, theme: theme);
        expect(find.byType(ZoneRetouche), findsOneWidget);
        expect(find.text('Rien à annuler'), findsOneWidget);
        expect(find.text('Rien à refaire'), findsOneWidget);
        for (final m in ModeRetouche.values) {
          await choisir(tester, m);
          expect(tester.takeException(), isNull);
        }
        expect(find.text(textes.retTitreLimites), findsWidgets);
        expect(find.byType(AvantApres), findsOneWidget);
        expect(find.byType(ZoneRetouche), findsNothing);
      });
    }

    testWidgets('toucher une poussière l’efface ; annuler, refaire', (
      tester,
    ) async {
      await ouvrir(tester);
      expect(find.text(etatPoussieres(textes, 3, 3)), findsOneWidget);
      await tester.tapAt(ecran(tester, poussieres()[1]));
      await attendre(tester);
      expect(dernieres.single, isA<RetoucheTache>());
      expect(find.text(etatPoussieres(textes, 2, 3)), findsOneWidget);

      await tester.tap(find.text('Annuler'));
      await attendre(tester);
      expect(dernieres, isEmpty);
      expect(find.text(etatPoussieres(textes, 3, 3)), findsOneWidget);

      await tester.tap(find.text('Refaire'));
      await attendre(tester);
      expect(dernieres, hasLength(1));
      expect(find.text('Rien à refaire'), findsOneWidget);
    });

    testWidgets('360 × 780 : un toucher à 8 dp d’une poussière l’efface ; '
        'loin des poussières, la retouche est à l’endroit touché (E1)', (
      tester,
    ) async {
      await ouvrir(tester, taille: const Size(360, 780));
      final p = poussieres()[1];
      await tester.tapAt(ecran(tester, p) - const Offset(8, 0));
      await attendre(tester);
      expect((dernieres.single as RetoucheTache).centre, p);
      // Sur le sable, loin de toute poussière : à l'endroit exact.
      const sable = Point(512.0, 600.0);
      await tester.tapAt(ecran(tester, sable));
      await attendre(tester);
      final t = dernieres.last as RetoucheTache;
      expect(t.centre.distanceTo(sable), lessThan(2));
      final compteur = find.text(etatPoussieres(textes, 2, 3));
      await tester.scrollUntilVisible(
        compteur,
        100,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      expect(compteur, findsOneWidget);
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
        await attendre(tester);
        expect(find.text(textes.photoIllisible), findsNothing);
        expect(find.byType(ZoneRetouche), findsOneWidget);
      },
    );

    testWidgets('calcul en échec pendant une retouche : message, puis la '
        'retouche suivante s’applique', (tester) async {
      var appels = 0;
      await ouvrir(
        tester,
        calcul: (d) async {
          if (++appels == 2) throw StateError('mémoire pleine');
          return calculer(d);
        },
      );
      await tester.tap(find.text('Corriger une poussière'));
      await attendre(tester);
      expect(find.text(textes.retNonAppliquee), findsOneWidget);
      await tester.tap(find.text('Corriger une poussière'));
      await attendre(tester);
      expect(appels, 3);
      expect(dernieres, hasLength(2));
    });

    testWidgets('« Corriger une poussière » trois fois : ciel propre', (
      tester,
    ) async {
      await ouvrir(tester);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('Corriger une poussière'));
        await attendre(tester);
      }
      expect(find.text(etatPoussieres(textes, 0, 3)), findsOneWidget);
      expect(find.text('Corriger une poussière'), findsNothing);
    });

    testWidgets('dégradé : plein effet au début du geste, −1 IL', (
      tester,
    ) async {
      await ouvrir(tester);
      await choisir(tester, ModeRetouche.degrade);
      final debut = ecran(tester, const Point(500, 10));
      final fin = ecran(tester, const Point(500, 300));
      await tester.dragFrom(debut, fin - debut);
      await attendre(tester);
      final d = dernieres.single as RetoucheDegrade;
      expect(d.gainIL, closeTo(-1, 1e-9));
      expect(d.arrivee.y, closeTo(10, 2));
      expect(d.depart.y, closeTo(300, 2));
      expect(find.text('$signeMoins${1}${ins}IL'), findsOneWidget);

      // Les curseurs modifient ce dernier dégradé, sans en ajouter.
      await tester.tap(find.byTooltip('Assombrir davantage'));
      await attendre(tester);
      final d2 = dernieres.single as RetoucheDegrade;
      expect(d2.gainIL, closeTo(-4 / 3, 1e-9));
      // Transition de 100 % à 75 % du geste (E6) : jamais plus de 100 %.
      expect(find.text('100$ins%'), findsOneWidget);
      expect(find.byTooltip('Transition plus longue'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.ancestor(
                of: find.byTooltip('Transition plus longue'),
                matching: find.byType(IconButton),
              ),
            )
            .onPressed,
        isNull,
        reason: '100 % : la plus longue',
      );
      await tester.tap(find.byTooltip('Transition plus courte'));
      await attendre(tester);
      final d3 = dernieres.single as RetoucheDegrade;
      expect(d3.depart.y - d3.arrivee.y, closeTo(217.5, 3));
      expect(find.text('75$ins%'), findsOneWidget);
    });

    testWidgets('un toucher glissé de 12 dp compte encore (E8)', (
      tester,
    ) async {
      await ouvrir(tester);
      const sable = Point(512.0, 600.0);
      final g = await tester.startGesture(ecran(tester, sable));
      await g.moveBy(const Offset(12, 0));
      await g.up();
      await attendre(tester);
      final t = dernieres.single as RetoucheTache;
      final e = tester.getSize(find.byType(ZoneRetouche)).width / largeurApercu;
      expect(t.centre.x, closeTo(sable.x + 12 / e, 1));
      // Au-delà du seuil de Flutter, ce n'est plus un toucher.
      final h = await tester.startGesture(ecran(tester, sable));
      await h.moveBy(const Offset(20, 0));
      await h.up();
      await attendre(tester);
      expect(dernieres, hasLength(1));
    });

    testWidgets('pinceau : sa taille se voit sous le doigt dès le contact ; '
        'trait du dégradé cerné de sombre (E7)', (tester) async {
      await ouvrir(tester);
      await choisir(tester, ModeRetouche.pinceau);
      final dessin = find.descendant(
        of: find.byType(ZoneRetouche),
        matching: find.byType(CustomPaint),
      );
      final e = tester.getSize(find.byType(ZoneRetouche)).width / largeurApercu;
      final g = await tester.startGesture(
        ecran(tester, const Point(300.0, 500.0)),
      );
      await tester.pump();
      expect(
        tester.renderObject(dessin.last),
        paints..circle(radius: 0.04 * hauteurApercu * e),
      );
      await g.up();
      await attendre(tester);
      await choisir(tester, ModeRetouche.degrade);
      final h = await tester.startGesture(
        ecran(tester, const Point(500.0, 20.0)),
      );
      await h.moveBy(const Offset(0, 100));
      await tester.pump();
      expect(
        tester.renderObject(dessin.last),
        paints
          ..line(strokeWidth: 4)
          ..line(color: Colors.white, strokeWidth: 2),
      );
      await h.up();
      await attendre(tester);
    });

    testWidgets('un glissement de moins de 8 px est ignoré', (tester) async {
      await ouvrir(tester);
      await choisir(tester, ModeRetouche.degrade);
      final debut = ecran(tester, const Point(500, 100));
      await tester.dragFrom(debut, const Offset(0, 5));
      await attendre(tester);
      expect(demandes.where((d) => d.operations.isNotEmpty), isEmpty);
    });

    testWidgets('« Assombrir le ciel » : le ciel perd de la lumière', (
      tester,
    ) async {
      await ouvrir(tester);
      await choisir(tester, ModeRetouche.degrade);
      await toucher(tester, find.text('Assombrir le ciel'));
      expect(dernieres.single, isA<RetoucheDegrade>());
      final avant = calculerRetouche(const DemandeRetouche([]));
      final apres = calculerRetouche(demandes.last);
      const haut = Point(300.0, 20.0);
      expect(luminance(apres, haut), lessThan(luminance(avant, haut) - 20));
    });

    testWidgets('« Assombrir le ciel » une seule fois : bouton désactivé, un '
        'seul dégradé (E5)', (tester) async {
      await ouvrir(tester);
      await choisir(tester, ModeRetouche.degrade);
      await toucher(tester, find.text('Assombrir le ciel'));
      expect(dernieres.single, isA<RetoucheDegrade>());
      final bouton = find.ancestor(
        of: find.text(textes.retCielAssombri),
        matching: find.byType(OutlinedButton),
      );
      expect(tester.widget<OutlinedButton>(bouton).onPressed, isNull);
      await tester.tap(find.text(textes.retCielAssombri));
      await attendre(tester);
      expect(dernieres.single, isA<RetoucheDegrade>());
      // L'effet se règle au curseur, sur ce même dégradé.
      await tester.tap(find.byTooltip('Assombrir davantage'));
      await attendre(tester);
      expect(
        (dernieres.single as RetoucheDegrade).gainIL,
        closeTo(-4 / 3, 1e-9),
      );
      expect(find.text(textes.retCielAssombri), findsOneWidget);
      // Annulé : le bouton revient.
      await tester.tap(find.text('Annuler'));
      await attendre(tester);
      expect(find.text('Assombrir le ciel'), findsOneWidget);
    });

    testWidgets('pinceau : éclaircir puis assombrir, 2/3 d’IL par trait', (
      tester,
    ) async {
      await ouvrir(tester);
      await choisir(tester, ModeRetouche.pinceau);
      final a = ecran(tester, const Point(200, 550));
      await tester.dragFrom(a, const Offset(150, 0));
      await attendre(tester);
      final p = dernieres.single as RetouchePinceau;
      expect(p.gainIL, closeTo(2 / 3, 1e-9));
      expect(p.rayon, closeTo(0.04 * hauteurApercu, 1e-9));
      expect(p.points.length, greaterThan(1));

      await tester.tap(find.text('Assombrir'));
      await tester.tap(find.text('Grand'));
      await tester.pump();
      await tester.dragFrom(a, const Offset(150, 0));
      await attendre(tester);
      final q = dernieres.last as RetouchePinceau;
      expect(dernieres, hasLength(2));
      expect(q.gainIL, closeTo(-2 / 3, 1e-9));
      expect(q.rayon, closeTo(0.08 * hauteurApercu, 1e-9));
    });

    testWidgets('360 × 780, petit pinceau : un trait rapide garde le plein '
        'effet tout du long (E2)', (tester) async {
      await ouvrir(tester, taille: const Size(360, 780));
      await choisir(tester, ModeRetouche.pinceau);
      await toucher(
        tester,
        find.widgetWithText(ChoiceChip, nomTaillePinceau(textes, 0)),
      );
      // 250 dp en pas de 16 dp : un geste rapide.
      final g = await tester.startGesture(
        ecran(tester, const Point(80.0, 500.0)),
      );
      for (var i = 0; i < 15; i++) {
        await g.moveBy(const Offset(16, 0));
      }
      await g.moveBy(const Offset(10, 0));
      await g.up();
      await attendre(tester);
      final p = dernieres.single as RetouchePinceau;
      expect(p.rayon, closeTo(0.02 * hauteurApercu, 1e-9));
      final m = masqueTrace(
        p.points,
        p.rayon,
        p.douceur,
        largeur: largeurApercu,
        hauteur: hauteurApercu,
      );
      final y = p.points.first.y.round();
      final x0 = p.points.first.x.ceil(), x1 = p.points.last.x.floor();
      expect(x1 - x0, greaterThan(700));
      for (var x = x0; x <= x1; x++) {
        expect(
          m.valeurs[y * largeurApercu + x],
          closeTo(1, 1e-6),
          reason: 'x = $x',
        );
      }
    });

    testWidgets('« Éclaircir le premier plan » : un trait tout prêt, sans '
        'geste (décision 12)', (tester) async {
      await ouvrir(tester);
      await choisir(tester, ModeRetouche.pinceau);
      expect(find.text(textes.retAssombrirPremierPlan), findsNothing);
      await toucher(tester, find.text(textes.retEclaircirPremierPlan));
      final p = dernieres.single as RetouchePinceau;
      expect(p.gainIL, closeTo(2 / 3, 1e-9));
      expect(p.rayon, closeTo(0.04 * hauteurApercu, 1e-9));
      expect(p.points.length, greaterThan(50));
      for (final q in p.points) {
        expect(q.y, closeTo(premierPlanRelatif * (hauteurApercu - 1), 1e-9));
      }
      final avant = calculerRetouche(const DemandeRetouche([]));
      final apres = calculerRetouche(demandes.last);
      final sable = Point(512.0, premierPlanRelatif * (hauteurApercu - 1));
      expect(
        luminance(apres, sable),
        greaterThan(luminance(avant, sable) + 10),
      );
    });

    testWidgets(
      '« Assombrir » choisi : le bouton tout prêt devient « Assombrir '
      'le premier plan », avec son icône, et assombrit',
      (tester) async {
        await ouvrir(tester);
        await choisir(tester, ModeRetouche.pinceau);
        await tester.tap(find.text('Assombrir'));
        await tester.pump();
        expect(find.text(textes.retEclaircirPremierPlan), findsNothing);
        final bouton = find.ancestor(
          of: find.text(textes.retAssombrirPremierPlan),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        );
        expect(
          find.descendant(
            of: bouton,
            matching: find.byIcon(Icons.nights_stay_outlined),
          ),
          findsOneWidget,
        );
        await toucher(tester, find.text(textes.retAssombrirPremierPlan));
        final p = dernieres.single as RetouchePinceau;
        expect(p.gainIL, closeTo(-2 / 3, 1e-9));
        final avant = calculerRetouche(const DemandeRetouche([]));
        final apres = calculerRetouche(demandes.last);
        final sable = Point(512.0, premierPlanRelatif * (hauteurApercu - 1));
        expect(luminance(apres, sable), lessThan(luminance(avant, sable) - 10));
      },
    );

    testWidgets('comparer, pinceau : le geste sur la photo ne peint pas, et '
        'l’interrupteur le dit', (tester) async {
      await ouvrir(tester);
      await choisir(tester, ModeRetouche.pinceau);
      await tester.tap(find.text('Comparer avant / après'));
      await tester.pump();
      expect(
        find.textContaining('Pour peindre, coupez la comparaison.'),
        findsOneWidget,
      );
      await tester.dragFrom(
        tester.getCenter(find.byType(AvantApres)),
        const Offset(150, 0),
      );
      await attendre(tester);
      expect(dernieres, isEmpty);
      expect(demandes.where((d) => d.operations.isNotEmpty), isEmpty);
    });

    testWidgets('comparer : avant / après à la place de la zone', (
      tester,
    ) async {
      await ouvrir(tester);
      await tester.tap(find.text('Comparer avant / après'));
      await tester.pump();
      expect(find.byType(AvantApres), findsOneWidget);
      expect(find.byType(ZoneRetouche), findsNothing);
    });

    testWidgets('réinitialiser efface toutes les retouches', (tester) async {
      await ouvrir(tester);
      await tester.tap(find.text('Corriger une poussière'));
      await attendre(tester);
      await tester.tap(find.byTooltip('Effacer toutes les retouches'));
      await attendre(tester);
      expect(dernieres, isEmpty);
      expect(find.text('Rien à annuler'), findsOneWidget);
      expect(find.text('Rien à refaire'), findsOneWidget);
    });

    testWidgets('360 × 780, pinceau : page défilée en bas, photo à l’écran', (
      tester,
    ) async {
      await ouvrir(tester, taille: const Size(360, 780));
      await choisir(tester, ModeRetouche.pinceau);
      final zone = find.byType(ZoneRetouche);
      expect(
        find.descendant(of: find.byType(ListView), matching: zone),
        findsNothing,
      );
      final avant = tester.getRect(zone);
      for (var i = 0; i < 10; i++) {
        await tester.dragFrom(marge(tester), const Offset(0, -250));
        await tester.pump();
      }
      await tester.pump(const Duration(seconds: 2));
      expect(tester.getRect(zone), avant);
      expect(avant.top, greaterThanOrEqualTo(0));
      expect(avant.bottom, lessThan(780 * 0.55));
    });

    testWidgets('photo dans la liste (paysage) : glisser sur la photo fait '
        'défiler la page en mode Taches, trace un trait en mode Pinceau', (
      tester,
    ) async {
      await ouvrir(tester, taille: const Size(900, 400));
      final zone = find.byType(ZoneRetouche);
      expect(
        find.descendant(of: find.byType(ListView).first, matching: zone),
        findsOneWidget,
      );
      final depart = tester.getRect(zone).top;
      // Taches : un toucher suffit, la zone laisse le glissement à la page.
      await tester.drag(zone, const Offset(0, -80));
      await tester.pump(const Duration(seconds: 2));
      await attendre(tester);
      expect(tester.getRect(zone).top, lessThan(depart));
      expect(demandes.where((d) => d.operations.isNotEmpty), isEmpty);
      // Pinceau : la zone garde le geste, la page ne bouge pas.
      await choisir(tester, ModeRetouche.pinceau);
      final haut = tester.getRect(zone).top;
      await tester.drag(zone, const Offset(0, 60));
      await tester.pump(const Duration(seconds: 2));
      await attendre(tester);
      expect(tester.getRect(zone).top, haut);
      expect(dernieres.single, isA<RetouchePinceau>());
    });

    testWidgets('petit écran, texte ×2 : aucun débordement', (tester) async {
      await ouvrir(tester, taille: const Size(320, 640), echelle: 2);
      for (final m in ModeRetouche.values) {
        final puce = find.widgetWithText(ChoiceChip, nomMode(textes, m));
        await toucher(tester, puce);
        // Parcourt toute la page en glissant dans la marge.
        for (var i = 0; i < 25; i++) {
          await tester.dragFrom(marge(tester), const Offset(0, -250));
          await tester.pump();
        }
        expect(tester.takeException(), isNull, reason: '$m');
        for (var i = 0; i < 25; i++) {
          await tester.dragFrom(marge(tester), const Offset(0, 250));
          await tester.pump();
        }
      }
    });
  });
}
