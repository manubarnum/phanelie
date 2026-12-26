import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Réduit [child], un texte, quand son plus long mot ne tient pas dans la
/// largeur : sans cela, Flutter coupe le mot n'importe où, sans trait
/// d'union. Utile en grande taille de texte, et dans les langues aux mots
/// longs. Le texte passe toujours à la ligne entre les mots. Pas pour un nom
/// de commune : un mot composé compte pour un seul, et serait réduit alors
/// qu'il peut passer à la ligne à ses traits d'union.
class MotsEntiers extends SingleChildRenderObjectWidget {
  const MotsEntiers({super.key, required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenduMotsEntiers();
}

class _RenduMotsEntiers extends RenderProxyBox {
  double _echelle = 1;

  /// Réduction nécessaire pour que le plus long mot tienne en [largeur].
  double _echellePour(double largeur) {
    final mot = child?.getMinIntrinsicWidth(double.infinity) ?? 0;
    return mot > largeur && largeur > 0 ? largeur / mot : 1;
  }

  static BoxConstraints _agrandies(BoxConstraints c, double echelle) =>
      echelle == 1
      ? c
      : BoxConstraints(
          minWidth: c.minWidth / echelle,
          // Sans l'arrondi au-dessus, le mot pourrait manquer de place.
          maxWidth: (c.maxWidth / echelle).ceilToDouble(),
        );

  @override
  double computeMinIntrinsicHeight(double width) => _hauteur(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _hauteur(width);

  double _hauteur(double largeur) {
    final e = _echellePour(largeur);
    return (child?.getMaxIntrinsicHeight(largeur / e) ?? 0) * e;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final e = _echellePour(constraints.maxWidth);
    final taille = child?.getDryLayout(_agrandies(constraints, e)) ?? Size.zero;
    return constraints.constrain(taille * e);
  }

  @override
  double? computeDryBaseline(BoxConstraints constraints, TextBaseline base) {
    final e = _echellePour(constraints.maxWidth);
    final b = child?.getDryBaseline(_agrandies(constraints, e), base);
    return b == null ? null : b * e;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final b = child?.getDistanceToActualBaseline(baseline);
    return b == null ? null : b * _echelle;
  }

  @override
  void performLayout() {
    _echelle = _echellePour(constraints.maxWidth);
    child?.layout(_agrandies(constraints, _echelle), parentUsesSize: true);
    size = constraints.constrain((child?.size ?? Size.zero) * _echelle);
  }

  Matrix4 get _matrice => Matrix4.diagonal3Values(_echelle, _echelle, 1);

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.multiply(_matrice);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: _matrice,
        position: position,
        hitTest: (r, p) => super.hitTestChildren(r, position: p),
      );

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_echelle == 1) {
      layer = null;
      super.paint(context, offset);
    } else {
      layer = context.pushTransform(
        needsCompositing,
        offset,
        _matrice,
        super.paint,
        oldLayer: layer as TransformLayer?,
      );
    }
  }
}

/// Libellé d'une pastille (`ChoiceChip`) ou d'un segment, toujours sur une ligne : trop long
/// pour la largeur, il est réduit au lieu de s'effacer au bord.
class LibellePastille extends StatelessWidget {
  const LibellePastille(this.texte, {super.key, this.semantique});

  final String texte;

  /// Texte lu par TalkBack, s'il diffère.
  final String? semantique;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(texte, semanticsLabel: semantique),
  );
}
