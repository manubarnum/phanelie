import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../calcul/developpement.dart';
import '../langues/langues.dart';
import '../theme/theme.dart';
import 'mots_entiers.dart';

/// Part des pixels dans la classe extrême au-delà de laquelle on signale
/// l'écrêtage : 0,5 %.
const double seuilEcretage = 0.005;

/// Histogramme de luminance au trait (encre le jour, texte clair la nuit).
/// Les zones écrêtées sont signalées aux bords par un repère en couleur,
/// avec icône et libellé (jamais la couleur seule). Les hautes lumières
/// sont contrôlées aussi canal par canal : un ciel bleu ou un coucher de
/// soleil peut être écrêté sur un seul canal. Les ombres, sur la luminance
/// seule : une couleur saturée a un canal à 0 sans être bouchée.
class VueHistogramme extends StatelessWidget {
  const VueHistogramme(this.histogramme, {super.key, this.hauteur = 72});

  final Histogramme histogramme;
  final double hauteur;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final lum = histogramme.luminance;
    final total = lum.fold<int>(0, (a, b) => a + b);
    bool depasse(int n) => total > 0 && n / total > seuilEcretage;
    final ombres = depasse(lum.first);
    final lumieres = [
      lum,
      histogramme.rouge,
      histogramme.vert,
      histogramme.bleu,
    ].any((canal) => depasse(canal.last));
    final t = context.textes;
    return Semantics(
      container: true,
      label: switch ((ombres, lumieres)) {
        (false, false) => t.histogrammeLuNormal,
        (true, false) => t.histogrammeLuOmbres,
        (false, true) => t.histogrammeLuLumieres,
        (true, true) => t.histogrammeLuDeux,
      },
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: hauteur,
              child: CustomPaint(
                painter: PeintreHistogramme(
                  lum,
                  trait: c.textePrincipal,
                  fond: c.surface,
                  ombres: ombres ? c.etatSousExposee : null,
                  lumieres: lumieres ? c.etatSurexposee : null,
                ),
              ),
            ),
            const SizedBox(height: espace4),
            Row(
              children: [
                if (ombres) ...[
                  Icon(
                    Icons.arrow_downward,
                    size: 18,
                    color: c.etatSousExposee,
                  ),
                  Flexible(
                    child: MotsEntiers(
                      child: Text(t.histogrammeOmbres, style: s.legende),
                    ),
                  ),
                ],
                const Spacer(),
                if (lumieres) ...[
                  Flexible(
                    child: MotsEntiers(
                      child: Text(
                        t.histogrammeLumieres,
                        style: s.legende,
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ),
                  Icon(Icons.arrow_upward, size: 18, color: c.etatSurexposee),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class PeintreHistogramme extends CustomPainter {
  PeintreHistogramme(
    this.classes, {
    required this.trait,
    required this.fond,
    this.ombres,
    this.lumieres,
  }) : assert(classes.length >= 2, 'au moins 2 classes');

  final List<int> classes;
  final Color trait, fond;

  /// Couleur du repère d'écrêtage à gauche / à droite ; `null` = aucun.
  final Color? ombres, lumieres;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(4)),
      Paint()..color = fond,
    );
    // Échelle en racine carrée, normalisée sans les classes extrêmes (leurs
    // pics écraseraient le reste).
    var maxi = 1;
    for (var i = 1; i < classes.length - 1; i++) {
      maxi = math.max(maxi, classes[i]);
    }
    final chemin = Path()..moveTo(0, size.height);
    for (var i = 0; i < classes.length; i++) {
      final x = i / (classes.length - 1) * size.width;
      final y = math.sqrt(math.min(1, classes[i] / maxi));
      chemin.lineTo(x, size.height * (1 - 0.95 * y));
    }
    chemin.lineTo(size.width, size.height);
    canvas.drawPath(chemin, Paint()..color = trait.withValues(alpha: 0.15));
    canvas.drawPath(
      chemin,
      Paint()
        ..color = trait
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    const bande = 5.0;
    if (ombres case final o?) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, bande, size.height),
        Paint()..color = o,
      );
    }
    if (lumieres case final l?) {
      canvas.drawRect(
        Rect.fromLTWH(size.width - bande, 0, bande, size.height),
        Paint()..color = l,
      );
    }
  }

  @override
  bool shouldRepaint(PeintreHistogramme ancien) =>
      !identical(ancien.classes, classes) ||
      ancien.trait != trait ||
      ancien.ombres != ombres ||
      ancien.lumieres != lumieres;
}
