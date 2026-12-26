import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/app/appli.dart';
import 'package:phanelie/app/ecran_a_propos.dart';
import 'package:phanelie/app/langue_appli.dart';
import 'package:phanelie/app/licences.dart';
import 'package:phanelie/app/preferences_appli.dart';
import 'package:phanelie/calcul/fiches.dart';
import 'package:phanelie/calcul/parcours.dart';
import 'package:phanelie/commun/cles_preferences.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/fiches/donnees_fiches.dart';
import 'package:phanelie/fiches/ecran_fiche_sujet.dart';
import 'package:phanelie/fiches/ecran_liste_fiches.dart';
import 'package:phanelie/langues/genere/textes.dart';
import 'package:phanelie/langues/langues_proposees.dart';
import 'package:phanelie/natif/canal_langue.dart';
import 'package:phanelie/outils/parcours/donnees_parcours.dart';
import 'package:phanelie/outils/parcours/ecran_parcours.dart';
import 'package:phanelie/outils/parcours/vue_quiz.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../commun/aide_widgets.dart';
import '../commun/ecrans.dart';
import '../langues/defauts_affichage.dart';
import '../langues/langue_fictive.dart';

/// Deux langues : le français, et l'allemand tenu par la langue fictive.
void deuxLangues() => LangueAppli.instance
  ..langues = const [Langue.fr, Langue.de]
  ..lireTextes = (l) =>
      l == Langue.de ? TextesFictifs('de') : lookupTextes(localeDe(l));

void main() {
  final langue = LangueAppli.instance;

  late final List<FicheSujet> fiches;
  late final EtapeParcours etape;

  /// Téléphone avant Android 13, ou navigateur : sans réponse simulée, le
  /// canal ne répondrait jamais dans le temps des tests.
  void sansReglageAndroid() => TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .setMockMethodCallHandler(
        canalLangue,
        (_) => throw MissingPluginException(),
      );

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    servirDonneesFictives(code: 'de');
    await chargerDonnees();
    // Lues ici : dans un test d'écran, ces lectures n'aboutiraient pas.
    await Future.wait([chargerFiches(Langue.de), chargerEtapes(Langue.de)]);
    fiches = await chargerFiches(Langue.fr);
    etape = (await chargerEtapes(Langue.fr)).first;
  });
  setUp(() {
    reinitialiser();
    sansReglageAndroid();
    SharedPreferences.setMockInitialValues({
      ClesPreferences.accueilPremierLancementFait: true,
    });
  });

  /// Langues du téléphone.
  void telephone(WidgetTester tester, List<String> codes) {
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    tester.platformDispatcher.localesTestValue = [
      for (final c in codes) Locale(c),
    ];
  }

  void grandEcran(WidgetTester tester) {
    tester.view
      ..physicalSize = const Size(400, 8000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> lancer(WidgetTester tester) async {
    grandEcran(tester);
    await tester.pumpWidget(
      const AppliPhanelie(traductions: traductionsFrancaisEtFictif),
    );
    await tester.pumpAndSettle();
  }

  String langueAffichee(WidgetTester tester) =>
      Localizations.localeOf(tester.element(find.byType(Scaffold).last))
          .languageCode;

  final allemand = find.text(TextesFictifs('de').langueNom, findRichText: true);

  Future<void> choisirAllemand(WidgetTester tester) async {
    await tester.tap(find.byTooltip(textes.aProposTitre));
    await tester.pumpAndSettle();
    await tester.tap(allemand);
    await tester.pumpAndSettle();
  }

  testWidgets('une seule langue : français partout, réglage masqué', (
    tester,
  ) async {
    if (languesTraduites.length > 1) return;
    telephone(tester, ['de']);
    await lancer(tester);
    expect(langueAffichee(tester), 'fr');
    await tester.tap(find.byTooltip(textes.aProposTitre));
    await tester.pumpAndSettle();
    expect(find.text(textes.aProposTheme), findsOneWidget);
    expect(find.text(textes.aProposLangue), findsNothing);
  });

  testWidgets('langue du téléphone, y compris s’il en change', (tester) async {
    deuxLangues();
    telephone(tester, ['it', 'de']);
    await lancer(tester);
    expect(langueAffichee(tester), 'de');
    telephone(tester, ['fr']);
    await tester.pumpAndSettle();
    expect(langueAffichee(tester), 'fr');
  });

  testWidgets('choix dans « À propos » : immédiat, et gardé', (tester) async {
    deuxLangues();
    telephone(tester, ['fr']);
    await lancer(tester);
    await choisirAllemand(tester);

    expect(langueAffichee(tester), 'de');
    expect(find.text(textes.aProposTheme), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(ClesPreferences.langueChoix), 'de');

    // Relancée, l'appli s'en souvient.
    await tester.pumpWidget(const SizedBox());
    PreferencesAppli.instance.reinitialiser();
    langue.reinitialiser();
    deuxLangues();
    await lancer(tester);
    expect(langueAffichee(tester), 'de');

    // « Comme le téléphone » : le choix est oublié.
    await langue.choisir(null);
    await tester.pumpAndSettle();
    expect(langueAffichee(tester), 'fr');
    expect(prefs.getString(ClesPreferences.langueChoix), isNull);
  });

  testWidgets('Android 13 : le téléphone garde le choix', (tester) async {
    deuxLangues();
    telephone(tester, ['fr']);
    var code = 'de';
    final messager = tester.binding.defaultBinaryMessenger;
    messager.setMockMethodCallHandler(canalLangue, (appel) async {
      if (appel.method == 'lire') return code;
      code = (appel.arguments as Map)['code'] as String;
      return null;
    });
    addTearDown(sansReglageAndroid);
    await lancer(tester);
    expect(langueAffichee(tester), 'de', reason: 'réglage du téléphone');

    await langue.choisir(Langue.fr);
    await tester.pumpAndSettle();
    expect(code, 'fr');
    expect(langueAffichee(tester), 'fr');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(ClesPreferences.langueChoix), isNull);

    // Changée dans les réglages du téléphone, l'appli ouverte.
    code = 'de';
    telephone(tester, ['de', 'fr']);
    await tester.pumpAndSettle();
    expect(langueAffichee(tester), 'de');
    expect(langue.choix, Langue.de);
  });

  testWidgets('« À propos » : libellés du téléphone et du navigateur', (
    tester,
  ) async {
    deuxLangues();
    grandEcran(tester);
    for (final web in [false, true]) {
      await tester.pumpWidget(
        AppliTest(
          theme: themes['jour'],
          home: EcranAPropos(web: web),
        ),
      );
      expect(allemand, findsOneWidget);
      expect(
        find.text(textes.langueNavigateur, findRichText: true),
        web ? findsOneWidget : findsNothing,
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('fiche ouverte : traduite sur place', (tester) async {
    deuxLangues();
    telephone(tester, ['fr']);
    await lancer(tester);
    ouvrirFiche(tester.element(find.byType(Scaffold)), fiches[1], fiches);
    await stabiliser(tester);
    expect(find.text(fiches[1].titre), findsWidgets);

    await langue.choisir(Langue.de);
    await stabiliser(tester);
    final ecran = tester.widget<EcranFicheSujet>(find.byType(EcranFicheSujet));
    expect(ecran.fiche.id, fiches[1].id);
    expect(ecran.fiche.titre, fictif(fiches[1].titre));
    expect(find.text(fiches[1].titre), findsNothing);
  });

  testWidgets('étape ouverte : traduite, réponses du quiz gardées', (
    tester,
  ) async {
    deuxLangues();
    telephone(tester, ['fr']);
    await lancer(tester);
    Navigator.of(tester.element(find.byType(Scaffold))).push(
      MaterialPageRoute<void>(builder: (_) => EcranParcours(alea: Random(1))),
    );
    await stabiliser(tester);
    await tester.tap(find.text(textes.parcChoixReflex));
    await stabiliser(tester);
    await tester.tap(find.text(etape.titre));
    await stabiliser(tester);
    final q = etape.quiz.first;
    await tester.tap(find.text(q.choix[q.bonneReponse]));
    await stabiliser(tester);
    expect(find.text(q.explication), findsOneWidget);

    await langue.choisir(Langue.de);
    await stabiliser(tester);
    expect(find.text(q.explication), findsNothing);
    expect(find.text(fictif(q.explication)), findsOneWidget);
    expect(find.byType(VueQuiz), findsOneWidget);
  });

  testWidgets('crédits de la page « Licences » dans la langue affichée', (
    tester,
  ) async {
    deuxLangues();
    await langue.choisir(Langue.de);
    LicenseRegistry.reset();
    addTearDown(LicenseRegistry.reset);
    declarerLicencesPhotos();
    final licences = await tester.runAsync(LicenseRegistry.licenses.toList);
    expect(licences!.single.packages, [TextesFictifs('de').creditsTitre]);
  });

  group('aucun texte ne reste dans l’ancienne langue :', () {
    // Les écrans qui reçoivent des données déjà lues sont essayés plus haut.
    final recues = RegExp(r'^(fiche|parcours|licences)');
    for (final MapEntry(key: nom, value: ecran) in ecrans(
      const [],
      const DonneesParcours(etapes: [], fiches: []),
    ).entries) {
      if (recues.hasMatch(nom)) continue;
      testWidgets(nom, (tester) async {
        final semantique = tester.ensureSemantics();
        grandEcran(tester);
        final page = GlobalKey();
        Widget appli(Langue l) => MaterialApp(
          theme: themes['jour'],
          locale: localeDe(l),
          supportedLocales: [localeDe(Langue.fr), localeDe(Langue.de)],
          localizationsDelegates: traductionsFrancaisEtFictif,
          home: KeyedSubtree(key: page, child: ecran()),
        );
        await tester.pumpWidget(appli(Langue.fr));
        await stabiliser(tester);
        await tester.pumpWidget(appli(Langue.de));
        await stabiliser(tester);
        expect(
          textesSansRepere(tester).where((t) => !sansRepereAdmis(t)),
          isEmpty,
        );
        semantique.dispose();
      });
    }
  });

  test('Android : langues déclarées dès qu’il y en a plusieurs', () {
    final manifeste = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    final declare = manifeste.contains('android:localeConfig="@xml/langues"');
    expect(declare, languesTraduites.length > 1);
    if (!declare) return;
    final liste = File('android/app/src/main/res/xml/langues.xml')
        .readAsStringSync();
    expect([
      for (final m in RegExp('android:name="(.*?)"').allMatches(liste)) m[1],
    ], unorderedEquals([for (final l in languesTraduites) l.name]));
  });
}
