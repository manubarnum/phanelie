import 'package:flutter/material.dart';

/// Longueur d'un tiret de la grille, en dp.
const double longueurTiret = 4;

/// Espace entre deux tirets de la grille, en dp.
const double espaceTiret = 4;

/// Grille des tiers posée sur une image (viseur de la Prise de vue).
/// N'intercepte aucun geste.
///
/// Le recadreur de l'outil Cadrage et composition dessine la même grille
/// dans son cadre (`dessinerGrille`) ; ses points forts en couleur accent
/// lui sont propres, car lui seul connaît le point d'intérêt.
class GrilleComposition extends StatelessWidget {
  const GrilleComposition({super.key});

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: ExcludeSemantics(
        child: CustomPaint(painter: PeintreGrille(), size: Size.infinite),
      ),
    );
  }
}

/// Dessin de la grille des tiers.
class PeintreGrille extends CustomPainter {
  const PeintreGrille();

  @override
  void paint(Canvas canvas, Size size) =>
      dessinerGrille(canvas, Offset.zero & size);

  @override
  bool shouldRepaint(PeintreGrille ancien) => false;
}

/// Dessine la grille des tiers dans [zone] : deux lignes verticales et deux
/// horizontales en tirets blancs, cernés de noir pour rester lisibles sur le
/// ciel comme sur la roche. Seule grille de l'appli (viseur et recadreur).
void dessinerGrille(Canvas canvas, Rect zone) {
  final cerne = Paint()
    ..color = Colors.black.withValues(alpha: 0.5)
    ..strokeWidth = 3;
  final tiret = Paint()
    ..color = Colors.white.withValues(alpha: 0.85)
    ..strokeWidth = 1;
  for (final f in const [1 / 3, 2 / 3]) {
    final x = zone.left + zone.width * f, y = zone.top + zone.height * f;
    for (final p in [cerne, tiret]) {
      _pointilles(canvas, Offset(x, zone.top), Offset(x, zone.bottom), p);
      _pointilles(canvas, Offset(zone.left, y), Offset(zone.right, y), p);
    }
  }
}

/// Segment horizontal ou vertical de [a] à [b] en tirets.
void _pointilles(Canvas canvas, Offset a, Offset b, Paint p) {
  final longueur = (b - a).distance;
  if (longueur == 0) return;
  final pas = (b - a) / longueur;
  for (var d = 0.0; d < longueur; d += longueurTiret + espaceTiret) {
    final fin = d + longueurTiret < longueur ? d + longueurTiret : longueur;
    canvas.drawLine(a + pas * d, a + pas * fin, p);
  }
}
