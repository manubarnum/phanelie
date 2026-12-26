import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/mots_entiers.dart';

/// Dans ces tests, chaque caractère mesure 20 × 20.
const _style = TextStyle(fontSize: 20, height: 1);

Future<void> _poser(WidgetTester tester, Widget enfant, double largeur) =>
    tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: largeur, child: enfant),
        ),
      ),
    );

void main() {
  final texte = find.byType(RichText);
  RenderParagraph paragraphe(WidgetTester t) => t.renderObject(texte);

  testWidgets('un texte qui tient garde sa taille, même sur deux lignes', (
    tester,
  ) async {
    await _poser(
      tester,
      const MotsEntiers(child: Text('six lettres', style: _style)),
      150,
    );
    expect(tester.getRect(texte).height, 40);
    expect(tester.getSize(find.byType(MotsEntiers)).height, 40);
  });

  testWidgets('un mot trop long est réduit à la largeur, sans être coupé', (
    tester,
  ) async {
    await _poser(
      tester,
      const MotsEntiers(child: Text('un déclenchement', style: _style)),
      140,
    );
    // « déclenchement » : 13 caractères, 260 de large, réduits à 140.
    final boites = paragraphe(tester).getBoxesForSelection(
      const TextSelection(baseOffset: 3, extentOffset: 16),
    );
    expect(boites, hasLength(1));
    final rect = tester.getRect(texte);
    expect(rect.width, lessThanOrEqualTo(140.5));
    // Deux lignes, à l'échelle 140 / 260.
    expect(rect.height, closeTo(40 * 140 / 260, 0.5));
    expect(
      tester.getSize(find.byType(MotsEntiers)).height,
      closeTo(40 * 140 / 260, 0.5),
    );
  });

  testWidgets('les tableaux et les hauteurs égales restent mesurables', (
    tester,
  ) async {
    await _poser(
      tester,
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Table(
                defaultVerticalAlignment: TableCellVerticalAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: const [
                  TableRow(
                    children: [
                      MotsEntiers(child: Text('déclenchement', style: _style)),
                      Text('f/8', style: _style),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      200,
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(MotsEntiers)).height,
      closeTo(20 * 100 / 260, 0.5),
    );
  });

  testWidgets('un appui sur le texte réduit arrive au bon endroit', (
    tester,
  ) async {
    var appuis = 0;
    await _poser(
      tester,
      MotsEntiers(
        child: GestureDetector(
          onTap: () => appuis++,
          child: const Text('déclenchement', style: _style),
        ),
      ),
      130,
    );
    await tester.tapAt(const Offset(125, 5));
    expect(appuis, 1);
  });
}
