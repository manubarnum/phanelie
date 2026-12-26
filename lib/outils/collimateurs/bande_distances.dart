import 'package:flutter/material.dart';

import '../../calcul/profondeur_champ.dart';
import '../../langues/langues.dart';
import '../../theme/theme.dart';
import '../profondeur_champ/textes_profondeur_champ.dart' show libelleDistance;
import 'textes_collimateurs.dart';

/// La scène de profil : l'appareil à gauche, la zone nette et le cycliste qui
/// approche. Comme le schéma de l'outil Profondeur de champ, mais à une
/// échelle linéaire.
class BandeDistances extends StatelessWidget {
  const BandeDistances({
    super.key,
    required this.zone,
    required this.pointMm,
    required this.sujetMm,
  });

  final ZoneNettete zone;
  final double pointMm, sujetMm;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final style = context.styles.legende.copyWith(color: c.texteSecondaire);
    final echelle = MediaQuery.textScalerOf(context);
    final mesure = TextPainter(
      text: TextSpan(text: context.textes.mapZoneNette, style: style),
      textDirection: TextDirection.ltr,
      textScaler: echelle,
    )..layout();
    final ligne = mesure.height;
    mesure.dispose();
    return Semantics(
      image: true,
      label: descriptionBande(context.textes, zone, pointMm, sujetMm),
      child: Container(
        height: PeintreBande.hauteur(ligne),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(rayonCarte),
        ),
        child: CustomPaint(
          painter: PeintreBande(
            procheM: zone.procheMm / 1000,
            lointaineM: zone.lointaineMm / 1000,
            pointM: pointMm / 1000,
            sujetM: sujetMm / 1000,
            zone: c.graphisme,
            trait: c.trait,
            sujet: c.textePrincipal,
            repere: c.accentTexte,
            style: style,
            textes: context.textes,
            echelleTexte: echelle,
            ligne: ligne,
          ),
        ),
      ),
    );
  }
}

/// Dessin de [BandeDistances] ; distances en mètres.
class PeintreBande extends CustomPainter {
  const PeintreBande({
    required this.procheM,
    required this.lointaineM,
    required this.pointM,
    required this.sujetM,
    required this.zone,
    required this.trait,
    required this.sujet,
    required this.repere,
    required this.style,
    required this.textes,
    required this.echelleTexte,
    required this.ligne,
  });

  /// Bornes de l'échelle, en mètres.
  static const double minM = 14, maxM = 22;

  static const double _marge = 8;
  static const double _hauteurZone = 40;

  /// Hauteur du dessin, pour des lignes de texte de [ligne] dp : une au-dessus
  /// de l'axe, deux en dessous.
  static double hauteur(double ligne) =>
      2 * _marge + _hauteurZone + 10 + 3 * ligne;

  final double procheM, lointaineM, pointM, sujetM;
  final Color zone, trait, sujet, repere;
  final TextStyle style;

  /// Pour écrire les distances.
  final Textes textes;
  final TextScaler echelleTexte;
  final double ligne;

  /// Abscisse de la distance [m] sur un dessin large de [largeur].
  static double abscisse(double m, double largeur) {
    const gauche = 56.0; // après l'appareil et la coupure de l'échelle
    final part = (m.clamp(minM, maxM) - minM) / (maxM - minM);
    return gauche + part * (largeur - 24 - gauche);
  }

  @override
  void paint(Canvas canvas, Size size) {
    double x(double m) => abscisse(m, size.width);
    final hautZone = _marge + ligne + 2;
    final axe = hautZone + _hauteurZone;

    // Zone nette.
    final surface = RRect.fromRectAndRadius(
      Rect.fromLTRB(x(procheM), hautZone, x(lointaineM), axe),
      const Radius.circular(4),
    );
    canvas
      ..drawRRect(surface, Paint()..color = zone.withValues(alpha: 0.35))
      ..drawRRect(
        surface,
        Paint()
          ..color = zone
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    _texte(
      canvas,
      size,
      textes.mapZoneNette,
      Offset(surface.center.dx, _marge),
    );

    // Axe : interrompu entre l'appareil et la première graduation.
    final p = Paint()
      ..color = trait
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(x(minM), axe), Offset(x(maxM), axe), p);
    for (var i = 38.0; i < x(minM) - 4; i += 6) {
      canvas.drawLine(Offset(i, axe), Offset(i + 3, axe), p);
    }
    // Un libellé tous les 2 m, ou plus espacés si le texte est agrandi.
    final libelle = _peintreTexte(libelleDistance(textes, maxM * 1000));
    final place = libelle.width + 8;
    libelle.dispose();
    final metre = x(minM + 1) - x(minM);
    final pas = [
      2,
      4,
      8,
    ].firstWhere((p) => p * metre >= place, orElse: () => 8);
    for (var m = minM.round(); m <= maxM; m++) {
      canvas.drawLine(
        Offset(x(m.toDouble()), axe),
        Offset(x(m.toDouble()), axe + 4),
        p,
      );
      if ((m - minM) % pas == 0) {
        _texte(
          canvas,
          size,
          libelleDistance(textes, m * 1000),
          Offset(x(m.toDouble()), axe + 5),
        );
      }
    }

    // Point : un trait dans la zone, son nom sous l'échelle.
    final xPoint = x(pointM), bas = axe + 7 + ligne;
    canvas
      ..drawLine(
        Offset(xPoint, hautZone),
        Offset(xPoint, axe),
        Paint()
          ..color = repere
          ..strokeWidth = 2,
      )
      ..drawPath(
        Path()
          ..moveTo(xPoint, bas + ligne / 2 - 4)
          ..lineTo(xPoint - 5, bas + ligne / 2 + 4)
          ..lineTo(xPoint + 5, bas + ligne / 2 + 4)
          ..close(),
        Paint()..color = repere,
      );
    // À gauche du repère s'il manque de place à droite (texte agrandi).
    final nom = _peintreTexte(textes.mapPoint, couleur: repere, gras: true);
    final aDroite = xPoint + 9 + nom.width <= size.width - 4;
    nom
      ..paint(
        canvas,
        Offset(aDroite ? xPoint + 9 : xPoint - 9 - nom.width, bas),
      )
      ..dispose();

    _icone(canvas, Icons.photo_camera, Offset(22, axe - 14), 26);
    // L'icône regarde à droite ; le cycliste vient vers l'appareil.
    canvas
      ..save()
      ..translate(x(sujetM), axe - 17)
      ..scale(-1, 1);
    _icone(canvas, Icons.directions_bike, Offset.zero, 32);
    canvas.restore();
  }

  TextPainter _peintreTexte(
    String texte, {
    Color? couleur,
    bool gras = false,
  }) => TextPainter(
    text: TextSpan(
      text: texte,
      style: style.copyWith(
        color: couleur,
        fontWeight: gras ? FontWeight.w700 : null,
      ),
    ),
    textDirection: TextDirection.ltr,
    textScaler: echelleTexte,
  )..layout();

  /// Texte centré sur [haut], sans sortir du dessin.
  void _texte(Canvas canvas, Size size, String texte, Offset haut) {
    final tp = _peintreTexte(texte);
    final gauche = (haut.dx - tp.width / 2).clamp(
      4.0,
      (size.width - tp.width - 4).clamp(4.0, double.infinity),
    );
    tp
      ..paint(canvas, Offset(gauche, haut.dy))
      ..dispose();
  }

  void _icone(Canvas canvas, IconData icone, Offset centre, double taille) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icone.codePoint),
        style: TextStyle(
          fontFamily: icone.fontFamily,
          package: icone.fontPackage,
          fontSize: taille,
          height: 1,
          color: sujet,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp
      ..paint(canvas, centre - Offset(tp.width / 2, tp.height / 2))
      ..dispose();
  }

  @override
  bool shouldRepaint(PeintreBande ancien) =>
      ancien.procheM != procheM ||
      ancien.lointaineM != lointaineM ||
      ancien.pointM != pointM ||
      ancien.sujetM != sujetM ||
      ancien.zone != zone ||
      ancien.trait != trait ||
      ancien.sujet != sujet ||
      ancien.repere != repere ||
      ancien.style != style ||
      ancien.textes != textes ||
      ancien.echelleTexte != echelleTexte ||
      ancien.ligne != ligne;
}
