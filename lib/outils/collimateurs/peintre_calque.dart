// Ce que partagent les scènes dessinées de l'outil « Collimateurs et mise au
// point » : la base des peintres, leurs pinceaux et leurs tracés.

import 'package:flutter/material.dart';

import 'vue_trois_plans.dart';

/// Un plan d'une scène, dessiné dans un repère où la hauteur du cadre vaut 1
/// (x va donc de 0 à 1,5 dans un cadre 3:2). Ce qui touche un bord du cadre
/// se prolonge de [debord] au-delà, dans le fond perdu.
abstract class PeintreCalque extends CustomPainter {
  const PeintreCalque();

  void dessiner(Canvas canvas);

  @override
  void paint(Canvas canvas, Size size) {
    const fondPerdu = VueTroisPlans.fondPerdu;
    final marge = size.width * fondPerdu / (1 + 2 * fondPerdu);
    canvas
      ..save()
      ..translate(marge, marge)
      ..scale(size.height - 2 * marge);
    dessiner(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(PeintreCalque ancien) => false;
}

/// Fond perdu d'un cadre 3:2 (0,07 × 1,5), arrondi au-dessus.
const double debord = 0.11;

Paint plein(int couleur) => Paint()..color = Color(couleur);

Paint trait(int couleur, double largeur) => Paint()
  ..color = Color(couleur)
  ..style = PaintingStyle.stroke
  ..strokeWidth = largeur
  ..strokeCap = StrokeCap.round;

/// Arc de [a] à [b], tiré vers [c].
Path arc(Offset a, Offset c, Offset b) => Path()
  ..moveTo(a.dx, a.dy)
  ..quadraticBezierTo(c.dx, c.dy, b.dx, b.dy);

Rect ovale(double x, double y, double rx, double ry) =>
    Rect.fromCenter(center: Offset(x, y), width: 2 * rx, height: 2 * ry);

/// Réunit des traits courts en un seul tracé. Sous Android, la scène est
/// redessinée à chaque rafraîchissement de l'écran : des centaines de traits
/// posés un par un feraient saccader le défilement de la page.
Path traits(Iterable<(Offset, Offset)> segments) {
  final trace = Path();
  for (final (a, b) in segments) {
    trace
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy);
  }
  return trace;
}

/// Réunit de même des taches rondes.
Path taches(Iterable<Rect> ovales) {
  final trace = Path();
  ovales.forEach(trace.addOval);
  return trace;
}

/// Points et directions répartis le long de [trace].
Iterable<(double, Offset, Offset)> leLong(Path trace, int n) sync* {
  final mesure = trace.computeMetrics().first;
  for (var i = 0; i <= n; i++) {
    final t = mesure.getTangentForOffset(mesure.length * i / n)!;
    yield (i / n, t.position, t.vector);
  }
}
