import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/outils/collimateurs/scenes_dessinees.dart';
import 'package:phanelie/outils/collimateurs/vue_trois_plans.dart';

/// Moitié droite blanche : un bord franc au milieu du cadre.
class _MoitieBlanche extends PeintreCalque {
  const _MoitieBlanche();

  @override
  void dessiner(Canvas canvas) => canvas.drawRect(
    const Rect.fromLTRB(0.75, 0, 1.5, 1),
    Paint()..color = Colors.white,
  );
}

/// Affiche [vue] en 300 × 200 dp sur fond noir, à [decalage] dp du coin, et
/// renvoie la composante rouge des pixels.
Future<int Function(double x, double y)> peindre(
  WidgetTester tester,
  Widget vue, {
  double decalage = 0,
}) async {
  tester.view
    ..physicalSize = const Size(320, 220)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cle = GlobalKey();
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        key: cle,
        child: ColoredBox(
          color: Colors.black,
          child: Stack(
            children: [
              Positioned(
                left: decalage,
                top: decalage,
                width: 300,
                height: 200,
                child: vue,
              ),
            ],
          ),
        ),
      ),
    ),
  );
  late ByteData pixels;
  await tester.runAsync(() async {
    final rendu =
        cle.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await rendu.toImage();
    pixels = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    image.dispose();
  });
  return (x, y) => pixels.getUint8((y.round() * 320 + x.round()) * 4);
}

void main() {
  const rouge = ColoredBox(color: Color(0xFFFF0000));
  const vert = ColoredBox(color: Color(0xFF00FF00));
  const bleu = ColoredBox(color: Color(0xFF0000FF));

  testWidgets('le plus proche par-dessus ; flou proportionnel à la largeur, '
      'coupé quand il ne se verrait pas', (tester) async {
    await peindre(
      tester,
      const VueTroisPlans(
        calques: [rouge, vert, bleu],
        // Écarts types de 3 dp, 0 et 0,075 dp à 300 dp de large.
        taches: [0.04, 0, 0.001],
      ),
    );
    final calques = tester
        .widgetList<ImageFiltered>(find.byType(ImageFiltered))
        .toList();
    // Du fond vers l'avant.
    expect([for (final c in calques) c.child], [bleu, vert, rouge]);
    expect([for (final c in calques) c.enabled], [false, false, true]);
    expect(
      calques.last.imageFilter,
      ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3, tileMode: TileMode.decal),
    );
  });

  testWidgets('le bord de l’image flouée ne laisse pas voir la page ; rien '
      'ne dépasse du cadre', (tester) async {
    for (final decalage in [0.0, 0.4, 0.7]) {
      final rouge = await peindre(
        tester,
        const VueTroisPlans(
          calques: [ColoredBox(color: Colors.white)],
          taches: [0.1],
        ),
        decalage: decalage,
      );
      for (final (x, y) in [(150.0, 3.0), (3.0, 100.0), (296.0, 100.0)]) {
        expect(rouge(x, y), greaterThan(250), reason: '$decalage : $x, $y');
      }
      // Le fond perdu, lui, est coupé.
      expect(rouge(150, 202 + decalage), 0, reason: '$decalage');
      expect(rouge(302 + decalage, 100), 0, reason: '$decalage');
    }
  });

  testWidgets('un dessin qui n’occupe qu’une partie du calque se fond '
      'jusqu’à ses bords', (tester) async {
    final rouge = await peindre(
      tester,
      const VueTroisPlans(
        calques: [CustomPaint(painter: _MoitieBlanche())],
        taches: [0.1],
      ),
    );
    // Écart type de 7,5 dp : la moitié au bord, presque rien à 2 écarts types.
    expect(rouge(150, 100), closeTo(128, 12));
    expect(rouge(158, 100), inInclusiveRange(190, 235));
    expect(rouge(142, 100), inInclusiveRange(20, 65));
    expect(rouge(120, 100), lessThan(5));
  });
}
