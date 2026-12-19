import 'dart:math';

import 'package:flutter/material.dart';

import '../../calcul/capteurs.dart';
import '../../commun/format_nombres.dart';
import '../../theme/couleurs.dart';
import '../../theme/theme.dart';
import 'textes_capteurs.dart';

/// Schéma de l'angle de champ horizontal, vu de dessus et couché : le
/// capteur à gauche, l'objectif à la distance de la focale, le faisceau
/// vers la scène à droite. Capteur et focale sont à la même échelle, donc
/// l'angle est exact ; au-delà de 100 mm, l'axe est coupé.
class SchemaAngle extends StatelessWidget {
  const SchemaAngle({super.key, required this.capteur, required this.focaleMm});

  final Capteur capteur;
  final double focaleMm;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final legende = legendeSchemaAngle(focaleMm, capteur);
    return Semantics(
      label:
          'Schéma de l’angle de champ, ${libelleCapteur(capteur.id)}$espaceInsecable: '
          '$legende',
      child: ExcludeSemantics(
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(rayonCarte),
            border: Border.all(color: c.trait.withValues(alpha: 0.5)),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 120,
                width: double.infinity,
                child: CustomPaint(
                  painter: PeintreAngle(
                    capteur: capteur,
                    focaleMm: focaleMm,
                    couleurs: c,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  espace8,
                  0,
                  espace8,
                  espace8,
                ),
                child: Text(
                  legende,
                  textAlign: TextAlign.center,
                  style: context.styles.legende.copyWith(
                    color: c.texteSecondaire,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dessin du schéma de l'angle de champ.
class PeintreAngle extends CustomPainter {
  PeintreAngle({
    required this.capteur,
    required this.focaleMm,
    required this.couleurs,
  });

  final Capteur capteur;
  final double focaleMm;
  final CouleursPhanelie couleurs;

  static const double _marge = 12;

  @override
  void paint(Canvas canvas, Size size) {
    final yAxe = size.height / 2;
    const xCapteur = _marge + 6;
    final droite = size.width - _marge;

    // Une seule échelle pour le capteur et la focale : un 100 mm tient
    // entre le capteur et l'objectif. Au-delà, l'axe est coupé.
    final distanceMax = (droite - xCapteur) * 0.45;
    final echelle = distanceMax / 100; // px par mm
    final distance = focaleMm * echelle;
    final coupe = distance > distanceMax;
    final xObjectif = xCapteur + min(distance, distanceMax);
    final objectif = Offset(xObjectif, yAxe);
    final longueurScene = droite - xObjectif;
    final demiCapteur = capteur.largeurMm / 2 * echelle;
    final a = angleDeChamp(focaleMm, capteur).horizontalDeg / 2 * pi / 180;
    final accent = couleurs.accent;

    canvas.save();
    canvas.clipRect(Offset.zero & size);

    // Faisceau vers la scène, rempli.
    final sceneH = Offset(droite, yAxe - longueurScene * tan(a));
    final sceneB = Offset(droite, yAxe + longueurScene * tan(a));
    canvas.drawPath(
      Path()
        ..moveTo(objectif.dx, objectif.dy)
        ..lineTo(sceneH.dx, sceneH.dy)
        ..lineTo(sceneB.dx, sceneB.dy)
        ..close(),
      Paint()..color = accent.withValues(alpha: 0.18),
    );
    final rayon = Paint()
      ..strokeWidth = 1.5
      ..color = accent;
    canvas.drawLine(objectif, sceneH, rayon);
    canvas.drawLine(objectif, sceneB, rayon);

    // Côté capteur : des bords du capteur à l'objectif (les rayons se
    // croisent dans l'objectif). Axe coupé : un morceau à chaque bout.
    final capteurH = Offset(xCapteur, yAxe - demiCapteur);
    final capteurB = Offset(xCapteur, yAxe + demiCapteur);
    if (!coupe) {
      canvas.drawLine(capteurH, objectif, rayon);
      canvas.drawLine(capteurB, objectif, rayon);
    } else {
      final l = (xObjectif - xCapteur) * 0.3;
      for (final cote in [-1, 1]) {
        final bord = cote < 0 ? capteurH : capteurB;
        canvas.drawLine(
          objectif,
          objectif + Offset(-l, cote * l * tan(a)),
          rayon,
        );
        canvas.drawLine(bord, bord + Offset(l, -cote * l * tan(a)), rayon);
      }
      // Coupure : deux traits obliques en travers de l'axe.
      final xCoupe = (xCapteur + xObjectif) / 2;
      final traitCoupe = Paint()
        ..strokeWidth = 1.5
        ..color = couleurs.textePrincipal;
      for (final dx in [-3.0, 3.0]) {
        canvas.drawLine(
          Offset(xCoupe + dx - 3, yAxe + 9),
          Offset(xCoupe + dx + 3, yAxe - 9),
          traitCoupe,
        );
      }
    }

    // Capteur et objectif.
    canvas.drawLine(
      capteurH,
      capteurB,
      Paint()
        ..strokeWidth = 4
        ..color = accent,
    );
    canvas.drawOval(
      Rect.fromCenter(center: objectif, width: 3, height: 10),
      Paint()..color = couleurs.textePrincipal,
    );

    // Arc de l'angle (sa valeur est dans la légende).
    final rayonArc = min(longueurScene * 0.35, size.height * 0.4);
    canvas.drawArc(
      Rect.fromCircle(center: objectif, radius: rayonArc),
      -a,
      2 * a,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = couleurs.textePrincipal,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(PeintreAngle ancien) =>
      ancien.capteur != capteur ||
      ancien.focaleMm != focaleMm ||
      ancien.couleurs != couleurs;
}

/// La même scène vue par chaque capteur derrière le même objectif : la
/// scène entière est le champ du plein format à [focaleReferenceMm] ;
/// chaque cadre, celui d'un capteur à la focale choisie. Hors du cadre
/// choisi, l'image est assombrie. Scène générée par le code (mire de
/// paysage) en attendant les photos définitives.
class CadragePhoto extends StatelessWidget {
  const CadragePhoto({
    super.key,
    required this.capteur,
    required this.focaleMm,
  });

  /// Focale plein format qui donne le champ de la scène entière.
  static const double focaleReferenceMm = 24;

  final Capteur capteur;
  final double focaleMm;

  /// Vrai si le champ du capteur choisi dépasse la scène.
  static bool depasse(double focaleMm, Capteur capteur) {
    final (l, h) = champRelatif(
      focaleMm,
      capteur,
      focaleReferenceMm: focaleReferenceMm,
    );
    return l > 1.0001 || h > 1.0001;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          'Cadrage d’un ${libelleFocaleMm(focaleMm)} ${surCapteur(capteur.id)} '
          'sur une scène de paysage',
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(rayonCarte),
          child: AspectRatio(
            aspectRatio: 3 / 2,
            child: CustomPaint(
              painter: PeintreCadrage(
                capteur: capteur,
                focaleMm: focaleMm,
                style: context.styles.legende,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dessin de la scène et des cadres des capteurs.
class PeintreCadrage extends CustomPainter {
  PeintreCadrage({
    required this.capteur,
    required this.focaleMm,
    required this.style,
  });

  final Capteur capteur;
  final double focaleMm;
  final TextStyle style;

  static const Color _blanc = Color(0xFFF7F3EC);

  @override
  void paint(Canvas canvas, Size size) {
    _scene(canvas, size);
    final centre = size.center(Offset.zero);
    final scene = Offset.zero & size;
    Rect cadre(Capteur c) {
      final (l, h) = champRelatif(
        focaleMm,
        c,
        focaleReferenceMm: CadragePhoto.focaleReferenceMm,
      );
      return Rect.fromCenter(
        center: centre,
        width: size.width * l,
        height: size.height * h,
      );
    }

    final r = cadre(capteur);
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(scene)
        ..addRect(r),
      Paint()..color = const Color(0x8C000000),
    );
    final contour = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = _blanc.withValues(alpha: 0.6);
    for (final c in capteurs) {
      if (c.id != capteur.id) canvas.drawRect(cadre(c), contour);
    }
    // Le cadre choisi reste visible même s'il déborde de la scène.
    final visible = r.intersect(scene).deflate(1);
    canvas.drawRect(
      visible,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = _blanc,
    );

    // Nom du capteur au-dessus du cadre choisi (dedans s'il n'y a pas la
    // place), sur un fond sombre.
    final nom = TextPainter(
      text: TextSpan(
        text: libelleCapteur(capteur.id),
        style: style.copyWith(color: _blanc, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width - 8);
    final hauteur = nom.height + 4;
    final haut = visible.top - hauteur - 2 >= 0
        ? visible.top - hauteur - 2
        : visible.top + 2;
    final gauche = visible.left
        .clamp(0, max(0.0, size.width - nom.width - 8))
        .toDouble();
    final fond = Rect.fromLTWH(gauche, haut, nom.width + 8, hauteur);
    canvas.drawRect(fond, Paint()..color = const Color(0x99000000));
    nom.paint(canvas, fond.topLeft + const Offset(4, 2));
  }

  // Paysage simple : ciel en dégradé, soleil, collines, arbre au centre et
  // quadrillage léger pour lire le recadrage.
  void _scene(Canvas canvas, Size size) {
    final l = size.width, h = size.height;
    final horizon = h * 0.62;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, l, horizon),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF6E94C2), Color(0xFFE8D8B8)],
        ).createShader(Rect.fromLTWH(0, 0, l, horizon)),
    );
    canvas.drawCircle(
      Offset(l * 0.78, h * 0.28),
      h * 0.07,
      Paint()..color = const Color(0xFFF2C14E),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, horizon)
        ..quadraticBezierTo(l * 0.25, h * 0.45, l * 0.5, horizon)
        ..quadraticBezierTo(l * 0.75, h * 0.5, l, horizon * 0.95)
        ..lineTo(l, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = const Color(0xFF6B7F3A),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.8, l, h * 0.2),
      Paint()..color = const Color(0xFF4B5A22),
    );
    // Arbre au centre : le sujet que chaque cadre garde.
    final pied = Offset(l / 2, h * 0.66);
    canvas.drawRect(
      Rect.fromCenter(
        center: pied.translate(0, -h * 0.04),
        width: l * 0.012,
        height: h * 0.1,
      ),
      Paint()..color = const Color(0xFF5A3E2B),
    );
    canvas.drawCircle(
      pied.translate(0, -h * 0.12),
      h * 0.07,
      Paint()..color = const Color(0xFF3F5A26),
    );
    final grille = Paint()
      ..color = _blanc.withValues(alpha: 0.18)
      ..strokeWidth = 1;
    for (var i = 1; i < 10; i++) {
      canvas.drawLine(Offset(l * i / 10, 0), Offset(l * i / 10, h), grille);
      canvas.drawLine(Offset(0, h * i / 10), Offset(l, h * i / 10), grille);
    }
  }

  @override
  bool shouldRepaint(PeintreCadrage ancien) =>
      ancien.capteur != capteur ||
      ancien.focaleMm != focaleMm ||
      ancien.style != style;
}
