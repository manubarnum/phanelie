import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:phanelie/calcul/prise_de_vue.dart';
import 'package:phanelie/calcul/raw.dart';
import 'package:phanelie/commun/a_savoir.dart';
import 'package:phanelie/commun/curseur_gradue.dart';
import 'package:phanelie/commun/grille_composition.dart';
import 'package:phanelie/natif/canal_galerie.dart';
import 'package:phanelie/outils/exposition/ecran_exposition.dart';
import 'package:phanelie/outils/exposition/preferences_exposition.dart';
import 'package:phanelie/outils/prise_de_vue/atelier_simulation.dart';
import 'package:phanelie/outils/prise_de_vue/detourage.dart';
import 'package:phanelie/outils/prise_de_vue/ecran_prise_de_vue.dart';
import 'package:phanelie/outils/prise_de_vue/examen_photo.dart';
import 'package:phanelie/outils/prise_de_vue/service_prise_de_vue.dart';
import 'package:phanelie/outils/prise_de_vue/textes_prise_de_vue.dart';
import 'package:phanelie/outils/raw/ecran_raw.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../commun/aide_widgets.dart';

const ins = '\u00A0';

/// Photo JPEG à f/1.8, 1/125 s, ISO 250, ou sans réglages.
Uint8List jpeg({bool reglages = true}) {
  final photo = img.Image(width: 8, height: 6);
  if (reglages) {
    photo.exif.exifIfd['FNumber'] = img.IfdValueRational(18, 10);
    photo.exif.exifIfd['ExposureTime'] = img.IfdValueRational(1, 125);
    photo.exif.exifIfd['ISOSpeed'] = img.IfdValueShort(250);
  }
  return img.encodeJpg(photo);
}

ReglagesPhoto reel() =>
    ReglagesPhoto(ouverture: 1.8, dureeS: 1 / 125, iso: 250);

class FauxService implements ServicePriseDeVue {
  FauxService(this.auDemarrage, {this.photo, this.attente});

  final EtatPriseDeVue auDemarrage;
  final PhotoPrise? photo;

  /// Prise retenue jusqu'à ce futur (rafale et photo en cours).
  final Future<void>? attente;
  final ValueNotifier<EtatPriseDeVue> _etat = ValueNotifier(
    EtatPriseDeVue.fermee,
  );
  int ouvertures = 0;

  @override
  ValueListenable<EtatPriseDeVue> get etat => _etat;

  @override
  Future<void> ouvrir() async {
    ouvertures++;
    _etat.value = auDemarrage;
  }

  @override
  Future<void> fermer() async => _etat.value = EtatPriseDeVue.fermee;

  @override
  Future<PhotoPrise> prendre() async {
    await attente;
    return photo ?? (throw StateError('échec'));
  }
}

/// Atelier sans isolate ni ML Kit : l'aperçu est la photo elle-même.
class FauxAtelier extends AtelierSimulation {
  FauxAtelier(PhotoPrise p, {this.calcul})
    : super(jpeg: p.jpeg, rafale: p.rafale);

  /// Calcul de la pleine définition retenu jusqu'à ce futur.
  final Future<void>? calcul;

  final rendus = <ParametresSimulation>[];

  @override
  Future<Detourage> detourage() async =>
      const Detourage(EtatDetourage.aucunSujet);

  @override
  Future<bool> cadreRafaleDifferent() async => false;

  @override
  Future<Uint8List> apercu(ParametresSimulation p) async {
    rendus.add(p);
    return this.jpeg;
  }

  @override
  Future<Uint8List> pleineDefinition(ParametresSimulation p) async {
    await calcul;
    return simulee;
  }
}

/// Atelier dont le détourage échoue (JPEG illisible par ML Kit).
class AtelierSansDetourage extends FauxAtelier {
  AtelierSansDetourage(super.p);

  @override
  Future<Detourage> detourage() =>
      Future.error(const FormatException('JPEG illisible'));
}

/// Atelier dont le détourage attend le module de ML Kit (premier usage).
class AtelierModuleAttendu extends FauxAtelier {
  AtelierModuleAttendu(super.p);

  @override
  Future<Detourage> detourage() => Future.error(
    PlatformException(
      code: 'Subject segmentation failure!',
      message:
          'Waiting for the subject segmentation optional module to be '
          'downloaded. Please wait.',
    ),
  );
}

/// Octets de la simulation en pleine définition (≠ photo du téléphone).
final simulee = Uint8List.fromList([0xFF, 0xD8, 1, 2, 3]);

/// Enregistrements reçus par le canal de la galerie : (nom, octets).
List<(String, Uint8List)> ecouterGalerie(WidgetTester tester) {
  final recus = <(String, Uint8List)>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(canalGalerie, (
    appel,
  ) async {
    final args = appel.arguments as Map<Object?, Object?>;
    recus.add((args['nom']! as String, args['octets']! as Uint8List));
    return null;
  });
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      canalGalerie,
      null,
    ),
  );
  return recus;
}

Future<FauxService> ouvrir(
  WidgetTester tester, {
  EtatPriseDeVue etat = EtatPriseDeVue.prete,
  PhotoPrise? photo,
  OrigineReglages? origine,
  int? ouverture,
  int? vitesse,
  int filtreNd = 0,
  ThemeData? theme,
  bool petit = false,
  Size taille = const Size(800, 2400),
  bool attendre = true,
  AtelierSimulation Function(PhotoPrise photo)? atelier,
}) async {
  if (petit) {
    petitEcran(tester);
  } else {
    tester.view
      ..physicalSize = taille
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  final service = FauxService(etat, photo: photo);
  await tester.pumpWidget(
    AppliTest(
      theme: theme ?? themes['jour'],
      home: EcranPriseDeVue(
        service: service,
        origine: origine,
        ouverture: ouverture,
        vitesse: vitesse,
        filtreNd: filtreNd,
        atelier: atelier ?? FauxAtelier.new,
      ),
    ),
  );
  if (attendre) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return service;
}

void main() {
  group('viseur', () {
    testWidgets('accès refusé : message et « Réessayer »', (tester) async {
      final service = await ouvrir(tester, etat: EtatPriseDeVue.refusee);
      expect(
        find.text(messageEtatPriseDeVue(textes, EtatPriseDeVue.refusee)!),
        findsOneWidget,
      );
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(service.ouvertures, 2);
    });

    testWidgets('aucun appareil : pas de « Réessayer »', (tester) async {
      await ouvrir(tester, etat: EtatPriseDeVue.aucuneCamera);
      expect(find.text('Réessayer'), findsNothing);
    });

    testWidgets('déclencheur inactif pendant l’ouverture', (tester) async {
      await ouvrir(tester, etat: EtatPriseDeVue.ouverture, attendre: false);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Prendre la photo')),
        isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
      );
    });

    testWidgets('grille des tiers activable', (tester) async {
      await ouvrir(tester);
      expect(find.byTooltip('Afficher la grille des tiers'), findsOneWidget);
      await tester.tap(find.byTooltip('Afficher la grille des tiers'));
      await tester.pump();
      expect(find.byTooltip('Masquer la grille des tiers'), findsOneWidget);
      // Sans contrôleur réel, la grille n'est pas dessinée.
      expect(find.byType(GrilleComposition), findsNothing);
    });

    testWidgets('pendant la prise : « Ne bougez pas… » (E4)', (tester) async {
      final attente = Completer<void>();
      final service = FauxService(
        EtatPriseDeVue.prete,
        photo: PhotoPrise(jpeg: jpeg(), reglages: reel()),
        attente: attente.future,
      );
      tester.view
        ..physicalSize = const Size(800, 2400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        AppliTest(
          theme: themes['jour'],
          home: EcranPriseDeVue(service: service, atelier: FauxAtelier.new),
        ),
      );
      await tester.pumpAndSettle();
      final semantique = tester.ensureSemantics();
      // Place gardée, mais rien d'affiché ni d'annoncé avant l'appui.
      bool visible() => tester
          .widget<Visibility>(
            find.ancestor(
              of: find.text(textes.pdvNeBougezPas),
              matching: find.byType(Visibility),
            ),
          )
          .visible;
      expect(visible(), isFalse);
      expect(find.bySemanticsLabel(textes.pdvNeBougezPas), findsNothing);
      final declencheur = tester.getRect(
        find.bySemanticsLabel('Prendre la photo'),
      );
      await tester.tap(find.bySemanticsLabel('Prendre la photo'));
      await tester.pump();
      expect(visible(), isTrue);
      expect(
        tester.getSemantics(find.bySemanticsLabel(textes.pdvNeBougezPas)),
        isSemantics(isLiveRegion: true),
      );
      // Le déclencheur reste à sa place.
      expect(
        tester.getRect(find.bySemanticsLabel('Prendre la photo')),
        declencheur,
      );
      attente.complete();
      await tester.pumpAndSettle();
      expect(find.byType(ExamenPhoto), findsOneWidget);
      semantique.dispose();
    });

    testWidgets('paysage 640 × 320 : commandes sans débordement (E8)', (
      tester,
    ) async {
      await ouvrir(tester, taille: const Size(640, 320));
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Prendre la photo'), findsOneWidget);
    });

    testWidgets('échec de la prise : message', (tester) async {
      await ouvrir(tester);
      await tester.tap(find.bySemanticsLabel('Prendre la photo'));
      await tester.pump();
      expect(find.text(textes.pdvPriseEchec), findsOneWidget);
    });
  });

  group('examen', () {
    Future<void> prendre(WidgetTester tester) async {
      await tester.tap(find.bySemanticsLabel('Prendre la photo'));
      await tester.pumpAndSettle();
    }

    for (final MapEntry(key: nom, value: theme) in themes.entries) {
      testWidgets('photo prise : simulation et réglages ($nom)', (
        tester,
      ) async {
        final service = await ouvrir(
          tester,
          theme: theme,
          photo: PhotoPrise(jpeg: jpeg(), reglages: reel()),
        );
        await prendre(tester);
        expect(find.byType(ExamenPhoto), findsOneWidget);
        expect(service.etat.value, EtatPriseDeVue.fermee);
        // Aucun sujet détouré, réglages de la photo : rien n'est simulé.
        expect(find.text('PHOTO'), findsOneWidget);
        expect(
          find.text('Photo prise à ${libelleReglagesPhoto(textes, reel())}'),
          findsOneWidget,
        );
        // Départ aux réglages de la photo : f/1.8, 1/125, ISO 250.
        expect(find.text('f/1.8'), findsOneWidget);
        expect(find.text('Même exposition que la photo'), findsOneWidget);
        expect(find.textContaining('Pose longue'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('360 × 640 : photo entière visible avec le curseur ISO', (
      tester,
    ) async {
      await ouvrir(
        tester,
        taille: const Size(360, 640),
        photo: PhotoPrise(jpeg: jpeg(), reglages: reel()),
      );
      await prendre(tester);
      final image = find.descendant(
        of: find.byType(ExamenPhoto),
        matching: find.byType(Image),
      );
      final avant = tester.getRect(image);
      final iso = find.ancestor(
        of: find.byTooltip('Plus de lumière$ins: ISO'),
        matching: find.byType(CurseurGradue),
      );
      await tester.scrollUntilVisible(
        iso,
        100,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(image), avant);
      expect(avant.top, greaterThanOrEqualTo(0));
      expect(tester.getRect(iso).top, greaterThanOrEqualTo(avant.bottom));
      expect(tester.getRect(iso).bottom, lessThanOrEqualTo(640));
    });

    testWidgets('un cran de plus : simulation plus claire', (tester) async {
      await ouvrir(
        tester,
        photo: PhotoPrise(jpeg: jpeg(), reglages: reel()),
      );
      await prendre(tester);
      await tester.tap(find.byTooltip('Plus de lumière$ins: ISO'));
      await tester.pumpAndSettle();
      expect(find.textContaining('plus claire que la photo'), findsOneWidget);
    });

    testWidgets('« SIMULATION » seulement si un effet est appliqué (E6)', (
      tester,
    ) async {
      final photo = PhotoPrise(jpeg: jpeg(), reglages: reel());
      await ouvrir(tester, photo: photo);
      await prendre(tester);
      // f/1.8 demande du flou, mais aucun sujet n'est détouré.
      expect(find.text('PHOTO'), findsOneWidget);
      expect(find.text('SIMULATION'), findsNothing);
      await tester.tap(find.byTooltip('Plus de lumière$ins: ISO'));
      await tester.pumpAndSettle();
      expect(find.text('SIMULATION'), findsOneWidget);
    });

    testWidgets('« Photo », puis « Enregistrer » : la photo d’origine (E2)', (
      tester,
    ) async {
      final recus = ecouterGalerie(tester);
      final photo = PhotoPrise(jpeg: jpeg(), reglages: reel());
      await ouvrir(tester, photo: photo);
      await prendre(tester);
      await tester.tap(find.byTooltip('Plus de lumière$ins: ISO'));
      await tester.pumpAndSettle();
      // Simulation à l'écran : la simulation est enregistrée.
      await tester.ensureVisible(find.text('Enregistrer'));
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(recus.last.$1, startsWith('Phanelie_simulation_'));
      expect(recus.last.$2, simulee);
      expect(
        find.text(
          messageEnregistrement(textes, ResultatEnregistrement.enregistre),
        ),
        findsOneWidget,
      );
      // « Photo » : le JPEG du téléphone, octet pour octet.
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Photo'));
      await tester.tap(find.text('Photo'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Enregistrer'));
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(recus.last.$1, startsWith('Phanelie_photo_'));
      expect(recus.last.$2, photo.jpeg);
      expect(
        find.text(
          messageEnregistrement(
            textes,
            ResultatEnregistrement.enregistre,
            photo: true,
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('enregistrement : « Calcul de l’image… » pendant le calcul', (
      tester,
    ) async {
      ecouterGalerie(tester);
      final calcul = Completer<void>();
      final photo = PhotoPrise(jpeg: jpeg(), reglages: reel());
      await ouvrir(
        tester,
        photo: photo,
        atelier: (p) => FauxAtelier(p, calcul: calcul.future),
      );
      await prendre(tester);
      await tester.tap(find.byTooltip('Plus de lumière$ins: ISO'));
      await tester.pumpAndSettle();
      expect(find.text(textes.pdvCalculImage), findsNothing);
      await tester.ensureVisible(find.text('Enregistrer'));
      await tester.tap(find.text('Enregistrer'));
      await tester.pump();
      expect(find.text(textes.pdvCalculImage), findsOneWidget);
      calcul.complete();
      await tester.pumpAndSettle();
      expect(find.text(textes.pdvCalculImage), findsNothing);
    });

    testWidgets('détourage en échec : « Le détourage n’a pas fonctionné », '
        'sans parler du module (E12)', (tester) async {
      await ouvrir(
        tester,
        photo: PhotoPrise(jpeg: jpeg(), reglages: reel()),
        atelier: AtelierSansDetourage.new,
      );
      await prendre(tester);
      expect(find.textContaining('Détourage du sujet'), findsNothing);
      expect(
        find.textContaining('Le détourage n’a pas fonctionné'),
        findsOneWidget,
      );
      expect(find.textContaining('Détourage indisponible'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('module de ML Kit attendu : « Détourage indisponible pour '
        'l’instant »', (tester) async {
      await ouvrir(
        tester,
        photo: PhotoPrise(jpeg: jpeg(), reglages: reel()),
        atelier: AtelierModuleAttendu.new,
      );
      await prendre(tester);
      expect(
        find.textContaining('Détourage indisponible pour l’instant'),
        findsOneWidget,
      );
      expect(find.textContaining('n’a pas fonctionné'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('photo ou simulation', (tester) async {
      await ouvrir(
        tester,
        photo: PhotoPrise(jpeg: jpeg(), reglages: reel()),
      );
      await prendre(tester);
      await tester.tap(find.text('Photo'));
      await tester.pumpAndSettle();
      expect(find.text('PHOTO'), findsOneWidget);
    });

    testWidgets('origine : ouverture reprise, texte d’origine', (tester) async {
      await ouvrir(
        tester,
        origine: OrigineReglages.profondeur,
        ouverture: 15,
        photo: PhotoPrise(jpeg: jpeg(), reglages: reel()),
      );
      await prendre(tester);
      expect(find.text('f/8'), findsOneWidget);
      expect(
        find.text(texteOrigine(textes, OrigineReglages.profondeur)),
        findsOneWidget,
      );
    });

    testWidgets('filtre ND repris : rappelé, exposition de la photo gardée', (
      tester,
    ) async {
      // Photo à 1/125 s ; calculateur : 1/15 s avec ND8 (9 tiers).
      await ouvrir(
        tester,
        origine: OrigineReglages.calculateur,
        vitesse: 24,
        filtreNd: 9,
        photo: PhotoPrise(jpeg: jpeg(), reglages: reel()),
      );
      await prendre(tester);
      expect(find.text(texteFiltreNd(textes, 9)), findsOneWidget);
      expect(find.text('Même exposition que la photo'), findsOneWidget);
    });

    testWidgets('la flèche remet les réglages de départ, la photo reste (E3)', (
      tester,
    ) async {
      await ouvrir(
        tester,
        photo: PhotoPrise(jpeg: jpeg(), reglages: reel()),
      );
      await prendre(tester);
      await tester.tap(find.byTooltip('Plus de lumière$ins: ISO'));
      await tester.pumpAndSettle();
      expect(find.textContaining('plus claire que la photo'), findsOneWidget);
      await tester.tap(find.byTooltip('Revenir aux réglages de départ'));
      await tester.pumpAndSettle();
      expect(find.byType(ExamenPhoto), findsOneWidget);
      expect(find.text('Même exposition que la photo'), findsOneWidget);
    });

    testWidgets('« retour » pendant l’examen : viseur, outil ouvert (E3)', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(800, 2400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final service = FauxService(
        EtatPriseDeVue.prete,
        photo: PhotoPrise(jpeg: jpeg(), reglages: reel()),
      );
      await tester.pumpWidget(
        AppliTest(
          theme: themes['jour'],
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => EcranPriseDeVue(
                    service: service,
                    atelier: FauxAtelier.new,
                  ),
                ),
              ),
              child: const Text('Ouvrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Ouvrir'));
      await tester.pumpAndSettle();
      await prendre(tester);
      expect(find.byType(ExamenPhoto), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(EcranPriseDeVue), findsOneWidget);
      expect(find.byType(ExamenPhoto), findsNothing);
      expect(service.etat.value, EtatPriseDeVue.prete);
      // Au viseur, « retour » quitte l'outil.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(EcranPriseDeVue), findsNothing);
    });

    testWidgets('« Reprendre » rouvre le viseur', (tester) async {
      final service = await ouvrir(
        tester,
        photo: PhotoPrise(jpeg: jpeg(), reglages: reel()),
      );
      await prendre(tester);
      await tester.ensureVisible(find.text('Reprendre'));
      await tester.tap(find.text('Reprendre'));
      await tester.pumpAndSettle();
      expect(find.byType(ExamenPhoto), findsNothing);
      expect(service.etat.value, EtatPriseDeVue.prete);
    });

    testWidgets('« RAW ou JPEG ? » : le lien compare les deux, la photo reste '
        'au retour', (tester) async {
      final service = await ouvrir(
        tester,
        photo: PhotoPrise(jpeg: jpeg(), reglages: reel()),
      );
      expect(find.text(textes.pdvRawOuJpeg), findsNothing);
      await prendre(tester);
      expect(find.text(textes.pdvRawOuJpeg), findsOneWidget);
      final lien = find.text(texteVoirAussi(textes, lienRawOuJpeg(textes)));
      await tester.ensureVisible(lien);
      await tester.tap(lien);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(
        tester.widget<EcranRaw>(find.byType(EcranRaw)).prereglage!.etapeRaw,
        EtapeRaw.rawContreJpeg,
      );
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(EcranRaw), findsNothing);
      expect(find.byType(ExamenPhoto), findsOneWidget);
      expect(service.etat.value, EtatPriseDeVue.fermee);
    });

    testWidgets('320 × 640, texte ×2 : « RAW ou JPEG ? » s’atteint en '
        'défilant', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await ouvrir(
        tester,
        taille: const Size(320, 640),
        photo: PhotoPrise(jpeg: jpeg(), reglages: reel()),
      );
      await prendre(tester);
      final lien = find.text(texteVoirAussi(textes, lienRawOuJpeg(textes)));
      await tester.scrollUntilVisible(
        lien,
        200,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      expect(tester.getRect(lien).right, lessThanOrEqualTo(320));
      expect(tester.takeException(), isNull);
    });

    testWidgets('sans réglages : photo seule et message', (tester) async {
      await ouvrir(tester, photo: PhotoPrise(jpeg: jpeg(reglages: false)));
      await prendre(tester);
      expect(find.text(textes.pdvReglagesInconnus), findsOneWidget);
      expect(find.byType(ExamenPhoto), findsNothing);
    });

    testWidgets('sans réglages : la photo s’enregistre quand même (E2)', (
      tester,
    ) async {
      final recus = ecouterGalerie(tester);
      final photo = PhotoPrise(jpeg: jpeg(reglages: false));
      await ouvrir(tester, photo: photo);
      await prendre(tester);
      expect(find.text('Partager'), findsOneWidget);
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(recus.single.$1, startsWith('Phanelie_photo_'));
      expect(recus.single.$2, photo.jpeg);
    });

    for (final MapEntry(key: nom, value: theme) in themes.entries) {
      testWidgets('petit écran : pas de débordement ($nom)', (tester) async {
        await ouvrir(
          tester,
          theme: theme,
          petit: true,
          photo: PhotoPrise(jpeg: jpeg(), reglages: reel()),
        );
        await prendre(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('outil Exposition : bouton « Essayer avec l’appareil photo »', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    PreferencesExposition.instance.reinitialiser();
    tester.view
      ..physicalSize = const Size(800, 3000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppliTest(theme: themes['jour'], home: const EcranExposition()),
    );
    await tester.pumpAndSettle();
    expect(find.text(textes.essayerPhoto), findsOneWidget);
  });

  testWidgets('outil Exposition avec ND8 : filtre transmis à la Prise de vue', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    PreferencesExposition.instance.reinitialiser();
    tester.view
      ..physicalSize = const Size(800, 3000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppliTest(theme: themes['jour'], home: const EcranExposition()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('ND8'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(textes.essayerPhoto));
    await tester.tap(find.text(textes.essayerPhoto));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final ecran = tester.widget<EcranPriseDeVue>(find.byType(EcranPriseDeVue));
    expect((ecran.ouverture, ecran.vitesse, ecran.filtreNd), (15, 24, 9));
  });
}
