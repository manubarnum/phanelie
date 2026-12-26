import 'dart:async';
import 'dart:io';
import 'dart:math' show max;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/boussole.dart';
import 'package:phanelie/calcul/lieux.dart';
import 'package:phanelie/calcul/soleil.dart';
import 'package:phanelie/calcul/villes.dart';
import 'package:phanelie/natif/boussole.dart';
import 'package:phanelie/outils/heure_doree/direction_soleil.dart';
import 'package:phanelie/outils/heure_doree/ecran_heure_doree.dart';
import 'package:phanelie/outils/heure_doree/frise_journee.dart';
import 'package:phanelie/outils/heure_doree/service_lieu.dart';
import 'package:phanelie/outils/heure_doree/textes_heure_doree.dart';
import 'package:phanelie/theme/couleurs.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../commun/aide_widgets.dart';

/// Espace insécable des textes.
const ins = '\u00A0';

/// Le 21 juin 2026 à 10 h, heure du téléphone : avant le midi solaire.
DateTime matin() => DateTime(2026, 6, 21, 10);

const forges = Lieu(
  'Forges-les-Eaux',
  49.613,
  1.544,
  codePostal: '76440',
  precision: 'Seine-Maritime',
);

const tromso = Lieu('Tromsø', 69.65, 18.96);

Stream<LectureBoussole> sansBoussole() =>
    Stream.value(LectureBoussole.indisponible);

/// Écriture du lieu choisi ralentie, comme sur un téléphone lent.
class _ServiceLent extends ServiceLieu {
  _ServiceLent({super.chercher, super.villes});

  @override
  Future<void> choisir(Lieu lieu) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    await super.choisir(lieu);
  }
}

Future<ServiceLieu> ouvrir(
  WidgetTester tester, {
  ThemeData? theme,
  ServiceLieu? service,
  DateTime Function() horloge = matin,
  Stream<LectureBoussole> Function() lectures = sansBoussole,
  SourceBoussole? source,
  double echelle = 1,
  bool petit = false,
  Size taille = const Size(800, 3000),
}) async {
  if (petit) {
    petitEcran(tester);
  } else {
    tester.view
      ..physicalSize = taille
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  final s = service ?? ServiceLieu();
  await tester.pumpWidget(
    AppliTest(
      theme: theme ?? themes['jour'],
      // Textes de Flutter en français, comme dans l'appli.
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(echelle)),
          child: EcranHeureDoree(
            service: s,
            horloge: horloge,
            lectures:
                source ??
                ({required latitude, required longitude}) => lectures(),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return s;
}

/// Un événement du flux arrive dans une microtâche : une image pour le
/// recevoir, une autre pour l'afficher.
Future<void> lire(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
}

/// Vraie liste des villes, lue hors du temps simulé.
final List<Ville> villes = villesDepuisJson(
  File('assets/donnees/villes.json').readAsStringSync(),
);

/// Recherche de communes seulement.
Future<List<Ville>> sansVilles() async => const [];

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    testWidgets('lieu par défaut, créneaux et frise ($nom)', (tester) async {
      await ouvrir(tester, theme: theme);
      final cr = creneaux(
        DateTime(2026, 6, 21),
        lieuParDefaut.latitude,
        lieuParDefaut.longitude,
        decalageLieu: DateTime(2026, 6, 21, 12).timeZoneOffset,
      );
      expect(find.text('Gournay-en-Bray'), findsOneWidget);
      expect(
        find.text(libelleDate(textes, DateTime(2026, 6, 21), matin())),
        findsOneWidget,
      );
      expect(find.byType(FriseJournee), findsOneWidget);
      expect(find.text('Matin'), findsOneWidget);
      expect(find.text('Soir'), findsOneWidget);
      expect(
        find.text(libelleHeure(textes, cr.lever!.toLocal())),
        findsOneWidget,
      );
      expect(
        find.text(libelleHeure(textes, cr.coucher!.toLocal())),
        findsOneWidget,
      );
      expect(find.text(libelleCap(textes, cr.azimutLeverDeg!)), findsOneWidget);
      final doree = cr.heureDoreeSoir!;
      expect(
        find.text(
          libelleCreneau(textes, doree.debut.toLocal(), doree.fin.toLocal()),
        ),
        findsOneWidget,
      );
      expect(find.byType(FlecheDirection), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('360 dp : 8 dp entre chacune des cinq cartes (E9)', (
    tester,
  ) async {
    await ouvrir(
      tester,
      taille: const Size(360, 3000),
      lectures: () => Stream.value(
        const LectureBoussole(disponible: true, cap: 0, precision: 3),
      ),
    );
    final cartes = tester
        .widgetList(find.byType(Card))
        .map((c) => tester.getRect(find.byWidget(c)))
        .toList();
    expect(cartes, hasLength(5));
    for (var i = 1; i < cartes.length; i++) {
      expect(cartes[i].top - cartes[i - 1].bottom, 8, reason: 'carte $i');
    }
  });

  testWidgets('veille, lendemain et retour à aujourd’hui', (tester) async {
    await ouvrir(tester);
    expect(find.byIcon(Icons.today), findsNothing);
    await tester.tap(find.byTooltip('Jour suivant'));
    await tester.pumpAndSettle();
    expect(find.text('Lundi\n22 juin'), findsOneWidget);
    expect(find.byIcon(Icons.today), findsOneWidget);
    await tester.tap(find.byTooltip('Jour précédent'));
    await tester.tap(find.byTooltip('Jour précédent'));
    await tester.pumpAndSettle();
    expect(find.text('Samedi\n20 juin'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.today));
    await tester.pumpAndSettle();
    expect(find.textContaining('Aujourd’hui'), findsOneWidget);
  });

  testWidgets('minuit passé, l’outil ouvert : « Aujourd’hui » suit (E8)', (
    tester,
  ) async {
    var maintenant = DateTime(2026, 12, 21, 23, 59, 30);
    await ouvrir(tester, horloge: () => maintenant);
    expect(find.text('Aujourd’hui\nlundi 21 décembre'), findsOneWidget);
    maintenant = DateTime(2026, 12, 22, 0, 0, 30);
    await tester.pump(const Duration(minutes: 1));
    expect(find.text('Aujourd’hui\nmardi 22 décembre'), findsOneWidget);
    // Un autre jour affiché : il reste affiché à minuit.
    await tester.tap(find.byTooltip('Jour précédent'));
    await tester.pumpAndSettle();
    expect(find.text('Lundi\n21 décembre'), findsOneWidget);
    maintenant = DateTime(2026, 12, 23, 0, 0, 30);
    await tester.pump(const Duration(minutes: 1));
    expect(find.text('Lundi\n21 décembre'), findsOneWidget);
  });

  testWidgets('date choisie au calendrier (D15)', (tester) async {
    await ouvrir(tester);
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('25'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(
      find.text(libelleDate(textes, DateTime(2026, 6, 25), matin())),
      findsOneWidget,
    );
  });

  testWidgets('calendrier en français ; « 05/06/2026 » saisi : le 5 juin', (
    tester,
  ) async {
    await ouvrir(tester, horloge: () => DateTime(2026, 12, 21, 10));
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pumpAndSettle();
    expect(find.text('décembre 2026'), findsOneWidget);
    expect(find.text('Annuler'), findsOneWidget);
    // Saisie au clavier : jour, puis mois.
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.byType(TextField),
      ),
      '05/06/2026',
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Vendredi\n5 juin'), findsOneWidget);
  });

  testWidgets('calendrier rouvert après sa dernière date, le 01/01/2032 '
      '(E11)', (tester) async {
    await ouvrir(tester, horloge: () => DateTime(2026, 12, 21, 10));
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.byType(TextField),
      ),
      '31/12/2031',
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Jour suivant'));
    await tester.pumpAndSettle();
    expect(find.text('Jeudi\n1er janvier 2032'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(DatePickerDialog), findsOneWidget);
    expect(find.text('janvier 2032'), findsOneWidget);
  });

  testWidgets('régions polaires : soleil absent en décembre', (tester) async {
    final service = ServiceLieu();
    await service.choisir(tromso);
    await ouvrir(
      tester,
      service: service,
      horloge: () => DateTime(2026, 12, 21, 10),
    );
    expect(find.text('Le soleil ne se lève pas ce jour-là.'), findsNWidgets(2));
    expect(find.byType(FlecheDirection), findsNothing);
    expect(find.byType(BoussoleDirecte), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('soleil à 2,4° à midi : lumière dorée toute la journée '
      '(E13)', (tester) async {
    final service = ServiceLieu();
    await service.choisir(const Lieu('Reykjavik', 64.15, -21.94));
    await ouvrir(
      tester,
      service: service,
      horloge: () => DateTime(2026, 12, 21, 10),
    );
    expect(
      find.text(
        'Soleil bas toute la journée$ins: lumière dorée sans interruption',
      ),
      findsNWidgets(2),
    );
  });

  testWidgets('dernier jour du soleil de minuit : déjà levé, puis un '
      'coucher (E13)', (tester) async {
    final service = ServiceLieu();
    await service.choisir(tromso);
    await ouvrir(
      tester,
      service: service,
      horloge: () => DateTime(2026, 7, 25, 10),
    );
    expect(find.text('Déjà levé$ins: soleil de minuit.'), findsOneWidget);
    expect(find.text('Le soleil ne se couche pas ce jour-là.'), findsNothing);
  });

  testWidgets('créneau absent : message du créneau', (tester) async {
    final service = ServiceLieu();
    await service.choisir(tromso);
    await ouvrir(tester, service: service);
    expect(find.textContaining('Pas d’heure'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  group('boussole', () {
    testWidgets('sans boussole : carte masquée', (tester) async {
      await ouvrir(tester);
      expect(find.text('Boussole'), findsNothing);
    });

    testWidgets('cap lu : consigne vers le lever le matin', (tester) async {
      final cr = creneaux(
        DateTime(2026, 6, 21),
        lieuParDefaut.latitude,
        lieuParDefaut.longitude,
        decalageLieu: DateTime(2026, 6, 21, 12).timeZoneOffset,
      );
      final controleur = StreamController<LectureBoussole>();
      addTearDown(controleur.close);
      await ouvrir(tester, lectures: () => controleur.stream);
      expect(find.text('Boussole'), findsOneWidget);
      controleur.add(
        LectureBoussole(disponible: true, cap: cr.azimutLeverDeg, precision: 3),
      );
      await lire(tester);
      expect(find.text('Vous faites face au lever du soleil.'), findsOneWidget);
      controleur.add(
        LectureBoussole(
          disponible: true,
          cap: cr.azimutLeverDeg! - 30,
          precision: 3,
        ),
      );
      await lire(tester);
      expect(find.text('Tournez-vous de 30° vers la droite.'), findsOneWidget);
      expect(find.text(textes.boussoleEtalonnage), findsNothing);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Coucher'));
      await tester.pump();
      expect(find.textContaining('coucher à'), findsOneWidget);
    });

    testWidgets('trait du soleil cerné d’encre sur le cadran (§ 7)', (
      tester,
    ) async {
      await ouvrir(
        tester,
        lectures: () => Stream.value(
          const LectureBoussole(disponible: true, cap: 0, precision: 3),
        ),
      );
      final cadran = tester.renderObject(
        find.byWidgetPredicate(
          (w) =>
              w is CustomPaint &&
              w.painter.runtimeType.toString() == '_PeintreCadran',
        ),
      );
      final traits = <Paint>[];
      expect(
        cadran,
        paints..everything((methode, arguments) {
          if (methode == #drawLine) traits.add(arguments.last as Paint);
          return true;
        }),
      );
      final dessous = traits.indexWhere((p) => p.strokeWidth == 5);
      expect(dessous, isNot(-1));
      final c = themes['jour']!.extension<CouleursPhanelie>()!;
      expect(traits[dessous].color.toARGB32(), c.textePrincipal.toARGB32());
      expect(traits[dessous + 1].strokeWidth, 3);
      expect(traits[dessous + 1].color.toARGB32(), c.heureDoree.toARGB32());
    });

    testWidgets('précision faible : message d’étalonnage', (tester) async {
      await ouvrir(
        tester,
        lectures: () =>
            Stream.value(const LectureBoussole(disponible: true, cap: 90)),
      );
      expect(find.text(textes.boussoleEtalonnage), findsOneWidget);
    });

    testWidgets('l’après-midi, le coucher est choisi au départ', (
      tester,
    ) async {
      await ouvrir(
        tester,
        horloge: () => DateTime(2026, 6, 21, 17),
        lectures: () => Stream.value(
          const LectureBoussole(disponible: true, cap: 0, precision: 3),
        ),
      );
      final coucher = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Coucher'),
      );
      expect(coucher.selected, isTrue);
    });

    testWidgets('le lieu est transmis à l’écoute, pour la déclinaison ; '
        'autre lieu : nouvelle écoute (décision 27)', (tester) async {
      final ecoutes = <(double, double)>[];
      final service = ServiceLieu();
      await ouvrir(
        tester,
        service: service,
        source: ({required latitude, required longitude}) {
          ecoutes.add((latitude, longitude));
          return Stream.value(
            const LectureBoussole(disponible: true, cap: 0, precision: 3),
          );
        },
      );
      expect(ecoutes, [(lieuParDefaut.latitude, lieuParDefaut.longitude)]);
      await service.choisir(forges);
      await tester.pumpAndSettle();
      expect(ecoutes, [
        (lieuParDefaut.latitude, lieuParDefaut.longitude),
        (forges.latitude, forges.longitude),
      ]);
    });

    testWidgets('« Coucher » choisi, aller-retour en haut de page : '
        'toujours choisi (E3)', (tester) async {
      await ouvrir(
        tester,
        taille: const Size(360, 780),
        lectures: () => Stream.value(
          const LectureBoussole(disponible: true, cap: 0, precision: 3),
        ),
      );
      final liste = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Boussole'),
        300,
        scrollable: liste,
      );
      await tester.pumpAndSettle();
      // Le matin, le lever est choisi au départ.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Coucher'));
      await tester.pumpAndSettle();
      // En haut de page, la liste détruit la carte de la boussole.
      await tester.drag(liste, const Offset(0, 3000));
      await tester.pumpAndSettle();
      expect(find.byType(BoussoleDirecte, skipOffstage: false), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Boussole'),
        300,
        scrollable: liste,
      );
      await tester.pumpAndSettle();
      final coucher = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Coucher'),
      );
      expect(coucher.selected, isTrue);
      // Un autre jour : de nouveau le choix automatique (le lever).
      await tester.drag(liste, const Offset(0, 3000));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Jour suivant'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Boussole'),
        300,
        scrollable: liste,
      );
      await tester.pumpAndSettle();
      final lever = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Lever'),
      );
      expect(lever.selected, isTrue);
    });
  });

  group('choix du lieu', () {
    /// Ouvre le choix du lieu, tape [texte] et attend la fin de la pause.
    Future<void> taper(WidgetTester tester, String texte) async {
      await tester.tap(find.text('Gournay-en-Bray'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), texte);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
    }

    List<String> resultats(WidgetTester tester) => [
      for (final l in tester.widgetList<ListTile>(find.byType(ListTile)))
        (l.title! as Text).data!,
    ];

    testWidgets('ville d’Europe : trouvée, choisie, écart d’heure dit', (
      tester,
    ) async {
      final service = ServiceLieu(
        villes: () async => villes,
        chercher: (_) async => (etat: EtatRecherche.trouve, lieux: [forges]),
      );
      await ouvrir(tester, service: service);
      expect(find.textContaining('Pour l’heure de ce lieu'), findsNothing);
      await taper(tester, 'Lisboa');
      await tester.pumpAndSettle();
      expect(resultats(tester), ['Lisbonne', 'Forges-les-Eaux']);
      expect(find.text('Lisboa · Portugal'), findsOneWidget);
      await tester.tap(find.text('Lisbonne'));
      await tester.pumpAndSettle();
      expect(service.courant.value.fuseau, 'Europe/Lisbon');
      final midi = DateTime(matin().year, matin().month, matin().day, 12);
      final message = avertissementFuseau(
        textes,
        ecart: ecartHeure(service.courant.value, midi),
        probable: false,
        web: false,
      );
      // Rien à dire si les tests tournent à l'heure de Lisbonne.
      expect(
        find.textContaining('Pour l’heure de ce lieu'),
        message == null ? findsNothing : findsOneWidget,
      );
      if (message != null) expect(find.text(message), findsOneWidget);
    });

    testWidgets('réseau lent : les villes d’abord, puis les communes '
        'dessous', (tester) async {
      final reponse = Completer<ResultatRecherche>();
      final service = ServiceLieu(
        villes: () async => villes,
        chercher: (_) => reponse.future,
      );
      await ouvrir(tester, service: service);
      await taper(tester, 'Londres');
      expect(resultats(tester), isEmpty);
      await tester.pump(const Duration(seconds: 2));
      expect(resultats(tester).first, 'Londres');
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      const commune = Lieu('Londres', 44.5, 0.3, codePostal: '47120');
      reponse.complete((etat: EtatRecherche.trouve, lieux: [commune]));
      await tester.pumpAndSettle();
      expect(find.text('47120'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('47120')).dy,
        greaterThan(tester.getTopLeft(find.text('Royaume-Uni').first).dy),
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('hors ligne : villes, françaises comprises, et message', (
      tester,
    ) async {
      final service = ServiceLieu(
        villes: () async => villes,
        chercher: (_) async => (etat: EtatRecherche.horsLigne, lieux: <Lieu>[]),
      );
      await ouvrir(tester, service: service);
      await taper(tester, 'Rouen');
      await tester.pumpAndSettle();
      expect(resultats(tester).first, 'Rouen');
      expect(find.text(textes.rechercheHorsLigne), findsOneWidget);
    });

    testWidgets('liste des villes illisible : les communes restent', (
      tester,
    ) async {
      final service = ServiceLieu(
        villes: () async => throw const FormatException('villes'),
        chercher: (_) async => (etat: EtatRecherche.trouve, lieux: [forges]),
      );
      await ouvrir(tester, service: service);
      await taper(tester, 'Forges');
      await tester.pumpAndSettle();
      expect(resultats(tester), ['Forges-les-Eaux']);
    });

    testWidgets('nom de deux lettres : la ville de ce nom, et le message', (
      tester,
    ) async {
      final service = ServiceLieu(
        villes: () async => villes,
        chercher: (_) => throw StateError('aucune requête attendue'),
      );
      await ouvrir(tester, service: service);
      await taper(tester, 'Ås');
      await tester.pumpAndSettle();
      expect(resultats(tester), contains('Ås'));
      expect(find.text(textes.lieuNomCourt), findsOneWidget);
    });

    testWidgets('rien trouvé : essayer la ville voisine', (tester) async {
      final service = ServiceLieu(
        villes: () async => villes,
        chercher: (_) async => (etat: EtatRecherche.trouve, lieux: <Lieu>[]),
      );
      await ouvrir(tester, service: service);
      await taper(tester, 'Zzzzz');
      await tester.pumpAndSettle();
      expect(find.text(textes.rechercheAucunLieu), findsOneWidget);
    });

    testWidgets('recherche d’une commune puis choix', (tester) async {
      final cherches = <String>[];
      final service = ServiceLieu(
        villes: sansVilles,
        chercher: (texte) async {
          cherches.add(texte);
          return (etat: EtatRecherche.trouve, lieux: [forges]);
        },
      );
      await ouvrir(tester, service: service);
      await tester.tap(find.text('Gournay-en-Bray'));
      await tester.pumpAndSettle();
      expect(find.text('Choisir le lieu'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Fo');
      await tester.pump(const Duration(seconds: 1));
      expect(cherches, isEmpty);
      await tester.enterText(find.byType(TextField), 'Forg');
      await tester.enterText(find.byType(TextField), 'Forges');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      // Une seule requête pour la saisie, après la pause.
      expect(cherches, ['Forges']);
      await tester.tap(find.text('Forges-les-Eaux'));
      await tester.pumpAndSettle();

      expect(find.text('Choisir le lieu'), findsNothing);
      expect(service.courant.value, forges);
      expect(find.text('Forges-les-Eaux'), findsOneWidget);
    });

    testWidgets('« Eu » saisi : message, aucune requête (E6)', (tester) async {
      final cherches = <String>[];
      final service = ServiceLieu(
        villes: sansVilles,
        chercher: (texte) async {
          cherches.add(texte);
          return (etat: EtatRecherche.trouve, lieux: <Lieu>[]);
        },
      );
      await ouvrir(tester, service: service);
      await tester.tap(find.text('Gournay-en-Bray'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Eu');
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(textes.lieuNomCourt), findsOneWidget);
      expect(cherches, isEmpty);
      // Champ vidé : plus de message.
      await tester.enterText(find.byType(TextField), '');
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(textes.lieuNomCourt), findsNothing);
      expect(cherches, isEmpty);
    });

    testWidgets('lieu touché deux fois, écriture lente : l’outil reste '
        'ouvert (E7)', (tester) async {
      tester.view
        ..physicalSize = const Size(800, 3000)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final service = _ServiceLent(
        villes: sansVilles,
        chercher: (_) async => (etat: EtatRecherche.trouve, lieux: [forges]),
      );
      // L'outil ouvert par-dessus une autre page, comme dans l'appli.
      final navigateur = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        AppliTest(
          navigatorKey: navigateur,
          theme: themes['jour'],
          home: const Scaffold(body: Text('Accueil')),
        ),
      );
      unawaited(
        navigateur.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => EcranHeureDoree(
              service: service,
              horloge: matin,
              lectures: ({required latitude, required longitude}) =>
                  sansBoussole(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gournay-en-Bray'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Forges');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Forges-les-Eaux'));
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(find.text('Forges-les-Eaux'));
      await tester.pumpAndSettle();
      expect(find.text('Choisir le lieu'), findsNothing);
      expect(find.byType(EcranHeureDoree), findsOneWidget);
      expect(service.courant.value, forges);
    });

    testWidgets('hors ligne : message', (tester) async {
      final service = ServiceLieu(
        villes: sansVilles,
        chercher: (_) async => (etat: EtatRecherche.horsLigne, lieux: <Lieu>[]),
      );
      await ouvrir(tester, service: service);
      await tester.tap(find.text('Gournay-en-Bray'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Forges');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(
        find.text(
          messageRecherche(textes, (etat: EtatRecherche.horsLigne, lieux: []))!,
        ),
        findsOneWidget,
      );
    });

    testWidgets('position refusée définitivement : réglages', (tester) async {
      final service = ServiceLieu(
        localiser: () async =>
            (etat: EtatPosition.refuseeDefinitivement, lieu: null),
      );
      await ouvrir(tester, service: service);
      await tester.tap(find.text('Gournay-en-Bray'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Utiliser la position du téléphone'));
      await tester.pumpAndSettle();
      expect(
        find.text(messagePosition(textes, EtatPosition.refuseeDefinitivement)!),
        findsOneWidget,
      );
      expect(find.text('Ouvrir les réglages'), findsOneWidget);
    });

    testWidgets('version web : position refusée, pas de bouton vers les '
        'réglages ; position obtenue : « Ma position »', (tester) async {
      SharedPreferences.setMockInitialValues({});
      ResultatPosition reponse = (
        etat: EtatPosition.refuseeDefinitivement,
        lieu: null,
      );
      final service = ServiceLieu(localiser: () async => reponse);
      await tester.pumpWidget(
        AppliTest(
          theme: themes['jour'],
          home: EcranHeureDoree(
            service: service,
            horloge: matin,
            lectures: ({required latitude, required longitude}) =>
                sansBoussole(),
            web: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gournay-en-Bray'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Utiliser ma position'));
      await tester.pumpAndSettle();
      expect(find.textContaining('refusé pour ce site'), findsOneWidget);
      expect(find.text('Ouvrir les réglages'), findsNothing);

      reponse = (etat: EtatPosition.obtenue, lieu: Lieu.position(49.5, 1.7));
      await tester.tap(find.text('Utiliser ma position'));
      await tester.pumpAndSettle();
      expect(find.text('Choisir le lieu'), findsNothing);
      expect(find.text('Ma position'), findsOneWidget);
      expect(find.textContaining('téléphone'), findsNothing);
    });

    testWidgets('position obtenue : lieu choisi', (tester) async {
      final service = ServiceLieu(
        localiser: () async =>
            (etat: EtatPosition.obtenue, lieu: Lieu.position(49.5, 1.7)),
      );
      await ouvrir(tester, service: service);
      await tester.tap(find.text('Gournay-en-Bray'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Utiliser la position du téléphone'));
      await tester.pumpAndSettle();
      expect(find.text('Choisir le lieu'), findsNothing);
      expect(service.courant.value.estPosition, isTrue);
      // La position ne s'enregistre pas : pas d'étoile.
      expect(find.byTooltip('Enregistrer ce lieu'), findsNothing);
    });

    testWidgets('enregistrer, retrouver puis retirer un lieu', (tester) async {
      final service = await ouvrir(tester);
      await tester.tap(find.byTooltip('Enregistrer ce lieu'));
      await tester.pumpAndSettle();
      expect(service.estEnregistre(lieuParDefaut), isTrue);
      expect(find.byTooltip('Retirer des lieux enregistrés'), findsOneWidget);

      await tester.tap(find.text('Gournay-en-Bray'));
      await tester.pumpAndSettle();
      expect(find.text('Lieux enregistrés'), findsOneWidget);
      await tester.tap(find.byTooltip('Retirer Gournay-en-Bray'));
      await tester.pumpAndSettle();
      expect(find.text('Lieux enregistrés'), findsNothing);
      expect(service.estEnregistre(lieuParDefaut), isFalse);
    });
  });

  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    testWidgets('petit écran, texte ×2 : pas de débordement ($nom)', (
      tester,
    ) async {
      await ouvrir(
        tester,
        theme: theme,
        petit: true,
        echelle: 2,
        lectures: () =>
            Stream.value(const LectureBoussole(disponible: true, cap: 200)),
      );
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('Boussole'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('aucun TextPainter laissé sans dispose() (frise, boussole)', (
    tester,
  ) async {
    final vivants = suivreTextPainters();
    await ouvrir(tester);
    await tester.pumpWidget(const SizedBox());
    expect(vivants, isEmpty);
  });

  // Polices de l'appli chargées : derniers tests du fichier.
  testWidgets('360 dp : chaque créneau sur une ligne, durée à côté du nom '
      '(décision 25)', (tester) async {
    await chargerPolices(tester);
    await ouvrir(tester, taille: const Size(360, 3000));
    final cr = creneaux(
      DateTime(2026, 6, 21),
      lieuParDefaut.latitude,
      lieuParDefaut.longitude,
      decalageLieu: DateTime(2026, 6, 21, 12).timeZoneOffset,
    );
    for (final creneau in [
      cr.heureBleueMatin!,
      cr.heureDoreeMatin!,
      cr.heureDoreeSoir!,
      cr.heureBleueSoir!,
    ]) {
      final heures = libelleCreneau(
        textes,
        creneau.debut.toLocal(),
        creneau.fin.toLocal(),
      );
      final texte = tester.renderObject<RenderParagraph>(find.text(heures));
      final lignes = texte
          .getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: heures.length),
          )
          .map((b) => b.top)
          .toSet();
      expect(lignes, hasLength(1), reason: heures);
    }
    final duree = libelleDuree(
      textes,
      Duration(minutes: cr.heureDoreeSoir!.dureeMinutes),
    );
    expect(find.text('Heure dorée · $duree'), findsWidgets);
    // La durée n'est plus seule au bout de la ligne.
    expect(find.text(duree), findsNothing);
  });

  testWidgets('calendrier à 360 dp, texte du téléphone ×2 : aucun jour '
      'coupé', (tester) async {
    await chargerPolices(tester);
    // Le calendrier s'ouvre au-dessus de l'écran : il suit le texte du
    // téléphone, pas le `MediaQuery` posé par `ouvrir`.
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await ouvrir(
      tester,
      taille: const Size(360, 780),
      echelle: 2,
      horloge: () => DateTime(2026, 12, 21, 10),
    );
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('décembre 2026'), findsOneWidget);
    for (var jour = 1; jour <= 31; jour++) {
      final trouve = find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.text('$jour'),
      );
      final texte = tester.renderObject<RenderParagraph>(trouve);
      final boites = texte.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: '$jour'.length),
      );
      // Une seule ligne (« 25 » ne passe pas en « 2 » sur « 5 »), entière
      // dans son paragraphe, lui-même dans la grille.
      expect(boites.map((b) => b.top).toSet(), hasLength(1), reason: '$jour');
      expect(
        boites.map((b) => b.bottom).reduce(max),
        lessThanOrEqualTo(texte.size.height),
        reason: '$jour',
      );
      final grille = tester.getRect(
        find.ancestor(of: trouve, matching: find.byType(GridView)),
      );
      final r = tester.getRect(trouve);
      expect(
        r.top >= grille.top && r.bottom <= grille.bottom,
        isTrue,
        reason: '$jour : $r hors de $grille',
      );
    }
  });
}
