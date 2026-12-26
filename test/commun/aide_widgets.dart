import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/app/appli.dart';
import 'package:phanelie/app/navigation.dart';
import 'package:phanelie/app/signalement.dart';
import 'package:phanelie/calcul/identifiants.dart';
import 'package:phanelie/calcul/prereglage.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/langues/genere/textes.dart';
import 'package:phanelie/langues/langues_proposees.dart';
import 'package:phanelie/natif/canal_langue.dart';
import 'package:phanelie/theme/theme.dart';

/// L'écran lui-même, sous le nom que [ecranOutil] lui donne pour signaler une
/// erreur de traduction.
Widget? outilSeul(OutilId outil, {Prereglage? prereglage}) =>
    (ecranOutil(outil, prereglage: prereglage) as EcranSignalable?)?.child;

/// Langue des tests d'écran, avec son pays : `localeDe(Langue.fr)`.
const Locale localeFrancaise = Locale('fr', 'FR');

/// Téléphone réglé en français, avant Android 13 : à appeler dans un `setUp`.
/// Sans cela, l'appli suit la langue des tests, l'anglais, et demande la sienne
/// à Android, qui ne répond jamais dans le temps des tests.
void telephoneEnFrancais() {
  final liaison = TestWidgetsFlutterBinding.ensureInitialized();
  liaison.platformDispatcher.localesTestValue = const [localeFrancaise];
  liaison.defaultBinaryMessenger.setMockMethodCallHandler(
    canalLangue,
    (_) => throw MissingPluginException(),
  );
}

/// Les textes français, pour les chercher à l'écran.
final Textes textes = lookupTextes(localeFrancaise);

/// [MaterialApp] réglée comme l'appli : les tests se font en français, quelle
/// que soit la langue de l'ordinateur.
class AppliTest extends MaterialApp {
  const AppliTest({
    super.key,
    super.navigatorKey,
    super.navigatorObservers,
    super.debugShowCheckedModeBanner,
    super.theme,
    super.builder,
    super.home,
  }) : super(
         locale: localeFrancaise,
         supportedLocales: const [localeFrancaise],
         localizationsDelegates: traductionsAppli,
       );
}

/// [AppliTest] dans une autre [langue] de l'appli.
class AppliTraduite extends MaterialApp {
  AppliTraduite({
    super.key,
    required Langue langue,
    super.navigatorKey,
    super.navigatorObservers,
    super.debugShowCheckedModeBanner,
    super.theme,
    super.home,
  }) : super(
         locale: localeDe(langue),
         supportedLocales: [localeDe(langue)],
         localizationsDelegates: traductionsAppli,
       );
}

/// Les deux thèmes, pour rendre chaque composant de jour et de nuit.
final themes = {'jour': themeJour, 'nuit': themeNuit};

/// Canal `flutter/assets` simulé, servi depuis les fichiers du projet : la
/// première lecture de [chemin] ne renvoie rien (asset illisible), les
/// suivantes réussissent. Remplace le canal pour le reste du fichier.
void premiereLectureEnEchec(String chemin) {
  var essais = 0;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMessageHandler('flutter/assets', (message) async {
        final cle = Uri.decodeFull(
          utf8.decode(Uint8List.sublistView(message!)),
        );
        if (cle == chemin && essais++ == 0) return null;
        final fichier = File(cle);
        return fichier.existsSync()
            ? ByteData.sublistView(fichier.readAsBytesSync())
            : null;
      });
}

/// Place [enfant] dans une appli au thème donné, avec une taille de texte
/// [echelle] et, si [reduireAnimations], les animations réduites.
Widget enveloppe(
  Widget enfant, {
  ThemeData? theme,
  double echelle = 1,
  bool reduireAnimations = false,
}) {
  return AppliTest(
    theme: theme ?? themeJour,
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(echelle),
          disableAnimations: reduireAnimations,
        ),
        child: Scaffold(body: SingleChildScrollView(child: enfant)),
      ),
    ),
  );
}

/// Les TextPainter créés et pas encore libérés depuis l'appel, suivis par
/// FlutterMemoryAllocations (même source que le traceur de fuites, active en
/// mode debug). Vide après le retrait d'un écran si aucun n'a été oublié.
Set<Object> suivreTextPainters() {
  final vivants = <Object>{};
  void suivre(ObjectEvent e) {
    if (e.object is! TextPainter) return;
    if (e is ObjectCreated) vivants.add(e.object);
    if (e is ObjectDisposed) vivants.remove(e.object);
  }

  FlutterMemoryAllocations.instance.addListener(suivre);
  addTearDown(() => FlutterMemoryAllocations.instance.removeListener(suivre));
  return vivants;
}

/// Charge les polices de l'appli pour des mesures de mise en page proches
/// d'un vrai téléphone : la police de test, aux glyphes carrés, élargit les
/// textes. Elles restent chargées pour la suite du fichier : appeler
/// depuis ses derniers tests.
Future<void> chargerPolices(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final (famille, fichier) in [
      ('Fraunces', 'Fraunces'),
      ('Atkinson Hyperlegible Next', 'AtkinsonHyperlegibleNext'),
      ('Atkinson Hyperlegible Mono', 'AtkinsonHyperlegibleMono'),
      ('Caveat', 'Caveat'),
      ('Phanelie Symboles', 'PhanelieSymboles'),
    ]) {
      final polices = FontLoader(famille)
        ..addFont(rootBundle.load('assets/fonts/$fichier.ttf'));
      await polices.load();
    }
  });
}

/// Simule un petit téléphone (320 × 640 dp) pour le reste du test.
void petitEcran(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(320, 640)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
