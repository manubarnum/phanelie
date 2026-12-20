import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../calcul/fiches.dart';
import '../theme/theme.dart';

/// Icône dessinée d'un mode scène, au trait (tracés simples provisoires).
/// Décorative : le nom du mode est toujours écrit à côté.
class IconeModeSceneDessin extends StatelessWidget {
  const IconeModeSceneDessin(this.icone, {super.key, this.taille = 48});

  final IconeModeScene icone;
  final double taille;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(taille),
      painter: PeintreModeScene(icone, context.couleurs.textePrincipal),
    ),
  );
}

class PeintreModeScene extends CustomPainter {
  PeintreModeScene(this.icone, this.couleur);

  final IconeModeScene icone;
  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    final t = size.shortestSide;
    final p = Paint()
      ..color = couleur
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, t / 24)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Offset o(double x, double y) => Offset(x * t, y * t);

    switch (icone) {
      case IconeModeScene.tete:
        canvas.drawCircle(o(.5, .36), t * .2, p);
        canvas.drawArc(
          Rect.fromCenter(center: o(.5, 1), width: t * .8, height: t * .6),
          math.pi,
          math.pi,
          false,
          p,
        );
      case IconeModeScene.montagne:
        canvas.drawPath(
          Path()
            ..moveTo(t * .08, t * .82)
            ..lineTo(t * .4, t * .3)
            ..lineTo(t * .58, t * .58)
            ..lineTo(t * .7, t * .42)
            ..lineTo(t * .92, t * .82)
            ..close(),
          p,
        );
      case IconeModeScene.coureur:
        _bonhomme(canvas, o, p, enCourse: true);
      case IconeModeScene.fleur:
        for (var i = 0; i < 5; i++) {
          final a = i * 2 * math.pi / 5 - math.pi / 2;
          canvas.drawCircle(
            o(.5 + .16 * math.cos(a), .38 + .16 * math.sin(a)),
            t * .1,
            p,
          );
        }
        canvas.drawLine(o(.5, .55), o(.5, .92), p);
      case IconeModeScene.personnageEtoile:
        _bonhomme(canvas, o, p, enCourse: false, decalage: -.12);
        final etoile = Path();
        for (var i = 0; i < 10; i++) {
          final a = i * math.pi / 5 - math.pi / 2;
          final r = i.isEven ? .14 : .06;
          final pt = o(.76 + r * math.cos(a), .24 + r * math.sin(a));
          i == 0 ? etoile.moveTo(pt.dx, pt.dy) : etoile.lineTo(pt.dx, pt.dy);
        }
        canvas.drawPath(etoile..close(), p);
    }
  }

  void _bonhomme(
    Canvas canvas,
    Offset Function(double, double) o,
    Paint p, {
    required bool enCourse,
    double decalage = 0,
  }) {
    final x = .5 + decalage;
    canvas.drawCircle(o(x + .04, .2), p.strokeWidth * 2.5, p);
    canvas.drawLine(o(x, .32), o(x - .04, .6), p);
    if (enCourse) {
      canvas.drawPath(
        Path()
          ..moveTo(o(x - .22, .42).dx, o(x - .22, .42).dy)
          ..lineTo(o(x, .38).dx, o(x, .38).dy)
          ..lineTo(o(x + .18, .5).dx, o(x + .18, .5).dy),
        p,
      );
      canvas.drawLine(o(x - .04, .6), o(x + .2, .76), p);
      canvas.drawLine(o(x + .2, .76), o(x + .14, .92), p);
      canvas.drawLine(o(x - .04, .6), o(x - .22, .9), p);
    } else {
      canvas.drawLine(o(x - .18, .48), o(x + .16, .48), p);
      canvas.drawLine(o(x - .04, .6), o(x - .14, .9), p);
      canvas.drawLine(o(x - .04, .6), o(x + .08, .9), p);
    }
  }

  @override
  bool shouldRepaint(PeintreModeScene ancien) =>
      ancien.icone != icone || ancien.couleur != couleur;
}
