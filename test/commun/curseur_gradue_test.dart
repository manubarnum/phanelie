import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/curseur_gradue.dart';
import 'package:phanelie/theme/couleurs.dart';

import 'aide_widgets.dart';

/// Curseur d'ouverture f/8 (index 15 sur 24), cadenas facultatif.
class _Sonde extends StatefulWidget {
  const _Sonde({this.verrouille, this.journal});

  final bool? verrouille;
  final List<String>? journal;

  @override
  State<_Sonde> createState() => _SondeState();
}

class _SondeState extends State<_Sonde> {
  var index = 15;
  late bool? verrouille = widget.verrouille;

  @override
  Widget build(BuildContext context) => CurseurGradue(
    nom: 'Ouverture',
    valeur: 'index $index',
    index: index,
    indexMax: 24,
    aideMoins: 'Plus de lumière',
    aidePlus: 'Moins de lumière',
    onIndex: (i) {
      widget.journal?.add('index $i');
      setState(() => index = i);
    },
    onMoins: index > 0 ? () => setState(() => index--) : null,
    onPlus: index < 24 ? () => setState(() => index++) : null,
    verrouille: verrouille,
    onVerrou: () => setState(() => verrouille = !verrouille!),
    etatVerrouille: 'verrouillée',
  );
}

void main() {
  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    testWidgets(
      'thème $nom : règle, curseur et cadenas aux couleurs du thème',
      (tester) async {
        final c = theme.extension<CouleursPhanelie>()!;
        await tester.pumpWidget(
          enveloppe(const _Sonde(verrouille: true), theme: theme),
        );
        final donnees = SliderTheme.of(tester.element(find.byType(Slider)));
        final regle = donnees.trackShape! as RegleGraduee;
        expect(regle.couleur, c.trait);
        expect(regle.divisions, 24);
        expect(regle.crans, 3);
        expect((donnees.thumbShape! as BarreCurseur).couleur, c.accent);
        expect(
          tester.widget<IconButton>(find.byType(IconButton).last).color,
          c.accent,
        );
        expect(find.text('index 15'), findsOneWidget);
      },
    );
  }

  testWidgets('boutons − et + : un index à la fois, bornés', (tester) async {
    await tester.pumpWidget(enveloppe(const _Sonde()));
    await tester.tap(find.byTooltip('Moins de lumière'));
    await tester.pump();
    expect(find.text('index 16'), findsOneWidget);
    await tester.tap(find.byTooltip('Plus de lumière'));
    await tester.tap(find.byTooltip('Plus de lumière'));
    await tester.pump();
    expect(find.text('index 14'), findsOneWidget);
    expect(find.byIcon(Icons.lock), findsNothing); // pas de cadenas
  });

  testWidgets('glisser sur la piste change l\'index', (tester) async {
    final journal = <String>[];
    await tester.pumpWidget(enveloppe(_Sonde(journal: journal)));
    await tester.drag(find.byType(Slider), const Offset(-1000, 0));
    await tester.pump();
    expect(journal.last, 'index 0');
    expect(find.text('index 0'), findsOneWidget);
  });

  testWidgets('doigt posé 120 ms puis page défilée : index inchangé', (
    tester,
  ) async {
    final journal = <String>[];
    await tester.pumpWidget(
      enveloppe(
        Column(
          children: [
            _Sonde(journal: journal),
            const SizedBox(height: 2000),
          ],
        ),
      ),
    );
    final piste = tester.getRect(find.byType(Slider));
    // Loin du curseur (index 15 sur 24) : un toucher le ferait sauter.
    final geste = await tester.startGesture(
      Offset(piste.left + piste.width * 0.2, piste.center.dy),
    );
    await tester.pump(const Duration(milliseconds: 120));
    await geste.moveBy(const Offset(0, -150));
    await tester.pump();
    await geste.up();
    await tester.pumpAndSettle();
    expect(journal, isEmpty);
    expect(find.text('index 15'), findsOneWidget);
  });

  testWidgets('verrouillé : cadenas fermé, boutons et piste figés', (
    tester,
  ) async {
    await tester.pumpWidget(enveloppe(const _Sonde(verrouille: true)));
    expect(find.byIcon(Icons.lock), findsOneWidget);
    expect(tester.widget<Slider>(find.byType(Slider)).onChanged, isNull);
    await tester.tap(find.byTooltip('Moins de lumière'));
    await tester.pump();
    expect(find.text('index 15'), findsOneWidget);
    final estompes = tester.widgetList<Opacity>(find.byType(Opacity));
    expect(estompes.map((o) => o.opacity), everyElement(opaciteVerrouille));

    await tester.tap(find.byTooltip('Ouverture\u00A0: déverrouiller'));
    await tester.pump();
    expect(find.byIcon(Icons.lock_open), findsOneWidget);
    expect(tester.widget<Slider>(find.byType(Slider)).onChanged, isNotNull);
  });

  testWidgets('TalkBack : « Ouverture f/8, verrouillée », valeur du curseur', (
    tester,
  ) async {
    final poignee = tester.ensureSemantics();
    await tester.pumpWidget(
      enveloppe(
        CurseurGradue(
          nom: 'Ouverture',
          valeur: 'f/8',
          index: 15,
          indexMax: 24,
          aideMoins: 'Plus de lumière',
          aidePlus: 'Moins de lumière',
          onIndex: (_) {},
          onMoins: () {},
          onPlus: () {},
          verrouille: true,
          onVerrou: () {},
          etatVerrouille: 'verrouillée',
        ),
      ),
    );
    expect(find.bySemanticsLabel('Ouverture f/8, verrouillée'), findsOneWidget);
    // Déverrouillé, le curseur lit la valeur et non un pourcentage.
    await tester.pumpWidget(
      enveloppe(
        CurseurGradue(
          nom: 'Ouverture',
          valeur: 'f/8',
          index: 15,
          indexMax: 24,
          aideMoins: 'Plus de lumière',
          aidePlus: 'Moins de lumière',
          onIndex: (_) {},
          onMoins: () {},
          onPlus: () {},
          verrouille: false,
          onVerrou: () {},
          etatVerrouille: 'verrouillée',
        ),
      ),
    );
    expect(find.bySemanticsLabel('Ouverture f/8'), findsOneWidget);
    // Le curseur lit le nom et la valeur, pas un pourcentage.
    expect(find.semantics.byValue('Ouverture f/8'), findsOne);
    poignee.dispose();
  });

  testWidgets('zones tactiles ≥ 48 dp', (tester) async {
    await tester.pumpWidget(enveloppe(const _Sonde(verrouille: false)));
    for (final bouton in tester.widgetList<IconButton>(
      find.byType(IconButton),
    )) {
      final taille = tester.getSize(find.byWidget(bouton));
      expect(taille.width, greaterThanOrEqualTo(48));
      expect(taille.height, greaterThanOrEqualTo(48));
    }
    expect(
      tester.getSize(find.byType(Slider)).height,
      greaterThanOrEqualTo(48),
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  });

  testWidgets('texte agrandi ×2 sur petit écran : aucun débordement', (
    tester,
  ) async {
    petitEcran(tester);
    await tester.pumpWidget(
      enveloppe(const _Sonde(verrouille: false), echelle: 2),
    );
    expect(tester.takeException(), isNull);
  });

  test('une seule valeur (indexMax = 0) : assertion (E10)', () {
    expect(
      () => CurseurGradue(
        nom: 'Ouverture',
        valeur: 'f/8',
        index: 0,
        indexMax: 0,
        aideMoins: 'Plus de lumière',
        aidePlus: 'Moins de lumière',
        onIndex: (_) {},
        onMoins: null,
        onPlus: null,
      ),
      throwsAssertionError,
    );
  });
}
