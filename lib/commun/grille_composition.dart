import 'package:flutter/material.dart';

/// Longueur d'un tiret de la grille, en dp.
const double longueurTiret = 6;

/// Espace entre deux tirets de la grille, en dp.
const double espaceTiret = 4;

/// Grille des tiers posée sur une image (viseur de la Prise de vue) :
/// deux lignes verticales et deux horizontales au trait fin pointillé,
/// claires et ombrées pour rester visibles sur tous les sujets. N'intercepte
/// aucun geste.
///
/// Les points forts en couleur accent de la charte sont propres à l'outil
/// Cadrage et composition (`Recadreur`), qui connaît le point d'intérêt.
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
  void paint(Canvas canvas, Size size) {
    final ombre = Paint()
      ..color = Colors.black.withValues(alpha: 0.35)
      ..strokeWidth = 2;
    final trait = Paint()
      ..color = Colors.white.withValues(alpha: 0.8)
      ..strokeWidth = 1;
    for (final f in const [1 / 3, 2 / 3]) {
      final x = size.width * f, y = size.height * f;
      for (final p in [ombre, trait]) {
        _pointilles(canvas, Offset(x, 0), Offset(x, size.height), p);
        _pointilles(canvas, Offset(0, y), Offset(size.width, y), p);
      }
    }
  }

  /// Segment horizontal ou vertical de [a] à [b] en tirets.
  static void _pointilles(Canvas canvas, Offset a, Offset b, Paint p) {
    final longueur = (b - a).distance;
    if (longueur == 0) return;
    final pas = (b - a) / longueur;
    for (var d = 0.0; d < longueur; d += longueurTiret + espaceTiret) {
      final fin = d + longueurTiret < longueur ? d + longueurTiret : longueur;
      canvas.drawLine(a + pas * d, a + pas * fin, p);
    }
  }

  @override
  bool shouldRepaint(PeintreGrille ancien) => false;
}
