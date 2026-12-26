// Captures de tous les écrans, et relevé de leurs textes, TalkBack compris :
// à comparer avant et après un changement qui ne doit rien changer à
// l'affichage. Sans le suffixe `_test`, ce fichier ne fait pas partie de la
// suite ordinaire. Sous Linux, en plusieurs parties lancées ensemble :
//
//   for i in 0 1 2 3; do PARTIE=$i/4 CAPTURES=/chemin/avant flutter test \
//     --no-pub test/captures/captures.dart & done; wait
//
// puis, après le changement, la même chose vers `/chemin/apres`, et
// `diff -r /chemin/avant /chemin/apres` : aucune ligne, rien n'a bougé.

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/app/ecran_a_propos.dart';
import 'package:phanelie/app/ecran_accueil.dart';
import 'package:phanelie/app/ecran_confidentialite.dart';
import 'package:phanelie/app/ecran_demarrage.dart';
import 'package:phanelie/app/licences.dart';
import 'package:phanelie/app/navigation.dart';
import 'package:phanelie/app/preferences_appli.dart';
import 'package:phanelie/calcul/balance_blancs.dart';
import 'package:phanelie/calcul/capteurs.dart';
import 'package:phanelie/calcul/developpement.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/fiches.dart';
import 'package:phanelie/calcul/identifiants.dart';
import 'package:phanelie/calcul/mesure_lumiere.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/calcul/parcours.dart';
import 'package:phanelie/calcul/prereglage.dart';
import 'package:phanelie/calcul/prise_de_vue.dart';
import 'package:phanelie/calcul/raw.dart';
import 'package:phanelie/commun/calcul_lourd.dart';
import 'package:phanelie/fiches/donnees_fiches.dart';
import 'package:phanelie/fiches/ecran_fiche_sujet.dart';
import 'package:phanelie/fiches/ecran_liste_fiches.dart';
import 'package:phanelie/calcul/boussole.dart';
import 'package:phanelie/outils/balance_blancs/ecran_balance_blancs.dart';
import 'package:phanelie/outils/balance_blancs/photo_balance_blancs.dart';
import 'package:phanelie/outils/balance_blancs/preferences_balance_blancs.dart';
import 'package:phanelie/outils/compression_jpeg/images_compression_jpeg.dart';
import 'package:phanelie/outils/developpement/photos_developpement.dart';
import 'package:phanelie/outils/mesure_lumiere/photo_mesure.dart';
import 'package:phanelie/outils/raw/extraits_raw.dart';
import 'package:phanelie/outils/retouche/photo_retouche.dart';
import 'package:phanelie/outils/exposition/preferences_exposition.dart';
import 'package:phanelie/outils/heure_doree/ecran_heure_doree.dart';
import 'package:phanelie/outils/heure_doree/service_lieu.dart';
import 'package:phanelie/outils/parcours/depot_progression.dart';
import 'package:phanelie/outils/parcours/donnees_parcours.dart';
import 'package:phanelie/outils/parcours/ecran_bilan_parcours.dart';
import 'package:phanelie/outils/parcours/ecran_decouverte.dart';
import 'package:phanelie/outils/parcours/ecran_etape_parcours.dart';
import 'package:phanelie/outils/parcours/ecran_parcours.dart';
import 'package:phanelie/outils/prise_de_vue/ecran_prise_de_vue.dart';
import 'package:phanelie/outils/profondeur_champ/preferences_profondeur_champ.dart';
import 'package:phanelie/theme/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../commun/aide_widgets.dart';
import '../commun/donnees_reelles.dart';
import '../outils/prise_de_vue/ecran_prise_de_vue_test.dart'
    show FauxAtelier, FauxService, jpeg, reel;

import 'package:phanelie/outils/prise_de_vue/service_prise_de_vue.dart';

/// Gestes au plus par écran, pour en atteindre les différents états.
const int gestesMax = 40;

/// Écrans dont chaque page est déjà relevée à part, et longs à recalculer :
/// pas de seconde passe.
final RegExp sansSuite = RegExp(
  r'^(outil-(raw|developpement)|parcours$|parcours-.*-\d$)',
);

final Directory sortie = Directory(
  Platform.environment['CAPTURES'] ?? 'build/captures',
);

final List<FicheSujet> fiches = fichesReelles();
final DonneesParcours parcours = DonneesParcours(
  etapes: etapesDepuisJson(
    File('assets/donnees/parcours.json').readAsStringSync(),
  ),
  fiches: fiches,
);

Stream<LectureBoussole> sansBoussole({
  required double latitude,
  required double longitude,
}) => Stream.value(LectureBoussole.indisponible);

/// Chaque écran, dans chacun de ses modes.
final Map<String, Widget Function()> ecrans = {
  'accueil': () => const EcranAccueil(),
  'accueil-web': () => const EcranAccueil(web: true),
  'portes': () => EcranPortes(onDebuter: () {}, onExplorer: () {}),
  'a-propos': () => const EcranAPropos(),
  'a-propos-web': () => const EcranAPropos(web: true),
  'confidentialite': () => const EcranConfidentialite(),
  'confidentialite-web': () => const EcranConfidentialite(web: true),
  'licences': () => const LicensePage(),
  'fiches': () => EcranListeFiches(fiches: fiches),
  for (final f in fiches)
    'fiche-${f.id.name}': () => EcranFicheSujet(fiche: f, fiches: fiches),
  'parcours': () => EcranParcours(donnees: parcours, alea: Random(1)),
  'parcours-bilan': () => EcranBilanParcours(donnees: parcours),
  for (final e in parcours.etapes) ...{
    'parcours-${e.id.name}': () =>
        EcranEtapeParcours(donnees: parcours, etape: e, alea: Random(1)),
    for (var i = 0; i < e.decouvrir.length; i++)
      // Sans appareil photo, lumières tirées au hasard ni heure réelle : ces
      // trois outils sont relevés plus bas.
      if (!const {
        OutilId.priseDeVue,
        OutilId.balanceBlancs,
        OutilId.heureDoree,
      }.contains(e.decouvrir[i].outil))
        'parcours-${e.id.name}-$i': () => EcranDecouverte(etape: e, index: i),
  },
  for (final o in OutilId.values)
    if (!{
      OutilId.balanceBlancs,
      OutilId.heureDoree,
      OutilId.priseDeVue,
    }.contains(o))
      'outil-${o.name}': () => ecranOutil(o)!,
  for (final m in ModeExposition.values)
    'outil-exposition-${m.name}': () =>
        ecranOutil(OutilId.exposition, prereglage: Prereglage(mode: m))!,
  'outil-profondeurChamp-macro': () => ecranOutil(
    OutilId.profondeurChamp,
    prereglage: const Prereglage(grossissement: 1, focaleEqMm: 100),
  )!,
  for (final c in CapteurId.values)
    'outil-capteurs-${c.name}': () =>
        ecranOutil(OutilId.capteurs, prereglage: Prereglage(capteur: c))!,
  for (final m in ModeBalanceBlancs.values)
    'outil-balanceBlancs-${m.name}': () => EcranBalanceBlancs(
      prereglage: Prereglage(modeBalanceBlancs: m),
      hasard: Random(1),
    ),
  for (final e in EtapeRaw.values)
    'outil-raw-${e.name}': () =>
        ecranOutil(OutilId.raw, prereglage: Prereglage(etapeRaw: e))!,
  for (final m in ModeCollimateurs.values)
    'outil-collimateurs-${m.name}': () => ecranOutil(
      OutilId.collimateurs,
      prereglage: Prereglage(modeCollimateurs: m),
    )!,
  for (final s in SceneMesureId.values)
    'outil-mesureLumiere-${s.name}': () => ecranOutil(
      OutilId.mesureLumiere,
      prereglage: Prereglage(
        modeMesureLumiere: ModeMesureLumiere.defi,
        sceneMesure: s,
      ),
    )!,
  for (final e in EtapeDeveloppement.values)
    'outil-developpement-${e.name}': () => ecranOutil(
      OutilId.developpement,
      prereglage: Prereglage(etapeDeveloppement: e),
    )!,
  for (final web in [false, true])
    'outil-heureDoree${web ? '-web' : ''}': () => EcranHeureDoree(
      horloge: () => DateTime(2026, 6, 21, 10),
      lectures: sansBoussole,
      web: web,
    ),
  for (final e in EtatPriseDeVue.values)
    'outil-priseDeVue-${e.name}': () => EcranPriseDeVue(
      service: FauxService(
        e,
        photo: PhotoPrise(jpeg: jpeg(), reglages: reel()),
      ),
      atelier: FauxAtelier.new,
    ),
};

/// Compte les écrans et les fenêtres ouverts par-dessus la capture.
class Suivi extends NavigatorObserver {
  int ouverts = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? precedente) => ouverts++;

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? precedente) => ouverts--;

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? precedente) => ouverts--;
}

/// Sabliers restés affichés depuis le début de la capture.
int sabliers = 0;

/// Laisse finir les lectures, les calculs et les animations.
Future<void> stabiliser(WidgetTester tester) async {
  final attente = find.byWidgetPredicate(
    (w) => w is ProgressIndicator && w.value == null,
  );
  // Tours sans calcul ni sablier : le résultat s'affiche peu après la fin du
  // calcul, et peut en lancer un autre.
  var calmes = 0;
  for (var i = 0; ; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 150));
    final calme = calculsEnCours == 0 && attente.evaluate().isEmpty;
    calmes = calme ? calmes + 1 : 0;
    if (calmes == 5) break;
    if (i == 150) {
      sabliers++;
      break;
    }
  }
}

/// Tout ce qui se lit : à l'écran, avec la place occupée, puis par TalkBack.
List<String> textes(WidgetTester tester) {
  final lignes = <String>[];
  void voir(RenderObject o) {
    if (o is RenderParagraph) {
      final t = o.text.toPlainText();
      if (t.trim().isNotEmpty) {
        lignes.add(
          'écran ${o.size.width.toStringAsFixed(1)} × '
          '${o.size.height.toStringAsFixed(1)} ${jsonEncode(t)}',
        );
      }
    }
    o.visitChildren(voir);
  }

  voir(tester.binding.renderViews.first);
  for (final n in noeuds(tester)) {
    final d = n.getSemanticsData();
    final t = {
      'libellé': d.label,
      'valeur': d.value,
      'plus': d.increasedValue,
      'moins': d.decreasedValue,
      'aide': d.hint,
      'bulle': d.tooltip,
    }..removeWhere((_, v) => v.isEmpty);
    if (t.isNotEmpty) lignes.add('TalkBack ${jsonEncode(t)}');
  }
  return lignes;
}

List<SemanticsNode> noeuds(WidgetTester tester) {
  final tous = <SemanticsNode>[];
  bool voir(SemanticsNode n) {
    tous.add(n);
    n.visitChildren(voir);
    return true;
  }

  voir(
    tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!,
  );
  return tous;
}

/// Enregistre l'écran, sans le vide du bas.
Future<void> photographier(WidgetTester tester, String nom) async {
  final couche = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  final taille = tester.view.physicalSize;
  await tester.runAsync(() async {
    final image = await couche.toImage(Offset.zero & taille);
    final brut = (await image.toByteData())!.buffer.asUint32List();
    final l = image.width;
    var h = image.height;
    bool vide(int y) {
      for (var x = 0; x < l; x++) {
        if (brut[y * l + x] != brut[brut.length - l]) return false;
      }
      return true;
    }

    while (h > 1 && vide(h - 1)) {
      h--;
    }
    final coupe = ui.PictureRecorder();
    Canvas(coupe).drawImage(image, Offset.zero, Paint());
    final dessin = coupe.endRecording();
    final petite = await dessin.toImage(l, h);
    final png = await petite.toByteData(format: ui.ImageByteFormat.png);
    File('${sortie.path}/$nom.png').writeAsBytesSync(png!.buffer.asUint8List());
    image.dispose();
    petite.dispose();
    dessin.dispose();
  });
}

void main() {
  sortie.createSync(recursive: true);

  // Lues ici une fois pour toutes : commencées dans le temps simulé d'une
  // capture, ces lectures gardées en mémoire n'aboutiraient plus dans les
  // suivantes.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Future.wait<void>([
      chargerFiches(Langue.fr),
      chargerEtapes(),
      chargerScenes(),
      chargerPhotoMesure(),
      chargerPhotoBalanceBlancs(),
      chargerPhotoRetouche(),
      chargerPhotoDeveloppement(),
      chargerPhotoDeveloppement(grande: true),
      chargerImagesCompression(),
    ]);
  });

  setUp(() {
    sabliers = 0;
    rootBundle.clear();
    SharedPreferences.setMockInitialValues({});
    PreferencesAppli.instance.reinitialiser();
    PreferencesBalanceBlancs.instance.reinitialiser();
    PreferencesExposition.instance.reinitialiser();
    PreferencesProfondeurChamp.instance.reinitialiser();
    ServiceLieu.instance.reinitialiser();
    DepotProgression.instance.reinitialiser();
    LicenseRegistry.reset();
    declarerLicenceAppli();
    declarerLicencesPhotos();
  });

  // « 2/4 » : un écran sur quatre, à partir du troisième. Les écrans longs se
  // suivent dans la liste : `--shard-index` les mettrait dans la même partie.
  final [partie, parties] = [
    for (final n in (Platform.environment['PARTIE'] ?? '0/1').split('/'))
      int.parse(n),
  ];
  for (final (i, MapEntry(key: nom, value: ecran)) in ecrans.entries.indexed) {
    if (i % parties != partie) continue;
    testWidgets(nom, (tester) async {
      await chargerPolices(tester);
      await tester.runAsync(
        () => (FontLoader(
          'MaterialIcons',
        )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load(),
      );
      final semantique = tester.ensureSemantics();
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.devicePixelRatio = 1;
      final navigation = GlobalKey<NavigatorState>();
      final suivi = Suivi();

      Future<void> ouvrir(ThemeData theme, double echelle) async {
        tester.view.physicalSize = Size(360, 6000 * echelle);
        tester.platformDispatcher.textScaleFactorTestValue = echelle;
        await tester.pumpWidget(const SizedBox());
        suivi.ouverts = 0;
        await tester.pumpWidget(
          AppliTest(
            navigatorKey: navigation,
            navigatorObservers: [suivi],
            debugShowCheckedModeBanner: false,
            theme: theme,
            home: ecran(),
          ),
        );
        await stabiliser(tester);
      }

      await ouvrir(themeNuit, 1);
      await photographier(tester, '$nom-nuit');
      await ouvrir(themeJour, 2);
      await photographier(tester, '$nom-jour-x2');
      await ouvrir(themeJour, 1);
      await photographier(tester, '$nom-jour');

      final journal = ['# Ouverture', ...textes(tester)];
      final lus = journal.toSet();
      void noter(String geste) {
        final nouveaux = [
          for (final t in textes(tester))
            if (lus.add(t)) t,
        ];
        if (nouveaux.isNotEmpty) journal.addAll(['# $geste', ...nouveaux]);
      }

      Future<void> agir(String geste, VoidCallback action) async {
        action();
        await stabiliser(tester);
        noter(geste);
        for (var i = 0; i < 5 && suivi.ouverts > 1; i++) {
          navigation.currentState!.pop();
          await stabiliser(tester);
        }
        tester.takeException();
      }

      List<SemanticsNode> actifs() => [
        for (final n in noeuds(tester))
          if (n.getSemanticsData().hasAction(SemanticsAction.tap)) n,
      ];
      String etat() => [
        for (final n in actifs())
          if (n.getSemanticsData() case final d) '${d.label}${d.tooltip}',
      ].join('|');

      /// Touche le [i]-ième élément actif ; faux s'il n'y en a pas autant.
      Future<bool> toucher(int i) async {
        final tous = actifs();
        if (i >= tous.length) return false;
        final n = tous[i];
        await agir(
          'Toucher ${jsonEncode(n.getSemanticsData().label)}',
          () => n.owner!.performAction(n.id, SemanticsAction.tap),
        );
        return true;
      }

      // Chaque élément depuis l'état de départ, puis tous à la suite si l'un
      // d'eux a changé ce qu'on peut toucher.
      final depart = etat();
      var change = false;
      for (var i = 0; i < gestesMax && await toucher(i); i++) {
        if (etat() == depart) continue;
        change = true;
        await ouvrir(themeJour, 1);
      }
      if (change && !sansSuite.hasMatch(nom)) {
        for (var i = 0; i < gestesMax && await toucher(i); i++) {}
      }
      final curseurs = find.byType(Slider);
      for (var i = 0; i < curseurs.evaluate().length; i++) {
        for (final part in const [0.0, 1.0, 0.3]) {
          if (i >= curseurs.evaluate().length) break;
          final c = tester.widget<Slider>(curseurs.at(i));
          if (c.onChanged == null) continue;
          await agir('Curseur $i à ${(part * 100).round()} %', () {
            final v = c.min + (c.max - c.min) * part;
            final pas = c.divisions == null
                ? v
                : c.min +
                      ((v - c.min) / (c.max - c.min) * c.divisions!).round() *
                          (c.max - c.min) /
                          c.divisions!;
            c.onChanged!(pas);
            c.onChangeEnd?.call(pas);
          });
        }
      }
      File('${sortie.path}/$nom.txt')
          .writeAsStringSync('${journal.join('\n')}\n');
      await tester.pumpWidget(const SizedBox());
      await stabiliser(tester);
      tester.takeException();
      semantique.dispose();
      expect(
        sabliers,
        // Appareil photo pas encore prêt : le sablier est l'état montré.
        RegExp('priseDeVue-(fermee|ouverture)').hasMatch(nom) ? isPositive : 0,
        reason: 'sablier resté affiché',
      );
    });
  }
}
