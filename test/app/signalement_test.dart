import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/app/courriel_io.dart';
import 'package:phanelie/app/ecran_a_propos.dart';
import 'package:phanelie/app/ecran_accueil.dart';
import 'package:phanelie/app/ecran_confidentialite.dart';
import 'package:phanelie/app/langue_appli.dart';
import 'package:phanelie/app/navigation.dart';
import 'package:phanelie/app/preferences_appli.dart';
import 'package:phanelie/app/signalement.dart';
import 'package:phanelie/app/textes_accueil.dart';
import 'package:phanelie/calcul/fiches.dart';
import 'package:phanelie/calcul/identifiants.dart';
import 'package:phanelie/calcul/parcours.dart';
import 'package:phanelie/commun/cles_preferences.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/fiches/donnees_fiches.dart';
import 'package:phanelie/fiches/ecran_fiche_sujet.dart';
import 'package:phanelie/langues/etat_langue.dart';
import 'package:phanelie/langues/genere/textes.dart';
import 'package:phanelie/langues/langues_proposees.dart';
import 'package:phanelie/langues/textes_calcul.dart';
import 'package:phanelie/outils/parcours/donnees_parcours.dart';
import 'package:phanelie/outils/parcours/ecran_etape_parcours.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../commun/aide_widgets.dart';
import '../commun/ecrans.dart';
import '../langues/langue_fictive.dart';

void main() {
  final fictif = TextesFictifs('de');
  late final List<FicheSujet> fiches;
  late final List<EtapeParcours> etapes;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    servirDonneesFictives(code: 'de');
    await chargerDonnees();
    fiches = await chargerFiches(Langue.de);
    etapes = await chargerEtapes(Langue.de);
  });
  setUp(reinitialiser);

  Future<void> afficher(
    WidgetTester tester,
    Widget ecran, {
    Langue langue = Langue.de,
  }) async {
    tester.view
      ..physicalSize = const Size(400, 9000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: themes['jour'],
        locale: localeDe(langue),
        supportedLocales: [localeDe(Langue.fr), localeDe(Langue.de)],
        localizationsDelegates: traductionsFrancaisEtFictif,
        home: ecran,
      ),
    );
    await stabiliser(tester);
  }

  final lien = find.widgetWithText(TextButton, fictif.signalerErreur);

  group('état d’une langue', () {
    test('chaque langue dit le sien ; le français est l’origine', () {
      for (final l in languesTraduites) {
        final t = lookupTextes(localeDe(l));
        expect(
          EtatLangue.values.map((e) => e.code),
          contains(t.langueEtat),
          reason: l.name,
        );
        expect(t.etat == EtatLangue.origine, l == Langue.fr, reason: l.name);
      }
    });
  });

  group('message', () {
    test('objet reconnaissable, langue, écran et version', () {
      expect(objetSignalement(fictif), 'Phanélie – traduction – DE');
      expect(
        messageSignalement(textes, ecran: 'Exposition', web: true),
        'Langue\u00a0: Français\nÉcran\u00a0: Exposition\n'
        'Version\u00a0: $versionAppli (web)\n\n'
        'Texte à corriger\u00a0:\n\nCe que vous proposez\u00a0:\n',
      );
    });

    test('adresse mailto : relue à l’identique, sans « + »', () {
      const message = 'Été & hiver + 1 ?\nf/8 = 100 %';
      final adresse = adresseCourriel(objet: 'A – B', message: message);
      expect(adresse, startsWith('mailto:$adresseContact?subject='));
      expect(adresse, isNot(contains('+')));
      final lue = Uri.parse(adresse);
      expect(lue.path, adresseContact);
      expect(lue.queryParameters['subject'], 'A – B');
      expect(lue.queryParameters['body'], message.replaceAll('\n', '\r\n'));
    });
  });

  group('présent en bas de chaque écran traduit, absent en français :', () {
    for (final o in OutilId.values) {
      if (o == OutilId.priseDeVue) continue;
      testWidgets(o.name, (tester) async {
        await afficher(tester, ecranOutil(o)!);
        expect(lien, findsOneWidget);
        await tester.tap(lien);
        await tester.pumpAndSettle();
        final fenetre = tester.widget<FenetreSignalement>(
          find.byType(FenetreSignalement),
        );
        expect(fenetre.ecran, nomOutil(fictif, o));
        await tester.pumpWidget(const SizedBox());

        await afficher(tester, ecranOutil(o)!, langue: Langue.fr);
        expect(find.text(textes.signalerErreur), findsNothing);
      });
    }

    testWidgets('prise de vue, sans appareil photo ou sans autorisation', (
      tester,
    ) async {
      final tous = ecrans(
        const [],
        const DonneesParcours(etapes: [], fiches: []),
      );
      for (final MapEntry(key: nom, value: ecran) in tous.entries) {
        if (nom != 'outil-priseDeVue-refusee' &&
            nom != 'outil-priseDeVue-aucuneCamera') {
          continue;
        }
        await afficher(
          tester,
          EcranSignalable(nom: (_) => 'x', child: ecran()),
        );
        expect(lien, findsOneWidget, reason: nom);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('fiches', (tester) async {
      for (final f in fiches) {
        await afficher(tester, EcranFicheSujet(fiche: f, fiches: fiches));
        expect(lien, findsOneWidget, reason: f.id.name);
        expect(
          tester.widget<LienSignalement>(find.byType(LienSignalement)).ecran,
          f.titre,
        );
      }
    });

    testWidgets('étapes', (tester) async {
      for (final e in etapes) {
        await afficher(
          tester,
          EcranEtapeParcours(
            key: ValueKey(e.id),
            donnees: DonneesParcours(etapes: etapes, fiches: fiches),
            etape: e,
          ),
        );
        await tester.tap(lien);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<FenetreSignalement>(find.byType(FenetreSignalement))
              .ecran,
          contains(e.titre),
        );
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  group('fenêtre', () {
    testWidgets('Android : application d’e-mail, sinon le dire', (
      tester,
    ) async {
      final adresses = <String>[];
      var application = true;
      final messager = tester.binding.defaultBinaryMessenger;
      messager.setMockMethodCallHandler(canalCourriel, (appel) async {
        if (!application) throw PlatformException(code: 'AUCUNE_APPLICATION');
        adresses.add((appel.arguments as Map)['adresse'] as String);
        return null;
      });
      addTearDown(() => messager.setMockMethodCallHandler(canalCourriel, null));
      await afficher(tester, const FenetreSignalement(ecran: 'X', web: false));
      final message = messageSignalement(fictif, ecran: 'X', web: false);
      expect(find.text(message), findsOneWidget, reason: 'tout est montré');
      expect(find.text(adresseContact), findsOneWidget);

      await tester.tap(find.text(fictif.signalerEcrire));
      await tester.pumpAndSettle();
      expect(adresses, [
        adresseCourriel(objet: objetSignalement(fictif), message: message),
      ]);
      expect(find.text(fictif.signalerSansApplication), findsNothing);

      application = false;
      await tester.tap(find.text(fictif.signalerEcrire));
      await tester.pumpAndSettle();
      expect(find.text(fictif.signalerSansApplication), findsOneWidget);
    });

    testWidgets('« Copier le message »', (tester) async {
      String? copie;
      final messager = tester.binding.defaultBinaryMessenger;
      messager.setMockMethodCallHandler(SystemChannels.platform, (a) async {
        if (a.method == 'Clipboard.setData') {
          copie = (a.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messager.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await afficher(tester, const FenetreSignalement(ecran: 'X', web: true));
      await tester.tap(find.text(fictif.signalerCopier));
      await tester.pumpAndSettle();
      expect(copie, messageSignalement(fictif, ecran: 'X', web: true));
      expect(find.text(fictif.signalerCopie), findsOneWidget);
    });
  });

  group('« Traduction à relire »', () {
    final mention = find.text(fictif.traductionARelire);

    testWidgets('accueil : fermée, elle ne revient pas', (tester) async {
      await afficher(tester, const EcranAccueil());
      expect(mention, findsOneWidget);
      await tester.tap(find.byTooltip(fictif.fermer));
      await tester.pumpAndSettle();
      expect(mention, findsNothing);
      expect(lien, findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList(ClesPreferences.langueMentionsFermees), [
        'de',
      ]);

      await tester.pumpWidget(const SizedBox());
      PreferencesAppli.instance.reinitialiser();
      await PreferencesAppli.instance.charger();
      await afficher(tester, const EcranAccueil());
      expect(mention, findsNothing);
    });

    testWidgets('« À propos » : toujours là', (tester) async {
      LangueAppli.instance
        ..langues = const [Langue.fr, Langue.de]
        ..lireTextes = (l) => l == Langue.de ? fictif : textes;
      await PreferencesAppli.instance.fermerMention(Langue.de);
      await afficher(tester, const EcranAPropos());
      expect(mention, findsOneWidget);
      expect(lien, findsOneWidget);
      expect(find.byTooltip(fictif.fermer), findsNothing);
    });

    testWidgets('jamais en français', (tester) async {
      for (final e in const [EcranAccueil(), EcranAPropos()]) {
        await afficher(tester, e, langue: Langue.fr);
        expect(find.text(textes.traductionARelire), findsNothing);
      }
    });
  });

  testWidgets('confidentialité : l’e-mail, dès qu’il y a une traduction', (
    tester,
  ) async {
    await afficher(tester, const EcranConfidentialite(), langue: Langue.fr);
    expect(
      find.text(textes.confidentialiteSignalement),
      languesTraduites.length > 1 ? findsOneWidget : findsNothing,
    );
    await tester.pumpWidget(const SizedBox());
    LangueAppli.instance.langues = const [Langue.fr, Langue.de];
    await afficher(tester, const EcranConfidentialite(), langue: Langue.fr);
    expect(find.text(textes.confidentialiteSignalement), findsOneWidget);
  });
}
