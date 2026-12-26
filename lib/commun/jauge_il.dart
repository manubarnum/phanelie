import 'package:flutter/material.dart';

import '../calcul/exposition.dart';
import '../langues/langues.dart';
import '../langues/textes_calcul.dart';
import '../theme/theme.dart';
import 'format_nombres.dart';

/// Demi-étendue de la jauge, en tiers d'IL (±3 IL).
const int demiEtendueJaugeTiers = 9;

/// Icône d'un état d'exposition (jamais la couleur seule).
IconData iconeEtat(EtatExposition etat) => switch (etat) {
  EtatExposition.correcte => Icons.check_circle_outline,
  EtatExposition.sousExposee => Icons.remove_circle_outline,
  EtatExposition.surexposee => Icons.add_circle_outline,
};

/// Jauge d'IL (outil Exposition, mode Libre) : règle de −3 à +3 IL graduée en
/// tiers, aiguille couleur accent, puis libellé d'état avec icône et couleur
/// d'état.
///
/// Au-delà de ±3 IL, l'aiguille reste en butée avec une flèche vers
/// l'extérieur ; le libellé donne la valeur exacte. Le déplacement est animé,
/// sauf si « réduire les animations » est actif.
class JaugeIL extends StatelessWidget {
  const JaugeIL({super.key, required this.ecartTiers, this.libelle});

  /// Écart avec l'exposition de référence, en tiers d'IL.
  final int ecartTiers;

  /// Texte neutre à la place de l'état, quand l'écart est voulu : une neige
  /// bien corrigée n'est pas « Surexposée ». Ni icône ni couleur d'état.
  final String? libelle;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final etat = etatExposition(ecartTiers);
    final couleurEtat = c.couleurEtat(etat);
    final texte = libelle ?? libelleEcart(context.textes, ecartTiers);
    final styleChiffres = s.legende.copyWith(
      fontFamily: s.valeurReglage.fontFamily,
      fontVariations: s.valeurReglage.fontVariations,
      color: c.texteSecondaire,
    );
    final echelle = MediaQuery.textScalerOf(context);
    final mesure = TextPainter(
      text: TextSpan(text: '0', style: styleChiffres),
      textDirection: TextDirection.ltr,
      textScaler: echelle,
    )..layout();
    final hauteurChiffres = mesure.height;
    mesure.dispose();
    final butee = ecartTiers.abs() > demiEtendueJaugeTiers
        ? ecartTiers.sign
        : 0;
    final cible = ecartTiers
        .clamp(-demiEtendueJaugeTiers, demiEtendueJaugeTiers)
        .toDouble();

    return Semantics(
      container: true,
      label: context.textes.jaugeNom,
      value: texte,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: espace16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: cible),
                duration: context.dureeAnimation(dureeAnimationJauge),
                curve: Curves.easeOut,
                builder: (context, position, _) => CustomPaint(
                  size: Size.fromHeight(
                    PeintreJaugeIL.hauteurRegle + espace8 + hauteurChiffres,
                  ),
                  painter: PeintreJaugeIL(
                    position: position,
                    butee: butee,
                    trait: c.trait,
                    accent: c.accent,
                    styleChiffres: styleChiffres,
                    echelleTexte: echelle,
                  ),
                ),
              ),
            ),
            const SizedBox(height: espace8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (libelle == null) ...[
                  Icon(iconeEtat(etat), color: couleurEtat),
                  const SizedBox(width: espace8),
                ],
                Flexible(
                  child: ExcludeSemantics(
                    child: Text(
                      texte,
                      style: libelle == null
                          ? s.corps.copyWith(color: couleurEtat)
                          : s.corps,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Dessin de la règle et de l'aiguille de [JaugeIL].
class PeintreJaugeIL extends CustomPainter {
  PeintreJaugeIL({
    required this.position,
    required this.butee,
    required this.trait,
    required this.accent,
    required this.styleChiffres,
    required this.echelleTexte,
  });

  /// Hauteur de la règle et de l'aiguille, sans les chiffres.
  static const double hauteurRegle = 36;

  /// Position de l'aiguille, en tiers d'IL (bornée à ±9).
  final double position;

  /// −1 ou +1 si l'écart dépasse la jauge (flèche), 0 sinon.
  final int butee;

  final Color trait;
  final Color accent;
  final TextStyle styleChiffres;
  final TextScaler echelleTexte;

  @override
  void paint(Canvas canvas, Size size) {
    const n = demiEtendueJaugeTiers;
    const marge = 24.0;
    const yRegle = hauteurRegle / 2;
    final largeur = size.width - 2 * marge;
    double x(num t) => marge + (t + n) / (2 * n) * largeur;

    final pinceau = Paint()
      ..color = trait
      ..strokeWidth = epaisseurTrait;
    canvas.drawLine(Offset(x(-n), yRegle), Offset(x(n), yRegle), pinceau);

    for (var t = -n; t <= n; t++) {
      final entier = t % 3 == 0;
      final demiHauteur = t == 0 ? 12.0 : (entier ? 8.0 : 4.0);
      canvas.drawLine(
        Offset(x(t), yRegle - demiHauteur),
        Offset(x(t), yRegle + demiHauteur),
        Paint()
          ..color = trait
          ..strokeWidth = t == 0 ? 2.5 : epaisseurTrait,
      );
      if (entier) {
        final il = t ~/ 3;
        final chiffres = TextPainter(
          text: TextSpan(
            text: il > 0 ? '+$il' : (il < 0 ? '$signeMoins${-il}' : '0'),
            style: styleChiffres,
          ),
          textDirection: TextDirection.ltr,
          textScaler: echelleTexte,
        )..layout();
        chiffres.paint(
          canvas,
          Offset(x(t) - chiffres.width / 2, hauteurRegle + espace8),
        );
        chiffres.dispose();
      }
    }

    // Aiguille : barre verticale accent.
    final xa = x(position);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(xa, yRegle), width: 4, height: 28),
        const Radius.circular(2),
      ),
      Paint()..color = accent,
    );
    if (butee != 0) {
      final s = butee.toDouble();
      final fleche = Path()
        ..moveTo(xa + s * 8, yRegle - 7)
        ..lineTo(xa + s * 18, yRegle)
        ..lineTo(xa + s * 8, yRegle + 7)
        ..close();
      canvas.drawPath(fleche, Paint()..color = accent);
    }
  }

  @override
  bool shouldRepaint(PeintreJaugeIL ancien) =>
      ancien.position != position ||
      ancien.butee != butee ||
      ancien.trait != trait ||
      ancien.accent != accent ||
      ancien.styleChiffres != styleChiffres ||
      ancien.echelleTexte != echelleTexte;
}
