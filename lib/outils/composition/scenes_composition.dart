import 'dart:math';

import 'package:flutter/material.dart';

import '../../calcul/composition.dart';

// Scènes de substitution, dessinées par le code en attendant les photos
// définitives. Elles mesurent toutes 3 000 × 2 000 px « image » ; les
// peintres dessinent dans ce repère, mis à l'échelle de la zone d'affichage.

const double _l = 3000, _h = 2000;

/// Arbre seul dans un pré, au centre : la scène du recadreur.
const SceneComposition sceneRecadreur = SceneComposition(
  id: 'arbre',
  largeur: _l,
  hauteur: _h,
  pointInteret: Point(1500, 750),
  attraits: {AttraitRegard.lignes},
  explication: 'L’arbre seul dans le pré.',
);

/// Rue au crépuscule, un parapluie rouge sous un réverbère : la scène du jeu.
const SceneComposition sceneJeu = SceneComposition(
  id: 'parapluie',
  largeur: _l,
  hauteur: _h,
  pointInteret: Point(2050, 1250),
  attraits: {AttraitRegard.lumiere, AttraitRegard.couleur},
  explication:
      'Le parapluie rouge, seul point clair et seule couleur vive d’une rue '
      'sombre et grise, attire l’œil avant tout le reste.',
);

/// Descriptions des images, pour TalkBack.
const String descriptionArbre = 'Un arbre seul dans un pré, sous le ciel.';
const String descriptionParapluie =
    'Une rue sombre au crépuscule, des façades grises et un passant.';

/// Pré et arbre ; [horizon] et [arbreX] en px image.
class PeintreArbre extends CustomPainter {
  const PeintreArbre({this.horizon = 1000, this.arbreX = 1500});

  final double horizon, arbreX;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / _l, size.height / _h);
    final ciel = Rect.fromLTWH(0, 0, _l, horizon);
    canvas.drawRect(
      ciel,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7FA7C9), Color(0xFFDCE7EE)],
        ).createShader(ciel),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, horizon, _l, _h - horizon),
      Paint()..color = const Color(0xFF8FA65A),
    );
    final y = horizon;
    canvas.drawRect(
      Rect.fromLTWH(arbreX - 35, y - 260, 70, 300),
      Paint()..color = const Color(0xFF4E3B2A),
    );
    final feuillage = Paint()..color = const Color(0xFF3E5A26);
    canvas.drawCircle(Offset(arbreX, y - 330), 190, feuillage);
    canvas.drawCircle(Offset(arbreX - 130, y - 260), 120, feuillage);
    canvas.drawCircle(Offset(arbreX + 130, y - 260), 120, feuillage);
    canvas.restore();
  }

  @override
  bool shouldRepaint(PeintreArbre ancien) =>
      ancien.horizon != horizon || ancien.arbreX != arbreX;
}

/// Personnage devant un fond chargé ([charge]) ou uni.
class PeintrePortraitFond extends CustomPainter {
  const PeintrePortraitFond({required this.charge});

  final bool charge;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / _l, size.height / _h);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, _l, _h),
      Paint()
        ..color = charge ? const Color(0xFFB9B2A4) : const Color(0xFF6F7F8C),
    );
    final double x = charge ? 1500 : 2000;
    if (charge) {
      final hasard = Random(7);
      const teintes = [
        Color(0xFFC0392B),
        Color(0xFF2E86C1),
        Color(0xFFF1C40F),
        Color(0xFF27AE60),
        Color(0xFF8E44AD),
      ];
      for (var i = 0; i < 40; i++) {
        canvas.drawRect(
          Rect.fromLTWH(
            hasard.nextDouble() * _l,
            hasard.nextDouble() * _h * 0.8,
            80 + hasard.nextDouble() * 300,
            80 + hasard.nextDouble() * 300,
          ),
          Paint()..color = teintes[i % teintes.length].withValues(alpha: 0.8),
        );
      }
      // Le poteau qui « sort de la tête ».
      canvas.drawRect(
        Rect.fromLTWH(x - 25, 0, 50, 900),
        Paint()..color = const Color(0xFF333333),
      );
    }
    final peau = Paint()..color = const Color(0xFFE0B48F);
    final habit = Paint()..color = const Color(0xFF2C3E50);
    final echelle = charge ? 1.0 : 1.5;
    canvas.drawCircle(Offset(x, 1000 - 280 * echelle), 170 * echelle, peau);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x, 1000 + 500 * echelle),
          width: 620 * echelle,
          height: 1000 * echelle,
        ),
        Radius.circular(200 * echelle),
      ),
      habit,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(PeintrePortraitFond ancien) => ancien.charge != charge;
}

/// Rue sombre, réverbère et parapluie rouge.
class PeintreRue extends CustomPainter {
  const PeintreRue();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / _l, size.height / _h);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, _l, _h),
      Paint()..color = const Color(0xFF2B2E33),
    );
    final facade = Paint()..color = const Color(0xFF3B3F46);
    final fenetre = Paint()..color = const Color(0xFF4A4F57);
    for (var i = 0; i < 6; i++) {
      final x = i * 520.0;
      canvas.drawRect(Rect.fromLTWH(x, 150 + (i % 2) * 120, 480, 1250), facade);
      for (var e = 0; e < 3; e++) {
        for (var f = 0; f < 2; f++) {
          canvas.drawRect(
            Rect.fromLTWH(x + 80 + f * 200, 320 + e * 300, 120, 180),
            fenetre,
          );
        }
      }
    }
    canvas.drawRect(
      const Rect.fromLTWH(0, 1400, _l, 600),
      Paint()..color = const Color(0xFF34373C),
    );
    // Halo du réverbère.
    const centre = Offset(2050, 1150);
    canvas.drawCircle(
      centre,
      420,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFE6A8).withValues(alpha: 0.55),
            const Color(0x00FFE6A8),
          ],
        ).createShader(Rect.fromCircle(center: centre, radius: 420)),
    );
    canvas.drawRect(
      const Rect.fromLTWH(2290, 650, 24, 800),
      Paint()..color = const Color(0xFF1C1D20),
    );
    // Parapluie et passant.
    canvas.drawArc(
      Rect.fromCenter(
        center: const Offset(2050, 1230),
        width: 360,
        height: 220,
      ),
      pi,
      pi,
      true,
      Paint()..color = const Color(0xFFD62828),
    );
    canvas.drawRect(
      const Rect.fromLTWH(1990, 1240, 120, 320),
      Paint()..color = const Color(0xFF1E1E1E),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(PeintreRue ancien) => false;
}
