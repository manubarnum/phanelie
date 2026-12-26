import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../calcul/collimateurs.dart';
import '../langues/langues.dart';
import '../theme/couleurs.dart';
import '../theme/theme.dart';

/// Une image vue dans le viseur, sous les neuf collimateurs.
///
/// Toucher l'image choisit le collimateur le plus proche du doigt : ils sont
/// trop serrés pour avoir chacun une zone tactile de 48 dp. Avec TalkBack, le
/// viseur se règle comme un curseur, d'un collimateur au suivant ; l'image est
/// décrite à part, sinon sa description serait relue à chaque réglage.
class ViseurCollimateurs extends StatelessWidget {
  const ViseurCollimateurs({
    super.key,
    required this.child,
    required this.rapport,
    required this.allumes,
    required this.collimateur,
    required this.libelle,
    required this.valeur,
    required this.valeurPour,
    this.onCollimateur,
  });

  final Widget child;

  /// Largeur / hauteur de l'image.
  final double rapport;

  /// Index des collimateurs allumés.
  final Set<int> allumes;

  /// Collimateur d'où partent les gestes de TalkBack.
  final int collimateur;

  /// Ce que montre l'image, pour TalkBack.
  final String libelle;

  /// Où est le point : « Collimateur droite : le chat ».
  final String valeur;

  /// État du viseur une fois un autre collimateur choisi.
  final String Function(int collimateur) valeurPour;

  /// Reçoit l'index du collimateur choisi ; `null` : image seule.
  final ValueChanged<int>? onCollimateur;

  @override
  Widget build(BuildContext context) {
    final choisir = onCollimateur;
    return Semantics(
      container: true,
      image: true,
      label: libelle,
      value: choisir == null ? valeur : null,
      child: choisir == null ? _image(null) : _reglage(context, choisir),
    );
  }

  Widget _reglage(BuildContext context, ValueChanged<int> choisir) {
    final precedent = collimateur > 0;
    final suivant = collimateur < collimateurs.length - 1;
    return Semantics(
      container: true,
      slider: true,
      label: context.textes.viseurNom,
      value: valeur,
      decreasedValue: precedent ? valeurPour(collimateur - 1) : null,
      increasedValue: suivant ? valeurPour(collimateur + 1) : null,
      onDecrease: precedent ? () => choisir(collimateur - 1) : null,
      onIncrease: suivant ? () => choisir(collimateur + 1) : null,
      child: _image(choisir),
    );
  }

  Widget _image(ValueChanged<int>? choisir) => AspectRatio(
    aspectRatio: rapport,
    child: LayoutBuilder(
      builder: (context, contraintes) => GestureDetector(
        // Le double appui de TalkBack viserait le centre de l'image.
        excludeFromSemantics: true,
        onTapUp: choisir == null
            ? null
            : (d) => choisir(
                collimateurProche(
                  d.localPosition.dx / contraintes.maxWidth,
                  d.localPosition.dy / contraintes.maxHeight,
                  rapport,
                ),
              ),
        child: ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(rayonCarte),
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(child: child),
                CustomPaint(
                  painter: PeintreCollimateurs(
                    allumes: allumes,
                    accent: context.couleurs.accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Les collimateurs : petits carrés blancs ; allumés, plus grands, plus épais
/// et marqués d'un point, pour se reconnaître sans la couleur.
class PeintreCollimateurs extends CustomPainter {
  const PeintreCollimateurs({required this.allumes, required this.accent});

  final Set<int> allumes;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final cerne = cerneContraste(accent);
    for (final (i, c) in collimateurs.indexed) {
      final centre = Offset(c.x * size.width, c.y * size.height);
      if (allumes.contains(i)) {
        _carre(canvas, centre, 20, 3, accent, cerne);
        canvas
          ..drawCircle(centre, 4, Paint()..color = cerne)
          ..drawCircle(centre, 3, Paint()..color = accent);
      } else {
        _carre(canvas, centre, 12, 1.5, Colors.white, Colors.black);
      }
    }
  }

  /// Carré de [cote] dp, cerné pour rester lisible sur toute image.
  static void _carre(
    Canvas canvas,
    Offset centre,
    double cote,
    double epaisseur,
    Color couleur,
    Color cerne,
  ) {
    final carre = Rect.fromCenter(center: centre, width: cote, height: cote);
    final pinceau = Paint()..style = PaintingStyle.stroke;
    canvas
      ..drawRect(
        carre,
        pinceau
          ..color = cerne.withValues(alpha: 0.7)
          ..strokeWidth = epaisseur + 2,
      )
      ..drawRect(
        carre,
        pinceau
          ..color = couleur
          ..strokeWidth = epaisseur,
      );
  }

  @override
  bool shouldRepaint(PeintreCollimateurs ancien) =>
      !setEquals(ancien.allumes, allumes) || ancien.accent != accent;
}
