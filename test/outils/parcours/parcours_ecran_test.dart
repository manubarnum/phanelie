import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/identifiants.dart';
import 'package:phanelie/calcul/parcours.dart';
import 'package:phanelie/commun/avant_apres.dart';
import 'package:phanelie/commun/cles_preferences.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/commun/vue_histogramme.dart';
import 'package:phanelie/outils/collimateurs/ecran_collimateurs.dart';
import 'package:phanelie/outils/developpement/photos_developpement.dart';
import 'package:phanelie/outils/exposition/ecran_exposition.dart';
import 'package:phanelie/outils/parcours/carte_reprendre_parcours.dart';
import 'package:phanelie/outils/parcours/depot_progression.dart';
import 'package:phanelie/outils/parcours/donnees_parcours.dart';
import 'package:phanelie/outils/parcours/ecran_bilan_parcours.dart';
import 'package:phanelie/outils/parcours/ecran_decouverte.dart';
import 'package:phanelie/outils/parcours/ecran_etape_parcours.dart';
import 'package:phanelie/outils/parcours/ecran_parcours.dart';
import 'package:phanelie/outils/parcours/textes_parcours.dart';
import 'package:phanelie/outils/profondeur_champ/ecran_profondeur_champ.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../commun/aide_widgets.dart';
import '../../commun/donnees_reelles.dart';

const ins = espaceInsecable;

final List<EtapeParcours> etapes = etapesReelles();

EtapeParcours etape(EtapeParcoursId id) => etapes.firstWhere((e) => e.id == id);

final donnees = DonneesParcours(etapes: etapes, fiches: fichesReelles());

DepotProgression get depot => DepotProgression.instance;

/// Progression où toutes les étapes sont faites.
ProgressionParcours toutFait(ProfilAppareil profil) {
  var p = ProgressionParcours(profil: profil);
  for (final e in etapes) {
    for (var i = 0; i < e.decouvrir.length; i++) {
      p = p.avecDecouverte(e.id, i);
    }
    p = p.avecQuiz(e.id);
  }
  return p;
}

Future<void> ouvrir(
  WidgetTester tester,
  Widget ecran, {
  ThemeData? theme,
  Size taille = const Size(800, 2400),
  double echelle = 1,
}) async {
  tester.view
    ..physicalSize = taille
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AppliTest(
      theme: theme ?? themes['jour'],
      // Taille du texte appliquée à toutes les routes, comme le réglage
      // système (écran d'étape et bilan sont poussés).
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(echelle)),
        child: child!,
      ),
      home: ecran,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> toucher(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Répond juste à toutes les questions du quiz affiché.
Future<void> repondreJuste(
  WidgetTester tester,
  EtapeParcours e,
  ProfilAppareil p,
) async {
  for (final q in e.quiz) {
    final texte = q.choixPour(p)[q.bonneReponsePour(p)];
    await toucher(tester, find.widgetWithText(OutlinedButton, texte).first);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    depot.reinitialiser();
  });

  group('Dépôt de la progression', () {
    test('survit à un redémarrage', () async {
      await depot.charger();
      final p = const ProgressionParcours(profil: ProfilAppareil.telephone)
          .avecQuiz(EtapeParcoursId.isoEtBruit);
      await depot.enregistrer(p);
      depot.reinitialiser(); // « redémarrage »
      await depot.charger();
      expect(depot.progression.value, p);
    });

    test('modifiée avant d’être lue : rien d’enregistré n’est perdu', () async {
      final p = const ProgressionParcours(profil: ProfilAppareil.telephone)
          .avecQuiz(EtapeParcoursId.isoEtBruit);
      await depot.enregistrer(p);
      depot.reinitialiser(); // « redémarrage », sans charger()
      await depot.modifier((x) => x.avecMission(EtapeParcoursId.modeManuel));
      expect(
        depot.progression.value,
        p.avecMission(EtapeParcoursId.modeManuel),
      );
      depot.reinitialiser();
      await depot.charger();
      expect(
        depot.progression.value,
        p.avecMission(EtapeParcoursId.modeManuel),
      );
    });

    test('JSON illisible : progression vide, sans exception', () async {
      SharedPreferences.setMockInitialValues({
        ClesPreferences.parcoursProgression: '{pas du json',
      });
      await depot.charger();
      expect(depot.progression.value, const ProgressionParcours());
    });
  });

  group('Découvertes en deux temps', () {
    test('étape 3 : deux sous-objectifs sur le même outil', () {
      final e = etape(EtapeParcoursId.ouvertureEtFlou);
      expect(sousObjectifs(e, 0), [0, 1]);
      expect(sousObjectifs(e, 1), [0, 1]);
      // Le second temps rouvre l'outil dans l'état du premier.
      expect(prereglageDecouverte(e, 1), same(e.decouvrir[0].prereglage));
    });

    test('étape 10 : deux cibles différentes, chacune seule', () {
      final e = etape(EtapeParcoursId.modeManuel);
      expect(sousObjectifs(e, 0), [0]);
      expect(sousObjectifs(e, 1), [1]);
      expect(prereglageDecouverte(e, 1), isNull);
    });
  });

  group('Brouillons de contenu', () {
    test('chaque étape a objectif, durée et « Comprendre »', () {
      for (final e in etapes) {
        expect(e.objectif, isNotEmpty, reason: e.id.name);
        expect(e.dureeMinutes, inInclusiveRange(10, 15), reason: e.id.name);
        expect(e.comprendre.length, inInclusiveRange(3, 5), reason: e.id.name);
      }
    });

    test('étape 1, question 2 : explication propre au téléphone', () {
      final q = etape(EtapeParcoursId.appareilEtModes).quiz[1];
      expect(q.explicationPour(ProfilAppareil.telephone), isNotEmpty);
    });

    test('espace insécable avant « : ; ? ! », aucun espace simple', () {
      for (final e in etapes) {
        for (final t in [
          e.objectif,
          ...e.comprendre,
          ?e.consigneTelephone,
          ?e.consigneTelephoneWeb,
          ?e.missionTelephone,
        ]) {
          expect(RegExp(r' [:;?!]').hasMatch(t), isFalse, reason: t);
        }
      }
    });
  });

  testWidgets('lecture en échec une fois : « Réessayer », puis le parcours', (
    tester,
  ) async {
    var lectures = 0;
    await ouvrir(
      tester,
      EcranParcours(
        lire: () => lectures++ == 0
            ? Future.error(const FormatException('JSON illisible'))
            : Future.value(donnees),
      ),
    );
    expect(find.text(textes.parcIllisible), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text(textes.parcIllisible), findsNothing);
    expect(find.text(textes.parcIntro), findsOneWidget);
    expect(lectures, 2);
  });

  testWidgets('lit les étapes et les fiches dans les assets', (tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(
        AppliTest(theme: themes['jour'], home: const EcranParcours()),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    expect(find.text(textes.parcQuestionProfil), findsOneWidget);
  });

  group('Écran du parcours', () {
    for (final MapEntry(key: nom, value: theme) in themes.entries) {
      testWidgets('thème $nom : choix du profil puis fil des 12 étapes', (
        tester,
      ) async {
        await ouvrir(tester, EcranParcours(donnees: donnees), theme: theme);
        expect(find.text(textes.parcQuestionProfil), findsOneWidget);
        await tester.tap(
          find.text(choixProfil(textes, ProfilAppareil.reflexOuHybride)),
        );
        await tester.pumpAndSettle();
        expect(depot.progression.value.profil, ProfilAppareil.reflexOuHybride);
        expect(find.text(avancement(textes, 0, 12)), findsOneWidget);
        expect(find.text('Commencer'), findsOneWidget);
        for (final n in NiveauParcours.values) {
          expect(find.text(titreNiveau(textes, n)), findsOneWidget);
        }
        expect(find.text('Suggérée'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('toute étape s’ouvre, même hors de l’ordre', (tester) async {
      await depot.enregistrer(
        const ProgressionParcours(profil: ProfilAppareil.reflexOuHybride),
      );
      await ouvrir(tester, EcranParcours(donnees: donnees));
      await toucher(tester, find.text(etape(EtapeParcoursId.modeManuel).titre));
      expect(
        find.text(repereEtape(textes, EtapeParcoursId.modeManuel)),
        findsOneWidget,
      );
    });

    testWidgets('« Recommencer » demande confirmation et garde le profil', (
      tester,
    ) async {
      await depot.enregistrer(toutFait(ProfilAppareil.telephone));
      await ouvrir(tester, EcranParcours(donnees: donnees));
      expect(find.text(avancement(textes, 12, 12)), findsOneWidget);
      await tester.tap(find.byTooltip('Recommencer le parcours'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(depot.progression.value.nombreFaites(etapes), 12);

      await tester.tap(find.byTooltip('Recommencer le parcours'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Recommencer'));
      await tester.pumpAndSettle();
      expect(depot.progression.value.nombreFaites(etapes), 0);
      expect(depot.progression.value.profil, ProfilAppareil.telephone);
    });

    testWidgets('12 étapes faites : bilan et fiches à explorer', (
      tester,
    ) async {
      await depot.enregistrer(toutFait(ProfilAppareil.reflexOuHybride));
      await ouvrir(tester, EcranParcours(donnees: donnees));
      expect(find.text(textes.parcAnnotationFaite), findsNWidgets(12));
      await tester.tap(find.text('Voir le bilan'));
      await tester.pumpAndSettle();
      expect(find.text('Étapes faites$ins: 12 sur 12'), findsOneWidget);
      expect(find.text('Missions faites$ins: 0 sur 12'), findsOneWidget);
      expect(find.text('Fiche Paysage'), findsOneWidget);
    });
  });

  group('Écran d’étape', () {
    testWidgets('étape 12, tout fait : « Voir le bilan » ; pas encore : '
        'aucun bouton', (tester) async {
      // Étapes lues une seconde fois : comparées par identifiant.
      final copie = etapesReelles();
      final ecran = EcranEtapeParcours(
        donnees: donnees,
        etape: copie.last,
        alea: Random(1),
      );
      await depot.enregistrer(
        const ProgressionParcours(profil: ProfilAppareil.reflexOuHybride),
      );
      await ouvrir(tester, ecran);
      expect(find.text('Étape suivante'), findsNothing);
      expect(find.text('Voir le bilan'), findsNothing);

      await depot.enregistrer(toutFait(ProfilAppareil.reflexOuHybride));
      await tester.pumpAndSettle();
      await toucher(tester, find.text('Voir le bilan'));
      expect(find.byType(EcranBilanParcours), findsOneWidget);
      expect(find.text('Étapes faites$ins: 12 sur 12'), findsOneWidget);
    });

    testWidgets('version web, profil téléphone : consigne de l’étape 10 '
        'adaptée, pas de note à l’étape 11', (tester) async {
      await depot.enregistrer(
        const ProgressionParcours(profil: ProfilAppareil.telephone),
      );
      final note = find.textContaining(
        textes.parcAvecTelephone,
        findRichText: true,
      );
      Future<void> afficher(EtapeParcoursId id, {required bool web}) => ouvrir(
        tester,
        EcranEtapeParcours(
          key: UniqueKey(),
          donnees: donnees,
          etape: etape(id),
          web: web,
        ),
      );
      final androidSeul = find.textContaining(
        'Prise de vue de l’appli Android',
        findRichText: true,
      );
      await afficher(EtapeParcoursId.modeManuel, web: false);
      expect(note, findsOneWidget);
      expect(androidSeul, findsNothing);
      await afficher(EtapeParcoursId.modeManuel, web: true);
      expect(androidSeul, findsOneWidget);
      await afficher(EtapeParcoursId.capteursEtFocales, web: false);
      expect(note, findsOneWidget);
      await afficher(EtapeParcoursId.capteursEtFocales, web: true);
      expect(note, findsNothing);
    });

    test('version web : les autres consignes ne changent pas', () {
      for (final e in etapes) {
        final propre =
            e.id == EtapeParcoursId.modeManuel ||
            e.id == EtapeParcoursId.capteursEtFocales;
        expect(
          e.consigneTelephonePour(web: true) == e.consigneTelephone,
          !propre,
          reason: e.id.name,
        );
        expect(e.consigneTelephonePour(web: false), e.consigneTelephone);
      }
    });

    testWidgets('étape 1 de bout en bout avec « J’ai fait »', (tester) async {
      await depot.enregistrer(
        const ProgressionParcours(profil: ProfilAppareil.reflexOuHybride),
      );
      await ouvrir(tester, EcranParcours(donnees: donnees, alea: Random(1)));
      await tester.tap(find.text('Commencer'));
      await tester.pumpAndSettle();
      final e = etape(EtapeParcoursId.appareilEtModes);
      expect(find.text(e.titre), findsOneWidget);
      expect(find.text(e.comprendre.first), findsOneWidget);

      await toucher(
        tester,
        find.widgetWithText(OutlinedButton, textes.parcJaiFait).first,
      );
      await repondreJuste(tester, e, ProfilAppareil.reflexOuHybride);
      expect(find.text(textes.parcQuizReussi), findsOneWidget);
      expect(depot.progression.value.estFaite(e), isTrue);
      expect(find.text(textes.parcEtapeFaite), findsOneWidget);

      // Mission facultative, déclarée à part.
      await toucher(
        tester,
        find.widgetWithText(OutlinedButton, textes.parcJaiFait),
      );
      expect(find.text(textes.parcMissionFaite), findsOneWidget);
      expect(depot.progression.value.missionsDeclarees, {e.id});

      // Enregistrée sur le téléphone.
      final prefs = await SharedPreferences.getInstance();
      final j = jsonDecode(
        prefs.getString(ClesPreferences.parcoursProgression)!,
      );
      expect(
        ProgressionParcours.depuisJson(j as Map<String, dynamic>),
        depot.progression.value,
      );
    });

    testWidgets('étape 7 : le lien ouvre l’outil sans rien valider ; sur le '
        'web aussi', (tester) async {
      await depot.enregistrer(
        const ProgressionParcours(profil: ProfilAppareil.reflexOuHybride),
      );
      final e = etape(EtapeParcoursId.prioriteVitesse);
      for (final web in [false, true]) {
        await ouvrir(
          tester,
          EcranEtapeParcours(
            key: UniqueKey(),
            donnees: donnees,
            etape: e,
            web: web,
          ),
        );
        await toucher(tester, find.text(e.liens.single.libelle));
        final outil = tester.widget<EcranCollimateurs>(
          find.byType(EcranCollimateurs),
        );
        expect(outil.prereglage, same(e.liens.single.prereglage));
        await tester.tap(find.byTooltip('Retour'));
        await tester.pumpAndSettle();
        expect(find.text(e.titre), findsOneWidget);
        expect(depot.progression.value.decouvertesReussies, isEmpty);
      }
    });

    testWidgets('dernière bonne réponse : le quiz et son explication restent '
        'affichés', (tester) async {
      await depot.enregistrer(
        const ProgressionParcours(profil: ProfilAppareil.reflexOuHybride),
      );
      await ouvrir(tester, EcranParcours(donnees: donnees));
      await tester.tap(find.text('Commencer'));
      await tester.pumpAndSettle();
      final e = etape(EtapeParcoursId.appareilEtModes);
      expect(e.quiz, hasLength(2));
      await repondreJuste(tester, e, ProfilAppareil.reflexOuHybride);
      expect(depot.progression.value.quizReussis, {e.id});
      expect(find.text(textes.parcReponseJuste), findsNWidgets(2));
      for (final q in e.quiz) {
        expect(
          find.text(q.explicationPour(ProfilAppareil.reflexOuHybride)),
          findsOneWidget,
        );
      }
    });

    testWidgets('quiz : mauvaise réponse, explication, puis réessai', (
      tester,
    ) async {
      await depot.enregistrer(
        const ProgressionParcours(profil: ProfilAppareil.reflexOuHybride),
      );
      await ouvrir(tester, EcranParcours(donnees: donnees));
      await tester.tap(find.text('Commencer'));
      await tester.pumpAndSettle();
      final q = etape(EtapeParcoursId.appareilEtModes).quiz.first;
      await toucher(tester, find.widgetWithText(OutlinedButton, q.choix[0]));
      expect(find.text(textes.parcReponseFausse), findsOneWidget);
      expect(find.text(q.explication), findsOneWidget);
      await toucher(
        tester,
        find.widgetWithText(OutlinedButton, q.choix[q.bonneReponse]),
      );
      expect(find.text(textes.parcReponseJuste), findsOneWidget);
      expect(find.text(textes.parcReponseFausse), findsNothing);
    });

    testWidgets('profil téléphone : question et mission adaptées', (
      tester,
    ) async {
      await depot.enregistrer(
        const ProgressionParcours(profil: ProfilAppareil.telephone),
      );
      await ouvrir(tester, EcranParcours(donnees: donnees));
      await tester.tap(find.text('Commencer'));
      await tester.pumpAndSettle();
      final e = etape(EtapeParcoursId.appareilEtModes);
      expect(find.text(e.quiz[1].enonceTelephone!), findsOneWidget);
      expect(find.text(e.missionTelephone!), findsOneWidget);
      expect(find.text(e.mission), findsNothing);
      await repondreJuste(tester, e, ProfilAppareil.telephone);
      expect(depot.progression.value.quizReussis, {e.id});
    });
  });

  // La photo du développement est lue une fois puis gardée : les deux tailles
  // de texte sont vérifiées dans le même test.
  testWidgets('Étape 12, 360 × 640, texte ×1 et ×1,3 : photo du '
      'développement d’au moins 240 dp de large au-dessus du bandeau', (
    tester,
  ) async {
    await depot.enregistrer(
      const ProgressionParcours(profil: ProfilAppareil.reflexOuHybride),
    );
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final e = etape(EtapeParcoursId.rawImageFinale);
    expect(e.decouvrir[1].outil, OutilId.developpement);
    for (final echelle in [1.0, 1.3]) {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        AppliTest(
          theme: themes['jour'],
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(echelle)),
            child: child!,
          ),
          home: EcranDecouverte(etape: e, index: 1),
        ),
      );
      // La photo est développée dans un isolate : attente en temps réel.
      // (L'avant / après des verticales, plus bas, ne compte pas.)
      final photo = find.byWidgetPredicate(
        (w) =>
            w is AvantApres &&
            w.description.startsWith(photoDeveloppement.description(textes)),
      );
      for (var i = 0; i < 300 && photo.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(photo, findsOneWidget, reason: 'texte ×$echelle');
      expect(
        tester.getSize(photo).width,
        greaterThanOrEqualTo(240),
        reason: 'texte ×$echelle',
      );
      // Peu de hauteur : l'histogramme défile avec les réglages.
      expect(
        find.descendant(
          of: find.byType(ListView),
          matching: find.byType(VueHistogramme, skipOffstage: false),
          skipOffstage: false,
        ),
        findsOneWidget,
        reason: 'texte ×$echelle',
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('étape 9 : le Défi se joue en 3 manches', (tester) async {
    await depot.enregistrer(
      const ProgressionParcours(profil: ProfilAppareil.reflexOuHybride),
    );
    final e = etape(EtapeParcoursId.couleurLumiere);
    final i = e.decouvrir.indexWhere((d) => d.outil == OutilId.balanceBlancs);
    await ouvrir(tester, EcranDecouverte(etape: e, index: i));
    expect(find.text('MANCHE 1 SUR 3'), findsOneWidget);
  });

  testWidgets('barre de gestes de 24 dp : aucun vide entre l’outil et le '
      'bandeau', (tester) async {
    tester.view.padding = const FakeViewPadding(bottom: 24);
    addTearDown(tester.view.resetPadding);
    await depot.enregistrer(
      const ProgressionParcours(profil: ProfilAppareil.reflexOuHybride),
    );
    final e = etape(EtapeParcoursId.vitesseEtMouvement);
    await ouvrir(
      tester,
      EcranDecouverte(etape: e, index: 0),
      taille: const Size(360, 780),
    );
    // L'outil ne garde aucune marge basse : elle est sous le bandeau.
    final outil = tester.element(find.byType(EcranExposition));
    expect(MediaQuery.paddingOf(outil).bottom, 0);
    final bandeau = tester.getRect(find.byType(BandeauConsigne));
    expect(bandeau.bottom, 780);
    expect(tester.getRect(find.byType(EcranExposition)).bottom, bandeau.top);
  });

  testWidgets('état de la consigne : région vivante, détection expliquée', (
    tester,
  ) async {
    final semantique = tester.ensureSemantics();
    await depot.enregistrer(
      const ProgressionParcours(profil: ProfilAppareil.reflexOuHybride),
    );
    final e = etape(EtapeParcoursId.vitesseEtMouvement);
    await ouvrir(tester, EcranDecouverte(etape: e, index: 0));
    final etat = find.text(
      '${textes.parcAFaire}. L’outil cochera cette consigne tout seul.',
    );
    expect(etat, findsNWidgets(2));
    expect(tester.getSemantics(etat.first), isSemantics(isLiveRegion: true));
    semantique.dispose();
  });

  group('Détection dans les outils', () {
    testWidgets('étape 10 : « Définir comme référence » ne coche rien ; '
        'ralentir de 2 IL ramène la jauge à 0', (tester) async {
      await depot.enregistrer(
        const ProgressionParcours(profil: ProfilAppareil.reflexOuHybride),
      );
      final e = etape(EtapeParcoursId.modeManuel);
      await ouvrir(tester, EcranDecouverte(etape: e, index: 0));
      await toucher(tester, find.text('Définir comme référence'));
      expect(depot.progression.value.decouvertesReussies[e.id], isNull);
      expect(find.text(textes.parcReussi), findsNothing);

      await ouvrir(tester, EcranDecouverte(etape: e, index: 0));
      for (var i = 0; i < 2; i++) {
        await toucher(tester, find.byTooltip('Plus de lumière$ins: Vitesse'));
      }
      expect(depot.progression.value.decouvertesReussies[e.id], {0});
    });

    testWidgets('étape 5 : l’ISO qui monte ramène 1/250 s, cochée à ISO 800', (
      tester,
    ) async {
      await depot.enregistrer(
        const ProgressionParcours(profil: ProfilAppareil.reflexOuHybride),
      );
      final e = etape(EtapeParcoursId.isoEtBruit);
      await ouvrir(tester, EcranDecouverte(etape: e, index: 0));
      final plusIso = find.byTooltip('Plus de lumière$ins: ISO');
      // Un cran d'ISO = 1 IL. Deux crans (ISO 400) : 1/125 s, pas encore.
      for (var i = 0; i < 2; i++) {
        await toucher(tester, plusIso);
      }
      expect(depot.progression.value.decouvertesReussies[e.id], isNull);
      expect(find.text(textes.parcReussi), findsNothing);
      // Trois crans (ISO 800) : 1/250 s.
      await toucher(tester, plusIso);
      expect(find.text('ISO${ins}800'), findsWidgets);
      expect(depot.progression.value.decouvertesReussies[e.id], {0});
      expect(find.text(textes.parcReussi), findsOneWidget);
    });

    testWidgets('étape 4 : figer à 1/1 000 se coche seul et le reste', (
      tester,
    ) async {
      await depot.enregistrer(
        const ProgressionParcours(profil: ProfilAppareil.reflexOuHybride),
      );
      final e = etape(EtapeParcoursId.vitesseEtMouvement);
      await ouvrir(tester, EcranDecouverte(etape: e, index: 0));
      expect(find.text(textes.parcReussi), findsNothing);
      final plusRapide = find.byTooltip('Moins de lumière$ins: Vitesse');
      for (var i = 0; i < 3; i++) {
        await toucher(tester, plusRapide);
      }
      expect(depot.progression.value.decouvertesReussies[e.id], {0});
      expect(find.text(textes.parcReussi), findsOneWidget);
      // Repartir vers 1/125 ne décoche pas.
      await toucher(tester, find.byTooltip('Plus de lumière$ins: Vitesse'));
      expect(depot.progression.value.decouvertesReussies[e.id], {0});
    });
  });

  testWidgets('étape 3 : l’outil transmet sa profondeur (1,85 m au départ)', (
    tester,
  ) async {
    final recus = <EtatOutil>[];
    final e = etape(EtapeParcoursId.ouvertureEtFlou);
    await ouvrir(
      tester,
      EcranProfondeurChamp(
        prereglage: e.decouvrir[0].prereglage,
        surEtat: recus.add,
      ),
    );
    expect(recus.last.profondeurChampM, closeTo(1.847, 0.005));
    for (final d in e.decouvrir) {
      expect(conditionRemplie(d.conditionDeReussite!, recus.last), isFalse);
    }
  });

  testWidgets('étape 3 : le mode macro ne valide pas « moins de 10 cm »', (
    tester,
  ) async {
    final recus = <EtatOutil>[];
    final e = etape(EtapeParcoursId.ouvertureEtFlou);
    await ouvrir(
      tester,
      EcranProfondeurChamp(
        prereglage: e.decouvrir[0].prereglage,
        surEtat: recus.add,
      ),
    );
    final avant = recus.length;
    // Macro 1:10 à f/8 : quelques millimètres de profondeur, non transmis.
    await toucher(tester, find.text('Mode macro'));
    expect(find.textContaining('Ouverture effective'), findsOneWidget);
    expect(recus.length, avant);
    for (final d in e.decouvrir) {
      expect(conditionRemplie(d.conditionDeReussite!, recus.last), isFalse);
    }
  });

  group('Carte « Reprendre le parcours »', () {
    testWidgets('étape en cours et niveau', (tester) async {
      await depot.enregistrer(
        toutFait(ProfilAppareil.reflexOuHybride)
            .recommencer()
            .avecQuiz(EtapeParcoursId.appareilEtModes)
            .avecDecouverte(EtapeParcoursId.appareilEtModes, 0),
      );
      await ouvrir(
        tester,
        Scaffold(body: CarteReprendreParcours(donnees: donnees)),
      );
      expect(find.text('Reprendre le parcours'), findsOneWidget);
      expect(
        find.textContaining(etape(EtapeParcoursId.triangleExposition).titre),
        findsOneWidget,
      );
      await tester.tap(find.byType(CarteReprendreParcours));
      await tester.pumpAndSettle();
      expect(find.byType(EcranParcours), findsOneWidget);
    });

    testWidgets('annoncée comme un bouton', (tester) async {
      final semantique = tester.ensureSemantics();
      await ouvrir(
        tester,
        Scaffold(body: CarteReprendreParcours(donnees: donnees)),
      );
      expect(
        tester.getSemantics(find.byType(CarteReprendreParcours)),
        isSemantics(isButton: true, hasTapAction: true),
      );
      semantique.dispose();
    });
  });

  group('Petit écran, texte ×2', () {
    testWidgets('parcours, étape et bilan sans débordement', (tester) async {
      await depot.enregistrer(toutFait(ProfilAppareil.telephone));
      await ouvrir(
        tester,
        EcranParcours(donnees: donnees),
        taille: const Size(320, 640),
        echelle: 2,
      );
      expect(tester.takeException(), isNull);
      // Titres en Fraunces 24 à ×2 : les barres grandissent.
      expect(
        tester.getSize(find.byType(AppBar).last).height,
        greaterThanOrEqualTo(60),
      );
      await toucher(tester, find.text(etape(EtapeParcoursId.modeManuel).titre));
      expect(
        tester.getSize(find.byType(AppBar).last).height,
        greaterThanOrEqualTo(60),
      );
      for (var i = 0; i < 40; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('bilan : barre à la taille du titre', (tester) async {
      await depot.enregistrer(toutFait(ProfilAppareil.telephone));
      await ouvrir(
        tester,
        EcranParcours(donnees: donnees),
        taille: const Size(320, 640),
        echelle: 2,
      );
      // Bouton déjà construit hors champ : scrollUntilVisible ne défile pas.
      await tester.ensureVisible(find.text('Voir le bilan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Voir le bilan'));
      await tester.pumpAndSettle();
      expect(find.byType(EcranBilanParcours), findsOneWidget);
      expect(
        tester.getSize(find.byType(AppBar).last).height,
        greaterThanOrEqualTo(60),
      );
    });
  });
}
