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
//
// Avec `LANGUE=fictive`, les écrans sont dans la langue fictive
// (`test/langues/langue_fictive.dart`), et chaque geste relève ses défauts :
// `grep DÉFAUT /chemin/*.txt`. Avec `LANGUE=en`, ils sont en anglais. À regarder aussi à l'œil, pour les textes
// dessinés (schémas, jauges), que le relevé ne voit pas. `ECHELLE=2` fait les
// gestes en grande taille de texte.

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/fiches.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/langues/langues_proposees.dart';
import 'package:phanelie/outils/parcours/donnees_parcours.dart';
import 'package:phanelie/theme/theme.dart';

import '../commun/aide_widgets.dart';
import '../commun/ecrans.dart';
import '../commun/donnees_reelles.dart';
import '../langues/defauts_affichage.dart';
import '../langues/langue_fictive.dart';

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

final bool fictive = Platform.environment['LANGUE'] == 'fictive';
final Langue langue =
    langueDeCode(Platform.environment['LANGUE'], languesTraduites) ?? Langue.fr;
final double echelleGestes = double.parse(
  Platform.environment['ECHELLE'] ?? '1',
);

final List<FicheSujet> fiches = fichesReelles(
  langue: langue,
  traduire: fictive ? jsonFictif : null,
);
final DonneesParcours parcours = DonneesParcours(
  etapes: etapesReelles(langue: langue, traduire: fictive ? jsonFictif : null),
  fiches: fiches,
);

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

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (fictive) servirDonneesFictives();
    await chargerDonnees(langue: langue);
  });
  setUp(reinitialiser);

  // « 2/4 » : un écran sur quatre, à partir du troisième. Les écrans longs se
  // suivent dans la liste : `--shard-index` les mettrait dans la même partie.
  final [partie, parties] = [
    for (final n in (Platform.environment['PARTIE'] ?? '0/1').split('/'))
      int.parse(n),
  ];
  for (final (i, MapEntry(key: nom, value: ecran)) in ecrans(
    fiches,
    parcours,
  ).entries.indexed) {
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
          fictive
              ? AppliFictive(
                  navigatorKey: navigation,
                  navigatorObservers: [suivi],
                  debugShowCheckedModeBanner: false,
                  theme: theme,
                  home: ecran(),
                )
              : AppliTraduite(
                  langue: langue,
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
      if (echelleGestes != 1) await ouvrir(themeJour, echelleGestes);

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
        if (fictive) {
          final d = await debordements(() async {
            action();
            await stabiliser(tester);
          });
          for (final x in {
            ...d,
            ...textesCoupes(tester),
            for (final t in textesSansRepere(tester)) 'sans repère : $t',
          }) {
            final ligne = 'DÉFAUT ${jsonEncode(x)}';
            if (lus.add(ligne)) journal.add('$ligne ($geste)');
          }
        } else {
          action();
          await stabiliser(tester);
        }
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
        await ouvrir(themeJour, echelleGestes);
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
