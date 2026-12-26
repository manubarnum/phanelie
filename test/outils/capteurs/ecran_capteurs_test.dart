import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/capteurs.dart';
import 'package:phanelie/calcul/objectifs.dart';
import 'package:phanelie/calcul/prereglage.dart';
import 'package:phanelie/outils/capteurs/ecran_capteurs.dart';
import 'package:phanelie/outils/capteurs/photo_capteurs.dart';
import 'package:phanelie/outils/capteurs/visuels_capteurs.dart';
import 'package:phanelie/outils/profondeur_champ/ecran_profondeur_champ.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../commun/aide_widgets.dart';

const ins = '\u00A0';

/// Gluon après la barre de « f/8 » : pas de retour à la ligne.
const gluon = '\u2060';

Future<List<ObjectifTelephone>> aucunObjectif() async => const [];

Future<List<ObjectifTelephone>> deuxObjectifs() async => const [
  ObjectifTelephone(
    focaleMm: 6.9,
    largeurMm: 9.8,
    hauteurMm: 7.4,
    principal: true,
  ),
  ObjectifTelephone(
    focaleMm: 2.2,
    largeurMm: 3.6,
    hauteurMm: 2.7,
    sens: SensObjectif.avant,
  ),
];

Future<void> ouvrir(
  WidgetTester tester, {
  Prereglage? prereglage,
  ThemeData? theme,
  Future<List<ObjectifTelephone>> Function() objectifs = aucunObjectif,
  bool grand = true,
}) async {
  if (grand) {
    tester.view
      ..physicalSize = const Size(800, 3000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  await tester.pumpWidget(
    AppliTest(
      theme: theme ?? themes['jour'],
      home: EcranCapteurs(prereglage: prereglage, objectifs: objectifs),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    testWidgets('départ : APS-C, 50 mm, f/2.8 ($nom)', (tester) async {
      await ouvrir(tester, theme: theme);
      expect(
        find.text(
          'Un 50${ins}mm sur APS-C cadre comme un 75${ins}mm en plein '
          'format.',
        ),
        findsOneWidget,
      );
      expect(find.text('≈${ins}75${ins}mm éq.'), findsOneWidget);
      expect(find.text('f/2.8'), findsOneWidget);
      expect(find.byType(SchemaAngle), findsOneWidget);
      expect(find.byType(CadragePhoto), findsOneWidget);
      expect(find.image(AssetImage(photoCapteurs.chemin)), findsOneWidget);
      expect(find.text(photoCapteurs.credit(textes)), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          RegExp(
            '^Cadrage d’un 50${ins}mm sur APS-C sur la photo$ins: Un arbre',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('floute l’arrière-plan comme f/${gluon}4'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('petit écran, sans débordement ($nom)', (tester) async {
      petitEcran(tester);
      await ouvrir(
        tester,
        theme: theme,
        grand: false,
        objectifs: deuxObjectifs,
      );
      await tester.drag(find.byType(ListView).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('changer de boîtier garde l’objectif : le cadre change '
      '(décision 9)', (tester) async {
    await ouvrir(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Plein format'));
    await tester.pumpAndSettle();
    // Le même 50 mm, derrière un plus grand capteur.
    expect(find.text('50${ins}mm'), findsWidgets);
    expect(
      find.textContaining('Le plein format sert de référence'),
      findsWidgets,
    );
  });

  testWidgets('APS-C → Micro 4/3 → APS-C → Smartphone → APS-C : toujours '
      '50 mm (décision 9)', (tester) async {
    await ouvrir(tester);
    Future<void> capteur(String nom) async {
      await tester.tap(find.widgetWithText(ChoiceChip, nom));
      await tester.pumpAndSettle();
    }

    for (final nom in ['Micro 4/3', 'APS-C', 'Smartphone', 'APS-C']) {
      await capteur(nom);
      if (nom != 'Smartphone') {
        expect(find.text('50${ins}mm'), findsWidgets, reason: nom);
      }
    }
    // Module changé sur le téléphone : au retour, le même cadrage.
    await capteur('Smartphone');
    await tester.tap(find.byTooltip('Focale plus courte'));
    await tester.pumpAndSettle();
    expect(find.text('4,8${ins}mm'), findsOneWidget);
    await capteur('APS-C');
    // 4,8 mm sur le téléphone ≈ 26 mm éq. → 18 mm sur APS-C (27 mm éq.).
    expect(find.text('18${ins}mm'), findsWidgets);
  });

  testWidgets('smartphone : les modules du téléphone', (tester) async {
    await ouvrir(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Smartphone'));
    await tester.pumpAndSettle();
    // 75 mm éq. → le module 13 mm (70 mm éq.) est le plus proche.
    expect(find.text('13${ins}mm'), findsOneWidget);
    await tester.tap(find.byTooltip('Focale plus courte'));
    await tester.pumpAndSettle();
    expect(find.text('4,8${ins}mm'), findsOneWidget);
  });

  testWidgets('préréglage : capteur, focale équivalente, ouverture', (
    tester,
  ) async {
    await ouvrir(
      tester,
      prereglage: const Prereglage(
        capteur: CapteurId.micro43,
        focaleEqMm: 50,
        ouverture: 15,
      ),
    );
    // 50 mm éq. sur Micro 4/3 : le 25 mm (décision 10).
    expect(find.text('25${ins}mm'), findsWidgets);
    expect(find.text('f/8'), findsOneWidget);
  });

  testWidgets('le lien ouvre la profondeur de champ avec ces réglages', (
    tester,
  ) async {
    await ouvrir(tester);
    await tester.ensureVisible(find.text('Voir la profondeur de champ'));
    await tester.tap(find.text('Voir la profondeur de champ'));
    await tester.pumpAndSettle();
    expect(find.byType(EcranProfondeurChamp), findsOneWidget);
    expect(find.text('50${ins}mm'), findsOneWidget);
    expect(find.text('f/2.8'), findsOneWidget);
  });

  testWidgets('APS-C à 12 mm éq. : le lien dit « à partir de 14 mm », et '
      'l’outil s’y ouvre (E6)', (tester) async {
    await ouvrir(
      tester,
      prereglage: const Prereglage(
        capteur: CapteurId.apscNikon,
        focaleEqMm: 12,
      ),
    );
    final lien = find.text(
      'Voir la profondeur de champ (à partir de 14${ins}mm)',
    );
    await tester.ensureVisible(lien);
    await tester.tap(lien);
    await tester.pumpAndSettle();
    expect(find.byType(EcranProfondeurChamp), findsOneWidget);
    expect(find.text('14${ins}mm'), findsOneWidget);
  });

  testWidgets('TalkBack : une seule région vivante, la phrase ; pastilles '
      'titrées « Capteur » (E7, § 7)', (tester) async {
    final semantique = tester.ensureSemantics();
    await ouvrir(tester);
    final vivantes = find.semantics.byPredicate(
      (n) => n.flagsCollection.isLiveRegion,
    );
    expect(vivantes, findsOne);
    final annonce = vivantes.evaluate().single.label;
    expect(annonce, startsWith('Un 50${ins}mm sur APS-C'));
    expect(annonce, isNot(contains('Angle de champ')));
    expect(find.semantics.byLabel('Capteur'), findsOne);
    semantique.dispose();
  });

  testWidgets('carte du téléphone masquée sans objectif', (tester) async {
    await ouvrir(tester);
    expect(find.text('Votre téléphone'), findsNothing);
  });

  testWidgets('carte du téléphone avec ses objectifs', (tester) async {
    await ouvrir(tester, objectifs: deuxObjectifs);
    expect(find.text('Votre téléphone'), findsOneWidget);
    expect(find.text('Principal'), findsOneWidget);
    expect(find.text('Caméra avant'), findsOneWidget);
  });

  testWidgets('réinitialiser revient au départ', (tester) async {
    await ouvrir(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Micro 4/3'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Revenir aux réglages de départ'));
    await tester.pumpAndSettle();
    expect(find.text('≈${ins}75${ins}mm éq.'), findsOneWidget);
  });

  testWidgets('traits fins : les autres boîtiers, jamais le téléphone (E3)', (
    tester,
  ) async {
    await ouvrir(tester);
    RenderObject dessin() => tester.renderObject(
      find.descendant(
        of: find.byType(CadragePhoto),
        matching: find.byType(CustomPaint),
      ),
    );
    // APS-C : 4 autres boîtiers en traits fins, le cadre choisi et le fond
    // de son nom.
    expect(dessin(), paintsExactlyCountTimes(#drawRect, 6));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Smartphone'));
    await tester.pumpAndSettle();
    expect(dessin(), paintsExactlyCountTimes(#drawRect, 2));
    expect(find.textContaining('Traits fins'), findsNothing);
  });

  test('le cadre dépasse la scène sous 24 mm éq.', () {
    final pf = capteurParId(CapteurId.pleinFormat);
    expect(CadragePhoto.depasse(24, pf), isFalse);
    expect(CadragePhoto.depasse(20, pf), isTrue);
  });

  testWidgets('aucun TextPainter laissé sans dispose() (cadrage)', (
    tester,
  ) async {
    final vivants = suivreTextPainters();
    await ouvrir(tester);
    await tester.pumpWidget(const SizedBox());
    expect(vivants, isEmpty);
  });

  testWidgets('360 × 640 : la photo entière visible sans défiler (E2)', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Polices de l'appli : mesure proche d'un vrai téléphone. Dernier test
    // du fichier, car elles restent chargées.
    await chargerPolices(tester);
    await ouvrir(tester, grand: false);
    final photo = tester.getRect(find.byType(CadragePhoto));
    final liste = tester.getRect(find.byType(ListView).first);
    expect(photo.top, greaterThanOrEqualTo(liste.top));
    expect(photo.bottom, lessThanOrEqualTo(liste.bottom));
    // Le schéma de l'angle vient après.
    expect(
      tester.getRect(find.byType(SchemaAngle, skipOffstage: false)).top,
      greaterThan(photo.bottom),
    );
  });
}
