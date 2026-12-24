import 'package:flutter/material.dart';

import '../../calcul/exposition.dart';
import '../../calcul/mise_au_point.dart';
import '../../theme/theme.dart';
import 'scene_cycliste.dart';
import 'vue_trois_plans.dart';

/// La photo du cycliste, avec une loupe sur son visage : sans elle, le flou
/// d'une mise au point manquée ne se verrait pas à la taille d'un téléphone.
class VueMouvement extends StatelessWidget {
  const VueMouvement({
    super.key,
    required this.scene,
    required this.sujetMm,
    required this.pointMm,
    required this.libelle,
  });

  /// Grossissement de la loupe, et son côté en part de la largeur de la photo.
  static const double grossissement = 6;
  static const double partLoupe = 0.3;

  final SceneMouvement scene;

  /// Distances du cycliste et de la mise au point.
  final double sujetMm, pointMm;

  /// Ce que montre la photo, pour TalkBack.
  final String libelle;

  @override
  Widget build(BuildContext context) {
    final n = nombreOuvertureExact(scene.ouverture);
    final distanceM = sujetMm / 1000;
    final photo = VueTroisPlans(
      calques: [
        CustomPaint(painter: PeintreCycliste(distanceM)),
        const CustomPaint(painter: PeintreSousBois()),
      ],
      taches: [
        for (final planMm in [sujetMm, scene.fondM * 1000])
          tacheRelative(scene.focaleMm, n, pointMm, planMm),
      ],
    );
    return Semantics(
      container: true,
      image: true,
      label: libelle,
      child: ExcludeSemantics(
        child: AspectRatio(
          aspectRatio: 3 / 2,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(rayonCarte),
            child: LayoutBuilder(
              builder: (context, contraintes) {
                final cadre = contraintes.biggest;
                final visage = PeintreCycliste.visage(distanceM);
                final centre = Offset(
                  visage.dx * cadre.width,
                  visage.dy * cadre.height,
                );
                final cote = partLoupe * cadre.width;
                final loupe = Rect.fromLTWH(
                  cadre.width - cote - espace8,
                  espace8,
                  cote,
                  cote,
                );
                return Stack(
                  children: [
                    Positioned.fill(child: RepaintBoundary(child: photo)),
                    Positioned.fill(
                      child: CustomPaint(
                        painter: PeintreRenvoi(
                          source: Rect.fromCenter(
                            center: centre,
                            width: cote / grossissement,
                            height: cote / grossissement,
                          ),
                          loupe: loupe,
                        ),
                      ),
                    ),
                    Positioned.fromRect(
                      rect: loupe,
                      child: RepaintBoundary(
                        child: _Loupe(
                          centre: centre,
                          cadre: cadre,
                          photo: photo,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// La même [photo], agrandie autour de [centre] : le flou grossit avec elle.
class _Loupe extends StatelessWidget {
  const _Loupe({
    required this.centre,
    required this.cadre,
    required this.photo,
  });

  /// Point regardé et taille de la photo, avant agrandissement.
  final Offset centre;
  final Size cadre;
  final Widget photo;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, contraintes) {
      const g = VueMouvement.grossissement;
      final milieu = contraintes.maxWidth / 2;
      final arrondi = BorderRadius.circular(espace8);
      return DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: arrondi,
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: ClipRRect(
          borderRadius: arrondi,
          child: Stack(
            children: [
              Positioned(
                left: milieu - centre.dx * g,
                top: milieu - centre.dy * g,
                width: cadre.width * g,
                height: cadre.height * g,
                child: photo,
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Relie la partie de la photo que grossit la loupe à la loupe elle-même.
class PeintreRenvoi extends CustomPainter {
  const PeintreRenvoi({required this.source, required this.loupe});

  final Rect source, loupe;

  @override
  void paint(Canvas canvas, Size size) {
    final renvoi = Path()
      ..addRRect(RRect.fromRectAndRadius(source, const Radius.circular(2)))
      ..moveTo(source.right, source.top)
      ..lineTo(loupe.left + 2, loupe.top + espace4)
      ..moveTo(source.right, source.bottom)
      ..lineTo(loupe.left + 2, loupe.bottom - espace4);
    // Cerné de noir, pour se lire sur toute image.
    final pinceau = Paint()..style = PaintingStyle.stroke;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          loupe.inflate(1),
          const Radius.circular(espace8 + 1),
        ),
        Paint()..color = Colors.black54,
      )
      ..drawPath(
        renvoi,
        pinceau
          ..color = Colors.black54
          ..strokeWidth = 3,
      )
      ..drawPath(
        renvoi,
        pinceau
          ..color = Colors.white
          ..strokeWidth = 1.2,
      );
  }

  @override
  bool shouldRepaint(PeintreRenvoi ancien) =>
      ancien.source != source || ancien.loupe != loupe;
}
