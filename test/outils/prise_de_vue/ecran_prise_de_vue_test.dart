import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:phanelie/calcul/prise_de_vue.dart';
import 'package:phanelie/commun/bouton_essayer_photo.dart';
import 'package:phanelie/commun/curseur_gradue.dart';
import 'package:phanelie/commun/grille_composition.dart';
import 'package:phanelie/outils/exposition/ecran_exposition.dart';
import 'package:phanelie/outils/exposition/preferences_exposition.dart';
import 'package:phanelie/outils/prise_de_vue/atelier_simulation.dart';
import 'package:phanelie/outils/prise_de_vue/detourage.dart';
import 'package:phanelie/outils/prise_de_vue/ecran_prise_de_vue.dart';
import 'package:phanelie/outils/prise_de_vue/examen_photo.dart';
import 'package:phanelie/outils/prise_de_vue/service_prise_de_vue.dart';
import 'package:phanelie/outils/prise_de_vue/textes_prise_de_vue.dart';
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
  FauxService(this.auDemarrage, {this.photo});

  final EtatPriseDeVue auDemarrage;
  final PhotoPrise? photo;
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
  Future<PhotoPrise> prendre() async => photo ?? (throw StateError('échec'));
}

/// Atelier sans isolate ni ML Kit : l'aperçu est la photo elle-même.
class FauxAtelier extends AtelierSimulation {
  FauxAtelier(PhotoPrise p) : super(jpeg: p.jpeg, rafale: p.rafale);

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
  Future<Uint8List> pleineDefinition(ParametresSimulation p) async => this.jpeg;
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
    MaterialApp(
      theme: theme ?? themes['jour'],
      home: EcranPriseDeVue(
        service: service,
        origine: origine,
        ouverture: ouverture,
        vitesse: vitesse,
        filtreNd: filtreNd,
        atelier: FauxAtelier.new,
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
        find.text(messageEtatPriseDeVue(EtatPriseDeVue.refusee)!),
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

    testWidgets('échec de la prise : message', (tester) async {
      await ouvrir(tester);
      await tester.tap(find.bySemanticsLabel('Prendre la photo'));
      await tester.pump();
      expect(find.text(messagePriseEchec), findsOneWidget);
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
        expect(find.text('SIMULATION'), findsOneWidget);
        expect(
          find.text('Photo prise à ${libelleReglagesPhoto(reel())}'),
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
        find.text(texteOrigine(OrigineReglages.profondeur)),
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
      expect(find.text(texteFiltreNd(9)), findsOneWidget);
      expect(find.text('Même exposition que la photo'), findsOneWidget);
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

    testWidgets('sans réglages : photo seule et message', (tester) async {
      await ouvrir(tester, photo: PhotoPrise(jpeg: jpeg(reglages: false)));
      await prendre(tester);
      expect(find.text(reglagesInconnus), findsOneWidget);
      expect(find.byType(ExamenPhoto), findsNothing);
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
      MaterialApp(theme: themes['jour'], home: const EcranExposition()),
    );
    await tester.pumpAndSettle();
    expect(find.text(BoutonEssayerPhoto.libelle), findsOneWidget);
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
      MaterialApp(theme: themes['jour'], home: const EcranExposition()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('ND8'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(BoutonEssayerPhoto.libelle));
    await tester.tap(find.text(BoutonEssayerPhoto.libelle));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final ecran = tester.widget<EcranPriseDeVue>(find.byType(EcranPriseDeVue));
    expect((ecran.ouverture, ecran.vitesse, ecran.filtreNd), (15, 24, 9));
  });
}
