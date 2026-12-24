import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/collimateurs.dart';
import 'package:phanelie/commun/viseur_collimateurs.dart';
import 'package:phanelie/theme/couleurs.dart';

import 'aide_widgets.dart';

const accent = Color(0xFF7A5579);

/// Un viseur de 300 dp de large, et les collimateurs choisis.
Future<List<int>> poser(
  WidgetTester tester, {
  double rapport = 1.5,
  int collimateur = collimateurCentral,
  bool reglable = true,
}) async {
  final choisis = <int>[];
  await tester.pumpWidget(
    enveloppe(
      Center(
        child: SizedBox(
          width: 300,
          child: ViseurCollimateurs(
            rapport: rapport,
            allumes: const {1, 4},
            collimateur: collimateur,
            libelle: 'Une scène',
            valeur: 'valeur $collimateur',
            valeurPour: (i) => 'valeur $i',
            onCollimateur: reglable ? choisis.add : null,
            child: const ColoredBox(color: Colors.green),
          ),
        ),
      ),
    ),
  );
  return choisis;
}

/// Le réglage du viseur, dans l'arbre lu par TalkBack.
SemanticsNode reglage() =>
    find.semantics.byLabel(ViseurCollimateurs.nom).evaluate().single;

void main() {
  final viseur = find.byType(ViseurCollimateurs);

  for (final rapport in [1.5, 2 / 3]) {
    testWidgets('rapport ${rapport.toStringAsFixed(2)} : toucher un '
        'collimateur, ou près de lui, le choisit', (tester) async {
      final choisis = await poser(tester, rapport: rapport);
      final cadre = tester.getRect(viseur);
      expect(cadre.width / cadre.height, closeTo(rapport, 0.001));
      for (final c in collimateurs) {
        final centre =
            cadre.topLeft + Offset(c.x * cadre.width, c.y * cadre.height);
        await tester.tapAt(centre);
        await tester.tapAt(centre + const Offset(6, -5));
      }
      expect(choisis, [
        for (var i = 0; i < collimateurs.length; i++) ...[i, i],
      ]);
      choisis.clear();
      await tester.tapAt(cadre.topLeft + const Offset(20, 2));
      // Le rapport compte : en hauteur, le plus proche du coin est « haut ».
      expect(choisis, [rapport > 1 ? 3 : 0]);
    });
  }

  testWidgets('TalkBack : réglable, d’un collimateur au suivant, sans action '
      '« toucher » ; l’image est décrite à part', (tester) async {
    final semantique = tester.ensureSemantics();
    final choisis = await poser(tester, collimateur: 5);
    expect(
      tester.getSemantics(viseur),
      isSemantics(
        isImage: true,
        isSlider: false,
        label: 'Une scène',
        value: '',
        hasIncreaseAction: false,
      ),
    );
    expect(
      reglage(),
      isSemantics(
        isSlider: true,
        label: 'Viseur',
        value: 'valeur 5',
        increasedValue: 'valeur 6',
        decreasedValue: 'valeur 4',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
        hasTapAction: false,
      ),
    );
    final noeud = find.semantics.byLabel('Viseur');
    tester.semantics.increase(noeud);
    tester.semantics.decrease(noeud);
    expect(choisis, [6, 4]);
    semantique.dispose();
  });

  testWidgets('TalkBack : pas de geste au-delà du premier ni du dernier', (
    tester,
  ) async {
    final semantique = tester.ensureSemantics();
    await poser(tester, collimateur: 0);
    expect(
      reglage(),
      isSemantics(hasIncreaseAction: true, hasDecreaseAction: false),
    );
    await poser(tester, collimateur: collimateurs.length - 1);
    expect(
      reglage(),
      isSemantics(hasIncreaseAction: false, hasDecreaseAction: true),
    );
    semantique.dispose();
  });

  testWidgets('sans choix possible : une image, ni toucher ni réglage', (
    tester,
  ) async {
    final semantique = tester.ensureSemantics();
    final choisis = await poser(tester, reglable: false);
    await tester.tap(viseur);
    expect(choisis, isEmpty);
    expect(
      tester.getSemantics(viseur),
      isSemantics(
        isImage: true,
        isSlider: false,
        label: 'Une scène',
        value: 'valeur 4',
        hasIncreaseAction: false,
        hasDecreaseAction: false,
      ),
    );
    expect(find.semantics.byLabel('Viseur'), findsNothing);
    semantique.dispose();
  });

  test('allumé : plus grand, plus épais et marqué d’un point, sans compter '
      'la couleur', () {
    const taille = Size(300, 200);
    void peindre(Canvas c) => const PeintreCollimateurs(
      allumes: {4},
      accent: accent,
    ).paint(c, taille);
    Rect carre(int i, double cote) => Rect.fromCenter(
      center: Offset(
        collimateurs[i].x * taille.width,
        collimateurs[i].y * taille.height,
      ),
      width: cote,
      height: cote,
    );
    PaintPatternPredicate trace(int i, double cote, double epaisseur) =>
        (methode, arguments) =>
            methode == #drawRect &&
            arguments[0] == carre(i, cote) &&
            (arguments[1] as Paint).strokeWidth == epaisseur;
    expect(peindre, paints..something(trace(0, 12, 1.5)));
    expect(
      peindre,
      paints
        ..something(trace(4, 20, 3))
        ..circle(radius: 4, color: cerneContraste(accent))
        ..circle(radius: 3, color: accent),
    );
    expect(peindre, paintsExactlyCountTimes(#drawCircle, 2));
  });

  test('redessiné si les collimateurs allumés ou la couleur changent', () {
    PeintreCollimateurs peintre(Set<int> allumes, [Color couleur = accent]) =>
        PeintreCollimateurs(allumes: allumes, accent: couleur);
    expect(peintre({1, 4}).shouldRepaint(peintre({4, 1})), isFalse);
    expect(peintre({1}).shouldRepaint(peintre({4})), isTrue);
    expect(peintre({1}).shouldRepaint(peintre({1}, Colors.red)), isTrue);
  });
}
