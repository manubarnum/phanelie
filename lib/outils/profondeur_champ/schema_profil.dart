import 'dart:math';

import 'package:flutter/material.dart';

import '../../calcul/profondeur_champ.dart';
import '../../langues/langues.dart';
import '../../theme/theme.dart';
import 'textes_profondeur_champ.dart';

/// Schéma de profil : l'appareil à gauche, une échelle des distances
/// (logarithmique, ∞ au bout), la zone nette en surbrillance, le sujet sur
/// le plan de mise au point et le repère de l'hyperfocale (H).
class SchemaProfil extends StatelessWidget {
  const SchemaProfil({
    super.key,
    required this.zone,
    required this.distanceMm,
    required this.hyperfocaleMm,
  });

  final ZoneNettete zone;
  final double distanceMm;
  final double hyperfocaleMm;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final echelle = MediaQuery.textScalerOf(context);
    final styleTexte = s.legende.copyWith(color: c.texteSecondaire);
    final hauteurTexte = echelle.scale(styleTexte.fontSize ?? 12);
    return Semantics(
      image: true,
      label: context.textes.profondeurSchemaLu(
        zone: libelleZone(context.textes, zone),
        distance: libelleDistance(context.textes, distanceMm),
      ),
      child: Container(
        height: 96 + 2 * hauteurTexte,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(rayonCarte),
        ),
        child: CustomPaint(
          painter: PeintreSchemaProfil(
            procheM: zone.procheMm / 1000,
            lointaineM: zone.lointaineMm / 1000,
            distanceM: distanceMm / 1000,
            hyperfocaleM: hyperfocaleMm / 1000,
            trait: c.trait,
            zone: c.graphisme,
            sujet: c.textePrincipal,
            repere: c.accentTexte,
            styleTexte: styleTexte,
            textes: context.textes,
            echelleTexte: echelle,
          ),
        ),
      ),
    );
  }
}

/// Dessin de [SchemaProfil] ; distances en mètres.
class PeintreSchemaProfil extends CustomPainter {
  PeintreSchemaProfil({
    required this.procheM,
    required this.lointaineM,
    required this.distanceM,
    required this.hyperfocaleM,
    required this.trait,
    required this.zone,
    required this.sujet,
    required this.repere,
    required this.styleTexte,
    required this.textes,
    required this.echelleTexte,
  });

  /// Échelle : de 20 cm à 150 m, puis une marge pour l'infini.
  static const double _min = 0.2;
  static const double _max = 150;
  static const List<double> _graduations = [0.5, 1, 2, 5, 10, 20, 50];

  /// Espace entre deux distances de l'échelle, en dp.
  static const double ecartTextes = 4;

  /// Largeur minimale de la zone nette dessinée, en dp.
  static const double largeurZoneMin = 4;

  final double procheM, lointaineM, distanceM, hyperfocaleM;
  final Color trait, zone, sujet, repere;
  final TextStyle styleTexte;

  /// Pour écrire les distances.
  final Textes textes;
  final TextScaler echelleTexte;

  @override
  void paint(Canvas canvas, Size size) {
    const gauche = 48.0;
    final droite = size.width - 16;
    final finEchelle = droite - 22; // au-delà : l'infini
    final hauteurTexte = echelleTexte.scale(styleTexte.fontSize ?? 12);
    final axe = size.height - 2 * hauteurTexte - 12;

    // Aucune division par l'infini : tout ce qui dépasse l'échelle est au
    // bout de l'axe.
    double x(double d) {
      if (!d.isFinite || d > _max) return droite;
      final t = log(max(d, _min) / _min) / log(_max / _min);
      return gauche + t * (finEchelle - gauche);
    }

    // Zone nette, large d'au moins [largeurZoneMin] pour rester visible
    // (portrait à 85 mm, f/2.8, 2 m : moins de 2 dp à l'échelle).
    var x0 = x(procheM), x1 = x(lointaineM);
    if (x1 - x0 < largeurZoneMin) {
      final milieu = (x0 + x1) / 2;
      x0 = milieu - largeurZoneMin / 2;
      x1 = milieu + largeurZoneMin / 2;
    }
    final zoneRect = Rect.fromLTRB(x0, axe - 34, x1, axe);
    final arrondi = RRect.fromRectAndRadius(zoneRect, const Radius.circular(4));
    canvas.drawRRect(arrondi, Paint()..color = zone.withValues(alpha: 0.35));
    canvas.drawRRect(
      arrondi,
      Paint()
        ..color = zone
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Axe et graduations
    final p = Paint()
      ..color = trait
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(gauche, axe), Offset(droite, axe), p);
    // Une distance qui toucherait la précédente n'est pas écrite.
    var libre = double.negativeInfinity;
    for (final d in _graduations) {
      canvas.drawLine(Offset(x(d), axe), Offset(x(d), axe + 4), p);
      final fin = _texte(
        canvas,
        libelleDistance(textes, d * 1000),
        Offset(x(d), axe + 6),
        apres: libre,
      );
      libre = fin ?? libre;
    }
    _texte(canvas, '∞', Offset(droite, axe + 4));

    // Appareil photo
    final boitier = Paint()..color = sujet;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(10, axe - 26, 26, 18),
        const Radius.circular(3),
      ),
      boitier,
    );
    canvas.drawRect(Rect.fromLTWH(36, axe - 23, 8, 12), boitier);
    canvas.drawRect(Rect.fromLTWH(15, axe - 30, 8, 4), boitier);

    // Hyperfocale, sous les graduations, si elle est dans l'échelle
    if (hyperfocaleM <= _max) {
      final xh = x(hyperfocaleM);
      final yh = axe + 8 + hauteurTexte;
      final triangle = Path()
        ..moveTo(xh, yh)
        ..lineTo(xh - 4, yh + 6)
        ..lineTo(xh + 4, yh + 6)
        ..close();
      canvas.drawPath(triangle, Paint()..color = repere);
      _texte(canvas, 'H', Offset(xh + 10, yh - 2), couleur: repere, gras: true);
    }

    // Plan de mise au point et sujet
    final xs = x(distanceM);
    canvas.drawLine(
      Offset(xs, 8),
      Offset(xs, axe),
      Paint()
        ..color = sujet
        ..strokeWidth = 1.5,
    );
    final silhouette = Paint()..color = sujet;
    canvas.drawCircle(Offset(xs, axe - 27), 4, silhouette);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(xs, axe - 13), width: 8, height: 18),
        const Radius.circular(3),
      ),
      silhouette,
    );
  }

  /// Texte centré horizontalement sur [haut]. Renvoie l'abscisse à partir de
  /// laquelle la place est libre, ou `null`, sans rien écrire, si le texte
  /// commencerait avant [apres].
  double? _texte(
    Canvas canvas,
    String texte,
    Offset haut, {
    Color? couleur,
    bool gras = false,
    double apres = double.negativeInfinity,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: texte,
        style: styleTexte.copyWith(
          color: couleur,
          fontWeight: gras ? FontWeight.w700 : null,
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: echelleTexte,
    )..layout();
    final gauche = haut.dx - tp.width / 2;
    final libre = gauche >= apres;
    if (libre) tp.paint(canvas, Offset(gauche, haut.dy));
    final fin = gauche + tp.width + ecartTextes;
    tp.dispose();
    return libre ? fin : null;
  }

  @override
  bool shouldRepaint(PeintreSchemaProfil old) =>
      old.procheM != procheM ||
      old.lointaineM != lointaineM ||
      old.distanceM != distanceM ||
      old.hyperfocaleM != hyperfocaleM ||
      old.trait != trait ||
      old.zone != zone ||
      old.sujet != sujet ||
      old.repere != repere ||
      old.styleTexte != styleTexte ||
      old.textes != textes ||
      old.echelleTexte != echelleTexte;
}
