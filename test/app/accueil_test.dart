import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/app/appli.dart';
import 'package:phanelie/app/ecran_a_propos.dart';
import 'package:phanelie/app/ecran_accueil.dart';
import 'package:phanelie/app/ecran_confidentialite.dart';
import 'package:phanelie/app/ecran_demarrage.dart';
import 'package:phanelie/app/preferences_appli.dart';
import 'package:phanelie/app/textes_accueil.dart';
import 'package:phanelie/calcul/identifiants.dart';
import 'package:phanelie/commun/carte_outil.dart';
import 'package:phanelie/commun/cles_preferences.dart';
import 'package:phanelie/langues/textes_calcul.dart';
import 'package:phanelie/outils/exposition/ecran_exposition.dart';
import 'package:phanelie/outils/parcours/depot_progression.dart';
import 'package:phanelie/outils/parcours/donnees_parcours.dart';
import 'package:phanelie/outils/parcours/ecran_parcours.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../commun/aide_widgets.dart';

Future<void> lancer(
  WidgetTester tester, {
  Map<String, Object> prefs = const {},
  Size taille = const Size(800, 3000),
  double echelle = 1,
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  tester.view
    ..physicalSize = taille
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = echelle;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  // Les données du parcours (carte) se lisent hors du temps simulé.
  await tester.runAsync(() async {
    await tester.pumpWidget(const AppliPhanelie());
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  await tester.pumpAndSettle();
}

/// Laisse les tâches réelles (préférences) se faire hors du temps simulé.
Future<void> attendre(WidgetTester tester) async {
  // Plusieurs tours : la préférence s'enregistre avant que la page s'ouvre.
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

const dejaVu = {ClesPreferences.accueilPremierLancementFait: true};

void main() {
  // Données lues une fois, en temps réel : un chargement lancé dans le temps
  // simulé d'un test ne se terminerait pas et resterait en cache.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await chargerDonneesParcours(Langue.fr);
  });

  setUp(() {
    telephoneEnFrancais();
    PreferencesAppli.instance.reinitialiser();
    DepotProgression.instance.reinitialiser();
  });

  group('Premier lancement', () {
    testWidgets('les deux portes, puis « J’explore » mène à l’accueil', (
      tester,
    ) async {
      await lancer(tester);
      expect(find.byType(EcranPortes), findsOneWidget);
      await tester.tap(find.text(textes.portesExplorer));
      await attendre(tester);
      expect(find.byType(EcranAccueil), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(ClesPreferences.accueilPremierLancementFait), true);
    });

    testWidgets('« Je débute » ouvre le parcours, l’accueil dessous', (
      tester,
    ) async {
      await lancer(tester);
      await tester.tap(find.text(textes.portesDebuter));
      await attendre(tester);
      expect(find.byType(EcranParcours), findsOneWidget);
      // Bouton retour de Flutter, en français (pageBack cherche « Back »).
      await tester.tap(find.byTooltip('Retour'));
      await attendre(tester);
      expect(find.byType(EcranAccueil), findsOneWidget);
    });

    testWidgets('titres des portes en graisse 600 (axe wght)', (tester) async {
      await lancer(tester);
      for (final titre in [textes.portesDebuter, textes.portesExplorer]) {
        final style = tester.widget<Text>(find.text(titre)).style!;
        expect(
          style.fontVariations!.map((v) => (v.axis, v.value)),
          contains(('wght', 600.0)),
          reason: titre,
        );
      }
    });

    testWidgets('préférences illisibles : les deux portes, sans attente', (
      tester,
    ) async {
      PreferencesAppli.instance.lirePreferences = () =>
          Future.error(Exception('stockage illisible'));
      await lancer(tester, prefs: dejaVu);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(EcranPortes), findsOneWidget);
    });

    testWidgets('ensuite, l’accueil directement', (tester) async {
      await lancer(tester, prefs: dejaVu);
      expect(find.byType(EcranPortes), findsNothing);
      expect(find.byType(EcranAccueil), findsOneWidget);
    });
  });

  group('Accueil', () {
    for (final MapEntry(key: nom, value: theme) in themes.entries) {
      testWidgets('thème $nom : rubriques et cartes dans l’ordre', (
        tester,
      ) async {
        await lancer(
          tester,
          prefs: {...dejaVu, ClesPreferences.themeChoix: nom},
        );
        expect(
          Theme.of(tester.element(find.byType(EcranAccueil))).brightness,
          theme.brightness,
        );
        for (final r in RubriqueId.values) {
          expect(find.text(nomRubrique(textes, r)), findsOneWidget);
        }
        final cartes = tester
            .widgetList<CarteOutil>(find.byType(CarteOutil))
            .map((c) => c.titre)
            .toList();
        expect(cartes, [
          for (final r in RubriqueId.values) ...[
            if (r == RubriqueId.parSujet) textes.fichesTitre,
            for (final o in outils.where((o) => o.rubrique == r))
              nomOutil(textes, o.id),
          ],
        ]);
        expect(
          tester
              .widgetList<CarteOutil>(find.byType(CarteOutil))
              .where((c) => c.bientot),
          isEmpty,
        );
        expect(find.text('Premiers pas'), findsOneWidget);
      });
    }

    testWidgets('une carte ouvre son outil', (tester) async {
      await lancer(tester, prefs: dejaVu);
      await tester.tap(find.text(descriptionOutil(textes, OutilId.exposition)));
      await tester.pumpAndSettle();
      expect(find.byType(EcranExposition), findsOneWidget);
    });

    testWidgets('version web : la Prise de vue renvoie à l’appli Android, '
        'les autres cartes s’ouvrent', (tester) async {
      SharedPreferences.setMockInitialValues(dejaVu);
      tester.view
        ..physicalSize = const Size(800, 3000)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        AppliTest(theme: themes['jour'], home: const EcranAccueil(web: true)),
      );
      await tester.pumpAndSettle();
      for (final carte in tester.widgetList<CarteOutil>(
        find.byType(CarteOutil),
      )) {
        final reservee = carte.titre == 'Prise de vue';
        expect(carte.reserveAndroid, reservee, reason: carte.titre);
        expect(carte.bientot, reservee, reason: carte.titre);
      }
      expect(find.text('Dans l’appli Android'), findsOneWidget);
      expect(find.text('Bientôt'), findsNothing);
      await tester.tap(find.text('Prise de vue'));
      await tester.pumpAndSettle();
      expect(find.byType(EcranAccueil), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('une description par outil, espaces insécables', () {
      for (final o in OutilId.values) {
        final t = descriptionOutil(textes, o);
        expect(t, isNotEmpty);
        expect(RegExp(r' [:;?!]').hasMatch(t), isFalse, reason: t);
      }
    });
  });

  group('À propos', () {
    test('version identique à pubspec.yaml', () {
      final ligne = File('pubspec.yaml')
          .readAsLinesSync()
          .firstWhere((l) => l.startsWith('version:'));
      expect(ligne, startsWith('version: $versionAppli+'));
    });

    testWidgets('contact, thème mémorisé, confidentialité et licences', (
      tester,
    ) async {
      await lancer(tester, prefs: dejaVu);
      await tester.tap(find.byTooltip('À propos'));
      await tester.pumpAndSettle();
      expect(find.byType(EcranAPropos), findsOneWidget);
      expect(find.text(adresseContact), findsOneWidget);
      expect(find.text(textes.aProposAssociation), findsOneWidget);

      await tester.tap(find.text(libelleTheme(textes, ChoixTheme.nuit)));
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(ClesPreferences.themeChoix), 'nuit');
      expect(
        Theme.of(tester.element(find.byType(EcranAPropos))).brightness,
        Brightness.dark,
      );

      await tester.tap(find.text(textes.confidentialiteTitre));
      await tester.pumpAndSettle();
      expect(find.byType(EcranConfidentialite), findsOneWidget);
      await tester.tap(find.byTooltip('Retour'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Licences'));
      await tester.pumpAndSettle();
      expect(find.byType(LicensePage), findsOneWidget);
    });

    test('confidentialité : IGN, ML Kit, contact ; espaces insécables', () {
      final tout = [
        for (final (titre, ps) in sectionsConfidentialite(textes)) ...[
          titre,
          ...ps,
        ],
      ];
      final texte = tout.join(' ');
      expect(texte, contains('Géoplateforme de l’IGN'));
      expect(texte, contains('ML Kit'));
      expect(texte, contains(adresseContact));
      for (final t in tout) {
        expect(RegExp(r' [:;?!]').hasMatch(t), isFalse, reason: t);
      }
    });

    test(
      'confidentialité : statistiques de ML Kit désactivées, comme promis',
      () {
        final texte = [
          for (final (_, ps) in sectionsConfidentialite(textes)) ...ps,
        ].join(' ');
        expect(
          texte,
          contains('L’envoi de statistiques prévu par ML Kit est désactivé'),
        );
        // Le service d'envoi est retiré du manifeste : sans cette ligne, la
        // phrase ci-dessus serait fausse.
        expect(
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
          matches(RegExp(r'TransportBackendDiscovery"\s+tools:node="remove"')),
        );
      },
    );

    test('confidentialité : adresse IP, Internet non refusable', () {
      final texte = [
        for (final (titre, ps) in sectionsConfidentialite(textes)) ...[
          titre,
          ...ps,
        ],
      ].join(' ');
      expect(texte, contains('adresse IP'));
      expect(texte, isNot(contains('Chacune peut être refusée')));
    });

    test('version web : textes propres au navigateur, espaces insécables', () {
      expect(
        libelleTheme(textes, ChoixTheme.systeme, web: false),
        'Comme le téléphone',
      );
      expect(
        libelleTheme(textes, ChoixTheme.systeme, web: true),
        'Comme le système',
      );
      expect(versionAffichee(web: false), versionAppli);
      expect(versionAffichee(web: true), '$versionAppli (web)');

      final android = paragraphesAPropos(textes, web: false);
      final web = paragraphesAPropos(textes, web: true);
      expect(web, hasLength(3));
      expect(web.first, android.first);
      expect(web.last, android.last);
      expect(web[1], contains('l’appli Android y ajoute la Prise de vue'));

      final tout = [
        dateConfidentialite(textes, web: true),
        ...web,
        for (final (titre, ps) in sectionsConfidentialite(
          textes,
          web: true,
        )) ...[titre, ...ps],
      ];
      final texte = tout.join(' ');
      for (final attendu in [
        'Version du 1er janvier 2027',
        'aucun cookie',
        hebergeurWeb,
        domaineWeb,
        'Géoplateforme de l’IGN',
        'adresse IP',
        nomEditeur,
        adresseContact,
      ]) {
        expect(texte, contains(attendu));
      }
      for (final absent in ['téléphone', 'ML Kit', 'désinstallez']) {
        expect(texte, isNot(contains(absent)));
      }
      for (final t in tout) {
        expect(RegExp(r' [:;?!]').hasMatch(t), isFalse, reason: t);
      }
    });

    testWidgets('version web : À propos, puis sa politique', (tester) async {
      tester.view
        ..physicalSize = const Size(800, 3000)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        AppliTest(theme: themes['jour'], home: const EcranAPropos(web: true)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Version $versionAppli (web)'), findsOneWidget);
      expect(find.text('Comme le système'), findsOneWidget);
      expect(find.textContaining('téléphone'), findsNothing);
      await tester.tap(find.text(textes.confidentialiteTitre));
      await tester.pumpAndSettle();
      expect(find.text('Hébergement'), findsOneWidget);
      expect(find.textContaining('ML Kit'), findsNothing);
    });

    test('confidentialité : pas de sauvegarde automatique des données', () {
      // Sinon Android copie les préférences sur le Google Drive de
      // l'utilisateur, contrairement à ce que dit la politique.
      final manifeste = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(manifeste, contains('android:allowBackup="false"'));
      expect(manifeste, contains('android:fullBackupContent="false"'));
    });

    test('confidentialité : e-mails reçus, seulement avec le signalement', () {
      for (final web in [false, true]) {
        for (final signalement in [false, true]) {
          final texte = [
            for (final (_, ps) in sectionsConfidentialite(
              textes,
              web: web,
              signalement: signalement,
            ))
              ...ps,
          ].join(' ');
          expect(
            texte.contains(textes.confidentialiteConservationEmails),
            signalement,
            reason: 'web : $web',
          );
        }
      }
    });
  });

  group('Petit écran, texte ×2', () {
    for (final (nom, ecran) in [
      ('portes', EcranPortes(onDebuter: () {}, onExplorer: () {})),
      ('à propos', const EcranAPropos()),
      ('confidentialité', const EcranConfidentialite()),
      ('à propos (web)', const EcranAPropos(web: true)),
      ('confidentialité (web)', const EcranConfidentialite(web: true)),
    ]) {
      testWidgets('$nom : aucun débordement', (tester) async {
        SharedPreferences.setMockInitialValues({});
        petitEcran(tester);
        await tester.pumpWidget(enveloppeEcran(ecran));
        await tester.pumpAndSettle();
        // Titre en Fraunces 24 à ×2 : la barre grandit au lieu de le couper.
        if (find.byType(AppBar).evaluate().isNotEmpty) {
          expect(
            tester.getSize(find.byType(AppBar)).height,
            greaterThanOrEqualTo(60),
          );
        }
        for (var i = 0; i < 20; i++) {
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -300),
          );
          await tester.pump();
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('accueil : aucun débordement', (tester) async {
      await lancer(
        tester,
        prefs: dejaVu,
        taille: const Size(320, 640),
        echelle: 2,
      );
      // Titre en Fraunces 24 à ×2 : la barre grandit au lieu de le couper.
      expect(
        tester.getSize(find.byType(AppBar)).height,
        greaterThanOrEqualTo(60),
      );
      for (var i = 0; i < 40; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    });
  });
}

/// Écran complet, texte ×2.
Widget enveloppeEcran(Widget ecran) => AppliTest(
  theme: themes['jour'],
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(2)),
      child: ecran,
    ),
  ),
);
