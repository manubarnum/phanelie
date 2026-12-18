import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Nombre de mots au plus d'une annotation.
const int motsAnnotationMax = 6;

/// Direction de la flèche en pointillés d'une [AnnotationCarnet].
enum FlecheAnnotation { aucune, gauche, droite, haut, bas }

/// Note manuscrite (Caveat ≥ 24 sp, couleur accent), avec une flèche en
/// pointillés facultative : « −1 IL ici… ».
///
/// Toujours redondante avec une information présente ailleurs : elle est donc
/// ignorée par TalkBack.
class AnnotationCarnet extends StatelessWidget {
  const AnnotationCarnet(
    this.texte, {
    super.key,
    this.fleche = FlecheAnnotation.aucune,
  }) : assert(texte != '');

  final String texte;
  final FlecheAnnotation fleche;

  /// Nombre de mots de [texte].
  static int compterMots(String texte) =>
      texte.trim().split(RegExp(r'\s+')).where((m) => m.isNotEmpty).length;

  @override
  Widget build(BuildContext context) {
    assert(
      compterMots(texte) <= motsAnnotationMax,
      'Annotation trop longue (≤ $motsAnnotationMax mots) : « $texte »',
    );
    final style = context.styles.annotation;
    final note = Text(texte, style: style);
    if (fleche == FlecheAnnotation.aucune) return ExcludeSemantics(child: note);

    final taille = (style.fontSize ?? 24) * 1.5;
    final horizontale =
        fleche == FlecheAnnotation.gauche || fleche == FlecheAnnotation.droite;
    final dessin = CustomPaint(
      size: horizontale ? Size(taille, taille / 2) : Size(taille / 2, taille),
      painter: PeintreFlecheAnnotation(
        direction: fleche,
        couleur: context.couleurs.accent,
      ),
    );
    final avant =
        fleche == FlecheAnnotation.gauche || fleche == FlecheAnnotation.haut;
    final enfants = avant ? [dessin, note] : [note, dessin];
    return ExcludeSemantics(
      child: horizontale
          // Seul le texte se replie : la flèche garde sa taille.
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (avant) ...[dessin, const SizedBox(width: espace4)],
                Flexible(child: note),
                if (!avant) ...[const SizedBox(width: espace4), dessin],
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                enfants.first,
                const SizedBox(height: espace4),
                enfants.last,
              ],
            ),
    );
  }
}

/// Flèche en pointillés, pointe pleine.
class PeintreFlecheAnnotation extends CustomPainter {
  PeintreFlecheAnnotation({required this.direction, required this.couleur});

  final FlecheAnnotation direction;
  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    final (debut, fin) = switch (direction) {
      FlecheAnnotation.gauche => (
        Offset(size.width, size.height / 2),
        Offset(0, size.height / 2),
      ),
      FlecheAnnotation.droite => (
        Offset(0, size.height / 2),
        Offset(size.width, size.height / 2),
      ),
      FlecheAnnotation.haut => (
        Offset(size.width / 2, size.height),
        Offset(size.width / 2, 0),
      ),
      FlecheAnnotation.bas || FlecheAnnotation.aucune => (
        Offset(size.width / 2, 0),
        Offset(size.width / 2, size.height),
      ),
    };
    final pinceau = Paint()
      ..color = couleur
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final vecteur = fin - debut;
    final longueur = vecteur.distance;
    final unite = vecteur / longueur;
    const tiret = 4.0, vide = 4.0, pointe = 8.0;
    for (var d = 0.0; d < longueur - pointe; d += tiret + vide) {
      final f = d + tiret < longueur - pointe ? d + tiret : longueur - pointe;
      canvas.drawLine(debut + unite * d, debut + unite * f, pinceau);
    }
    final normale = Offset(-unite.dy, unite.dx);
    final base = fin - unite * pointe;
    canvas.drawPath(
      Path()
        ..moveTo(fin.dx, fin.dy)
        ..lineTo((base + normale * 4).dx, (base + normale * 4).dy)
        ..lineTo((base - normale * 4).dx, (base - normale * 4).dy)
        ..close(),
      Paint()..color = couleur,
    );
  }

  @override
  bool shouldRepaint(PeintreFlecheAnnotation ancien) =>
      ancien.direction != direction || ancien.couleur != couleur;
}
