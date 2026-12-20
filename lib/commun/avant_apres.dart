import 'package:flutter/material.dart';

import '../theme/theme.dart';
import 'format_nombres.dart';

/// Comparaison avant / après : l'image « avant » à gauche du séparateur,
/// l'image « après » à droite. Le séparateur se déplace au doigt (ou par les
/// gestes d'ajustement de TalkBack) ; l'appui long montre l'image d'origine
/// entière.
class AvantApres extends StatefulWidget {
  const AvantApres({
    super.key,
    required this.avant,
    required this.apres,
    required this.description,
    this.rapport = 3 / 2,
  });

  final Widget avant, apres;

  /// Ce que montre la comparaison, pour TalkBack.
  final String description;

  /// Largeur / hauteur des deux images.
  final double rapport;

  @override
  State<AvantApres> createState() => _AvantApresState();
}

class _AvantApresState extends State<AvantApres> {
  /// Position du séparateur, de 0 (tout « après ») à 1 (tout « avant »).
  double _position = 0.5;
  bool _origine = false;

  void _placer(double position) =>
      setState(() => _position = position.clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final position = _origine ? 1.0 : _position;
    final pourcent = (_position * 100).round();
    return Semantics(
      container: true,
      slider: true,
      label: 'Avant / après$espaceInsecable: ${widget.description}',
      value: '$pourcent % avant',
      increasedValue: '${(_position * 100 + 10).clamp(0, 100).round()} % avant',
      decreasedValue: '${(_position * 100 - 10).clamp(0, 100).round()} % avant',
      onIncrease: () => _placer(_position + 0.1),
      onDecrease: () => _placer(_position - 0.1),
      child: AspectRatio(
        aspectRatio: widget.rapport,
        child: LayoutBuilder(
          builder: (context, contraintes) {
            final largeur = contraintes.maxWidth;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragUpdate: (d) =>
                  _placer(d.localPosition.dx / largeur),
              onTapUp: (d) => _placer(d.localPosition.dx / largeur),
              onLongPressStart: (_) => setState(() => _origine = true),
              onLongPressEnd: (_) => setState(() => _origine = false),
              child: ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(rayonCarte),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      widget.apres,
                      ClipRect(clipper: _Gauche(position), child: widget.avant),
                      Positioned(
                        left: largeur * position - 1,
                        top: 0,
                        bottom: 0,
                        child: Container(width: 2, color: Colors.white),
                      ),
                      Positioned(
                        left: largeur * position - zoneTactileMin / 2,
                        top: 0,
                        bottom: 0,
                        child: Center(
                          child: Container(
                            width: zoneTactileMin,
                            height: zoneTactileMin,
                            decoration: BoxDecoration(
                              color: c.surface,
                              shape: BoxShape.circle,
                              border: Border.all(color: c.accent, width: 2),
                            ),
                            child: Icon(
                              Icons.compare_arrows,
                              color: c.textePrincipal,
                            ),
                          ),
                        ),
                      ),
                      if (position > 0.05)
                        const Positioned(
                          left: espace8,
                          top: espace8,
                          child: _Etiquette('Avant'),
                        ),
                      if (position < 0.95)
                        const Positioned(
                          right: espace8,
                          top: espace8,
                          child: _Etiquette('Après'),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Gauche extends CustomClipper<Rect> {
  _Gauche(this.position);

  final double position;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * position, size.height);

  @override
  bool shouldReclip(_Gauche ancien) => ancien.position != position;
}

class _Etiquette extends StatelessWidget {
  const _Etiquette(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: espace8, vertical: 2),
      decoration: BoxDecoration(
        color: c.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(rayonCarte),
      ),
      child: Text(texte, style: context.styles.legende),
    );
  }
}
