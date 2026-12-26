import 'dart:ui' show PointMode;

import 'package:flutter/material.dart';

import '../../calcul/soleil.dart';
import '../../commun/format_nombres.dart';
import '../../langues/langues.dart';
import '../../theme/couleurs.dart';
import '../../theme/theme.dart';

/// Bandes « nuit » et « jour » de la frise : couleurs de la charte, les
/// mêmes dans les deux thèmes pour que la nuit reste sombre et le jour clair.
const Color couleurNuitFrise = Color(0xFF161A0E);
const Color couleurJourFrise = Color(0xFFF7F3EC);

/// Encre des repères posés sur les bandes (bords de l'or, contour des
/// soleils, trait « maintenant ») : fixe comme les bandes, pour rester
/// lisible dans les deux thèmes (7,4:1 sur l'or).
const Color encreFrise = Color(0xFF1C1E0F);

/// Couleur de la lumière selon la hauteur du soleil (degrés).
Color couleurLumiere(double hauteurDeg, CouleursPhanelie c) {
  if (hauteurDeg >= hauteurDoreeHautDeg) return couleurJourFrise;
  if (hauteurDeg >= hauteurDoreeBasDeg) return c.heureDoree;
  if (hauteurDeg >= hauteurBleueBasDeg) return c.heureBleue;
  return couleurNuitFrise;
}

/// Frise de la journée de 0 h à 24 h (heure du téléphone) : nuit, heure
/// bleue, heure dorée et jour, courbe de la hauteur du soleil, lever,
/// coucher et heure actuelle si c'est aujourd'hui.
class FriseJournee extends StatelessWidget {
  const FriseJournee({
    super.key,
    required this.jour,
    required this.latitude,
    required this.longitude,
    required this.creneaux,
    this.maintenant,
  });

  /// Jour affiché, dans le fuseau du téléphone (minuit local).
  final DateTime jour;
  final double latitude;
  final double longitude;
  final CreneauxLumiere creneaux;
  final DateTime? maintenant;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final echelle = MediaQuery.textScalerOf(context);
    final style = s.legende.copyWith(color: c.texteSecondaire);
    return Semantics(
      image: true,
      label: context.textes.heureFriseLue,
      child: SizedBox(
        height: 80 + echelle.scale(style.fontSize ?? 12) * 1.4,
        width: double.infinity,
        child: CustomPaint(
          painter: PeintreFrise(
            jour: DateTime(jour.year, jour.month, jour.day),
            latitude: latitude,
            longitude: longitude,
            creneaux: creneaux,
            maintenant: maintenant,
            couleurs: c,
            styleTexte: style,
            echelleTexte: echelle,
          ),
        ),
      ),
    );
  }
}

/// Dessin de [FriseJournee].
class PeintreFrise extends CustomPainter {
  PeintreFrise({
    required this.jour,
    required this.latitude,
    required this.longitude,
    required this.creneaux,
    required this.maintenant,
    required this.couleurs,
    required this.styleTexte,
    required this.echelleTexte,
  });

  final DateTime jour;
  final double latitude;
  final double longitude;
  final CreneauxLumiere creneaux;
  final DateTime? maintenant;
  final CouleursPhanelie couleurs;
  final TextStyle styleTexte;
  final TextScaler echelleTexte;

  static const int _pasMinutes = 5;
  static const double _haut = 4;
  static const double _hauteurBande = 64;

  @override
  void paint(Canvas canvas, Size size) {
    final largeur = size.width;
    final fin = DateTime(jour.year, jour.month, jour.day + 1);
    // Une journée peut durer 23 ou 25 h (changement d'heure).
    final minutesJour = fin.difference(jour).inMinutes;
    const milieu = _haut + _hauteurBande / 2;

    double x(DateTime t) =>
        (t.difference(jour).inSeconds / 60 / minutesJour * largeur).clamp(
          0,
          largeur,
        );

    final cadre = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, _haut, largeur, _hauteurBande),
      const Radius.circular(8),
    );
    canvas.save();
    canvas.clipRRect(cadre);

    // Bandes de lumière, tranche par tranche, et courbe de hauteur.
    final courbe = <Offset>[];
    final bandesDorees = <Rect>[];
    for (var m = 0; m < minutesJour; m += _pasMinutes) {
      final t = jour
          .add(const Duration(minutes: _pasMinutes ~/ 2))
          .add(Duration(minutes: m));
      final h = positionSoleil(t, latitude, longitude).hauteurDeg;
      final x0 = m / minutesJour * largeur;
      final x1 = (m + _pasMinutes) / minutesJour * largeur;
      final bande = Rect.fromLTRB(x0, _haut, x1 + 0.5, _haut + _hauteurBande);
      final couleur = couleurLumiere(h, couleurs);
      canvas.drawRect(bande, Paint()..color = couleur);
      if (couleur == couleurs.heureDoree) bandesDorees.add(bande);
      courbe.add(Offset((x0 + x1) / 2, milieu - h / 90 * _hauteurBande / 2));
    }

    // Trait encre au bord des créneaux d'heure dorée, dans les deux
    // thèmes : le bord or / jour n'a que 2,1:1 de contraste.
    final trait = Paint()
      ..color = encreFrise
      ..strokeWidth = 1;
    for (var i = 0; i < bandesDorees.length; i++) {
      final b = bandesDorees[i];
      final debut = i == 0 || bandesDorees[i - 1].right < b.left - 1;
      final finBande =
          i == bandesDorees.length - 1 ||
          bandesDorees[i + 1].left > b.right + 1;
      if (debut) {
        canvas.drawLine(b.topLeft, b.bottomLeft, trait);
      }
      if (finBande) {
        canvas.drawLine(
          b.topRight.translate(-0.5, 0),
          b.bottomRight.translate(-0.5, 0),
          trait,
        );
      }
    }

    // Ligne d'horizon et courbe du soleil, lisibles sur fond clair et sombre.
    final gris = couleurs.trait;
    canvas.drawLine(
      const Offset(0, milieu),
      Offset(largeur, milieu),
      Paint()
        ..color = gris.withValues(alpha: 0.6)
        ..strokeWidth = 1,
    );
    canvas.drawPoints(
      PointMode.polygon,
      courbe,
      Paint()
        ..color = gris
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
    canvas.drawRRect(
      cadre,
      Paint()
        ..color = couleurs.trait
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Lever et coucher : soleil posé sur l'horizon.
    for (final t in [creneaux.lever, creneaux.coucher]) {
      if (t == null) continue;
      final local = t.toLocal();
      if (local.isBefore(jour) || !local.isBefore(fin)) continue;
      final centre = Offset(x(local), milieu);
      canvas.drawCircle(centre, 6, Paint()..color = couleurs.heureDoree);
      canvas.drawCircle(
        centre,
        6,
        Paint()
          ..color = encreFrise
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }

    // Heure actuelle : trait crème cerné d'encre, lisible sur toutes les
    // bandes (l'accent s'effaçait sur l'heure bleue et l'heure dorée).
    final n = maintenant;
    if (n != null && !n.isBefore(jour) && n.isBefore(fin)) {
      final xn = x(n);
      final haut = Offset(xn, _haut - 2);
      final bas = Offset(xn, _haut + _hauteurBande + 2);
      canvas.drawLine(
        haut,
        bas,
        Paint()
          ..color = encreFrise
          ..strokeWidth = 5,
      );
      canvas.drawLine(
        haut,
        bas,
        Paint()
          ..color = couleurJourFrise
          ..strokeWidth = 2,
      );
    }

    // Graduations : 0 h, 6 h, 12 h, 18 h, 24 h.
    final traitGraduation = Paint()
      ..color = couleurs.texteSecondaire
      ..strokeWidth = 1;
    // Une heure qui toucherait la précédente (grande taille de texte) n'est
    // pas écrite.
    var libre = double.negativeInfinity;
    for (var h = 0; h <= 24; h += 6) {
      final xh = x(DateTime(jour.year, jour.month, jour.day, h));
      canvas.drawLine(
        Offset(xh, _haut + _hauteurBande),
        Offset(xh, _haut + _hauteurBande + 4),
        traitGraduation,
      );
      final tp = TextPainter(
        text: TextSpan(text: '$h${espaceInsecable}h', style: styleTexte),
        textDirection: TextDirection.ltr,
        textScaler: echelleTexte,
      )..layout();
      final gauche = (xh - tp.width / 2).clamp(0, largeur - tp.width);
      if (gauche >= libre) {
        tp.paint(canvas, Offset(gauche.toDouble(), _haut + _hauteurBande + 6));
        libre = gauche + tp.width + 4;
      }
      tp.dispose();
    }
  }

  @override
  bool shouldRepaint(PeintreFrise ancien) =>
      ancien.jour != jour ||
      ancien.latitude != latitude ||
      ancien.longitude != longitude ||
      ancien.maintenant != maintenant ||
      ancien.couleurs != couleurs ||
      ancien.styleTexte != styleTexte ||
      ancien.echelleTexte != echelleTexte;
}
