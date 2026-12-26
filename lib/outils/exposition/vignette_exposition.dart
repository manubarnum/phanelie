import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../calcul/exposition.dart';
import '../../commun/mots_entiers.dart';
import '../../langues/langues.dart';
import '../../theme/theme.dart';
import 'textes_exposition.dart';

/// Vignette des effets des réglages, dessinée (aucune image) : arrière-plan
/// plus ou moins flou (ouverture), ballon figé ou filé (vitesse), grain
/// (ISO), et luminosité selon l'écart d'exposition (mode Libre). Lisible
/// plutôt qu'exacte.
class VignetteExposition extends StatelessWidget {
  const VignetteExposition({super.key, required this.expo, this.ecart = 0});

  final Exposition expo;

  /// Écart avec la référence, en tiers d'IL (0 en mode Équivalence).
  final int ecart;

  /// Écart type du flou à f/1.4.
  static const double _flouMax = 7;

  /// Ce que l'arrière-plan montre au-delà du cadre, de chaque côté, en dp : le
  /// flou y puise la suite du paysage. Sans lui, un navigateur laisserait voir
  /// la page au bord (`TileMode` n'y change rien). Soit trois écarts types.
  static const double fondPerdu = 3 * _flouMax;

  /// Matrice de couleur pour un écart de [ecart] tiers d'IL : mélange vers
  /// le blanc (surexposition) ou assombrissement (sous-exposition) selon une
  /// courbe douce, pour que la scène reste lisible au-delà de ±3 IL.
  static List<double> _luminosite(int ecart) {
    final k = 1 - pow(2, -0.6 * ecart.abs() / 3).toDouble();
    if (ecart >= 0) {
      final garde = 1 - k, ajout = 255 * k;
      return [
        garde, 0, 0, 0, ajout, //
        0, garde, 0, 0, ajout,
        0, 0, garde, 0, ajout,
        0, 0, 0, 1, 0,
      ];
    }
    final m = 1 - k;
    return [
      m, 0, 0, 0, 0, //
      0, m, 0, 0, 0,
      0, 0, m, 0, 0,
      0, 0, 0, 1, 0,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final flou = _flouMax * pow(intensiteFlouVignette(expo.ouverture), 1.5);
    final profondeur = legendeProfondeur(context.textes, expo.ouverture);
    final mouvement = legendeMouvement(context.textes, expo.vitesse);
    final grain = legendeGrain(context.textes, expo.iso);

    return Column(
      children: [
        Semantics(
          image: true,
          label: context.textes.vignetteLue(
            profondeur: profondeur,
            mouvement: mouvement,
            grain: grain,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(rayonCarte),
            child: SizedBox(
              height: 112,
              width: double.infinity,
              child: ColorFiltered(
                colorFilter: ColorFilter.matrix(_luminosite(ecart)),
                // La pile coupe ce qui dépasse du cadre.
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned(
                      left: -fondPerdu,
                      top: -fondPerdu,
                      right: -fondPerdu,
                      bottom: -fondPerdu,
                      child: ImageFiltered(
                        imageFilter: ui.ImageFilter.blur(
                          sigmaX: flou,
                          sigmaY: flou,
                          tileMode: TileMode.decal,
                        ),
                        child: const CustomPaint(
                          painter: _ArrierePlan(fondPerdu),
                        ),
                      ),
                    ),
                    CustomPaint(
                      painter: _Ballon(
                        intensiteFileVignette(expo.vitesse),
                        c.accent,
                      ),
                    ),
                    CustomPaint(
                      painter: _Grain(intensiteGrainVignette(expo.iso)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: espace8),
        ExcludeSemantics(
          child: Row(
            children: [
              _Legende(context.textes.vignetteProfondeur, profondeur),
              _Legende(context.textes.vignetteMouvement, mouvement),
              _Legende(context.textes.vignetteGrain, grain),
            ],
          ),
        ),
      ],
    );
  }
}

class _Legende extends StatelessWidget {
  const _Legende(this.nom, this.valeur);

  final String nom;
  final String valeur;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    return Expanded(
      child: MotsEntiers(
        child: Text.rich(
          TextSpan(
            text: '$nom\n',
            style: s.legende.copyWith(color: c.texteSecondaire),
            children: [
              TextSpan(
                text: valeur,
                style: s.corps.copyWith(
                  color: c.textePrincipal,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

/// Paysage d'arrière-plan : ciel, collines, arbres, guirlande lumineuse
/// (des points qui deviennent des disques flous à grande ouverture). Le
/// cadre est à [marge] du bord ; le paysage continue autour.
class _ArrierePlan extends CustomPainter {
  const _ArrierePlan(this.marge);

  final double marge;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(marge, marge);
    final m = marge, w = size.width - 2 * m, h = size.height - 2 * m;
    final cadre = Offset.zero & Size(w, h);

    canvas.drawRect(
      cadre.inflate(m),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8EC5E8), Color(0xFFDCEFF7)],
        ).createShader(cadre),
    );

    final collines = Path()
      ..moveTo(-m, h * 0.55)
      ..lineTo(0, h * 0.55)
      ..quadraticBezierTo(w * 0.2, h * 0.35, w * 0.45, h * 0.5)
      ..quadraticBezierTo(w * 0.7, h * 0.62, w, h * 0.42)
      ..lineTo(w + m, h * 0.42)
      ..lineTo(w + m, h + m)
      ..lineTo(-m, h + m)
      ..close();
    canvas.drawPath(collines, Paint()..color = const Color(0xFF8FB07F));

    for (var i = 0; i < 7; i++) {
      final x = w * (0.06 + i * 0.15);
      final y = h * (0.5 + (i.isEven ? 0.02 : -0.03));
      canvas.drawRect(
        Rect.fromLTWH(x - 2, y, 4, h * 0.14),
        Paint()..color = const Color(0xFF5B4632),
      );
      canvas.drawCircle(
        Offset(x, y),
        h * (i.isEven ? 0.13 : 0.1),
        Paint()
          ..color = i.isEven
              ? const Color(0xFF4E7A45)
              : const Color(0xFF5E8B4F),
      );
    }

    final lumiere = Paint()..color = const Color(0xFFFFF0B8);
    for (var i = 0; i < 12; i++) {
      final x = w * (0.04 + i * 0.085);
      final y = h * (0.24 + 0.05 * sin(i * 1.3));
      canvas.drawCircle(Offset(x, y), 2.6, lumiere);
    }

    canvas.drawRect(
      Rect.fromLTRB(-m, h * 0.72, w + m, h + m),
      Paint()..color = const Color(0xFFB5C98F),
    );
  }

  @override
  bool shouldRepaint(_ArrierePlan old) => old.marge != marge;
}

/// Ballon roulant vers la droite, avec une traînée proportionnelle à
/// [trainee] (0 : figé, 1 : entièrement filé).
class _Ballon extends CustomPainter {
  const _Ballon(this.trainee, this.couleur);

  final double trainee;
  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final r = h * 0.15;
    final sol = h * 0.9;
    final centre = Offset(w * 0.6, sol - r);
    final longueur = trainee * w * 0.4;

    // Ombre nette : même plan que le ballon.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centre.dx - longueur / 2, sol),
        width: 2 * r + longueur,
        height: r * 0.35,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.18),
    );

    // Traînée : copies de plus en plus transparentes vers la gauche.
    if (longueur > 0) {
      const copies = 14;
      for (var i = copies; i >= 1; i--) {
        final dx = -longueur * i / copies;
        _dessiner(
          canvas,
          centre.translate(dx, 0),
          r,
          0.35 * (1 - i / (copies + 1)),
        );
      }
    }
    _dessiner(canvas, centre, r, 1 - 0.6 * trainee);
  }

  void _dessiner(Canvas canvas, Offset c, double r, double opacite) {
    canvas.drawCircle(
      c,
      r,
      Paint()..color = couleur.withValues(alpha: opacite),
    );
    final bande = Paint()
      ..color = Colors.white.withValues(alpha: opacite)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.22;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.7),
      -0.9,
      1.8,
      false,
      bande,
    );
  }

  @override
  bool shouldRepaint(_Ballon old) =>
      old.trainee != trainee || old.couleur != couleur;
}

/// Grain : points clairs et sombres, de plus en plus nombreux avec
/// [intensite]. Positions tirées une fois (graine fixe) : le grain ne
/// scintille pas d'un réglage à l'autre.
class _Grain extends CustomPainter {
  const _Grain(this.intensite);

  final double intensite;

  static const int _max = 3000;
  static final List<Offset> _points = () {
    final alea = Random(7);
    return List.generate(
      _max,
      (_) => Offset(alea.nextDouble(), alea.nextDouble()),
    );
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final n = (_max * pow(intensite, 1.6)).round();
    if (n == 0) return;
    final clairs = <Offset>[], sombres = <Offset>[];
    for (var i = 0; i < n; i++) {
      final p = Offset(_points[i].dx * size.width, _points[i].dy * size.height);
      (i.isEven ? clairs : sombres).add(p);
    }
    final alpha = 0.25 + 0.35 * intensite;
    canvas.drawPoints(
      ui.PointMode.points,
      clairs,
      Paint()
        ..color = Colors.white.withValues(alpha: alpha)
        ..strokeWidth = 1.6,
    );
    canvas.drawPoints(
      ui.PointMode.points,
      sombres,
      Paint()
        ..color = Colors.black.withValues(alpha: alpha)
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(_Grain old) => old.intensite != intensite;
}
