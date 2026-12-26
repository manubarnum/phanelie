import 'package:flutter/material.dart';

import '../langues/langues.dart';
import '../theme/theme.dart';

/// Comparaison avant / après : l'image « avant » à gauche du séparateur,
/// l'image « après » à droite. Le séparateur se déplace au doigt ; l'appui long
/// montre l'image d'origine entière. Avec TalkBack, il se règle comme un
/// curseur, et les images sont décrites à part : sinon, leur description serait
/// relue à chaque réglage.
class AvantApres extends StatefulWidget {
  const AvantApres({
    super.key,
    required this.avant,
    required this.apres,
    required this.description,
    this.rapport = 3 / 2,
    this.etiquetteAvant,
    this.etiquetteApres,
  });

  final Widget avant, apres;

  /// Noms des deux images, affichés sur elles et lus par TalkBack : « Avant »
  /// et « Après » par défaut.
  final String? etiquetteAvant, etiquetteApres;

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
    final t = context.textes;
    final etiquetteAvant = widget.etiquetteAvant ?? t.avantApresAvant;
    final etiquetteApres = widget.etiquetteApres ?? t.avantApresApres;
    String lue(int pourcent) => t.avantApresPosition(
      pourcent: '$pourcent',
      nom: _enPhrase(etiquetteAvant),
    );
    return Semantics(
      container: true,
      image: true,
      label: t.avantApresLue(
        avant: etiquetteAvant,
        apres: _enPhrase(etiquetteApres),
        description: widget.description,
      ),
      child: Semantics(
        container: true,
        slider: true,
        label: t.avantApresSeparateur,
        value: lue(pourcent),
        increasedValue: lue((_position * 100 + 10).clamp(0, 100).round()),
        decreasedValue: lue((_position * 100 - 10).clamp(0, 100).round()),
        onIncrease: () => _placer(_position + 0.1),
        onDecrease: () => _placer(_position - 0.1),
        child: AspectRatio(
          aspectRatio: widget.rapport,
          child: LayoutBuilder(
            builder: (context, contraintes) {
              final largeur = contraintes.maxWidth;
              return GestureDetector(
                // Sinon, TalkBack réglerait par le défilement que Flutter tire de
                // ce geste, et non par `onIncrease` : le séparateur resterait
                // bloqué près du milieu.
                excludeFromSemantics: true,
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
                        ClipRect(
                          clipper: _Gauche(position),
                          child: widget.avant,
                        ),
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
                          Positioned(
                            left: espace8,
                            top: espace8,
                            child: _Etiquette(etiquetteAvant),
                          ),
                        if (position < 0.95)
                          Positioned(
                            right: espace8,
                            top: espace8,
                            child: _Etiquette(etiquetteApres),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// [nom] au milieu d'une phrase : « avant », mais « RAW » (sigle).
String _enPhrase(String nom) =>
    nom == nom.toUpperCase() ? nom : nom.toLowerCase();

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
