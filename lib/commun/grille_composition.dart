import 'package:flutter/material.dart';

/// Grille des tiers posée sur une image (viseur de la Prise de vue) :
/// deux lignes verticales et deux horizontales, claires et ombrées pour
/// rester visibles sur tous les sujets. N'intercepte aucun geste.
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
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
        canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
      }
    }
  }

  @override
  bool shouldRepaint(PeintreGrille ancien) => false;
}
