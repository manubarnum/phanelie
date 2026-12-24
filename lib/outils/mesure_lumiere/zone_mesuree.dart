import 'package:flutter/material.dart';

import '../../calcul/collimateurs.dart';
import '../../calcul/mesure_lumiere.dart';

/// Ce que l'appareil mesure, dessiné sur l'image : le quadrillage de
/// l'évaluative, où la zone du collimateur actif a un trait épais ; le grand
/// cercle de la pondérée centrale ; le petit cercle du spot. Trait blanc cerné
/// de noir, lisible sur toute photo.
class PeintreZoneMesuree extends CustomPainter {
  const PeintreZoneMesuree({
    required this.mode,
    required this.collimateur,
    required this.place,
  });

  final ModeMesure mode;

  /// Index du collimateur actif.
  final int collimateur;

  /// Place du cercle du spot.
  final PlaceSpot place;

  @override
  void paint(Canvas canvas, Size size) {
    final c = collimateurs[collimateur];
    final actif = Offset(c.x * size.width, c.y * size.height);
    final centre = size.center(Offset.zero);
    switch (mode) {
      case ModeMesure.evaluative:
        _quadrillage(canvas, size, actif);
      case ModeMesure.ponderee:
        _cercle(canvas, centre, size.width * rayonCentral);
      case ModeMesure.spot:
        _cercle(
          canvas,
          place == PlaceSpot.centre ? centre : actif,
          rayonSpot(size.width, size.height),
        );
    }
  }

  static void _quadrillage(Canvas canvas, Size size, Offset actif) {
    final l = size.width / zonesLargeur, h = size.height / zonesHauteur;
    final lignes = Path();
    for (var i = 1; i < zonesLargeur; i++) {
      lignes
        ..moveTo(i * l, 0)
        ..lineTo(i * l, size.height);
    }
    for (var j = 1; j < zonesHauteur; j++) {
      lignes
        ..moveTo(0, j * h)
        ..lineTo(size.width, j * h);
    }
    // Discret : il couvre toute la photo.
    _tracer(canvas, lignes, 1, opacite: 0.4);
    _tracer(
      canvas,
      Path()..addRect(
        Rect.fromLTWH(
          (actif.dx / l).floor() * l,
          (actif.dy / h).floor() * h,
          l,
          h,
        ),
      ),
      3,
    );
  }

  static void _cercle(Canvas canvas, Offset centre, double rayon) => _tracer(
    canvas,
    Path()..addOval(Rect.fromCircle(center: centre, radius: rayon)),
    2,
  );

  static void _tracer(
    Canvas canvas,
    Path trace,
    double epaisseur, {
    double opacite = 1,
  }) {
    final pinceau = Paint()..style = PaintingStyle.stroke;
    canvas
      ..drawPath(
        trace,
        pinceau
          ..color = Colors.black.withValues(alpha: 0.6 * opacite)
          ..strokeWidth = epaisseur + 2,
      )
      ..drawPath(
        trace,
        pinceau
          ..color = Colors.white.withValues(alpha: opacite)
          ..strokeWidth = epaisseur,
      );
  }

  @override
  bool shouldRepaint(PeintreZoneMesuree ancien) =>
      ancien.mode != mode ||
      ancien.collimateur != collimateur ||
      ancien.place != place;
}
