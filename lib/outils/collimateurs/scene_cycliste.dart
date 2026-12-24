// Un cycliste qui approche : la scène du mode Mouvement. Une loupe grossit
// son visage six fois : ses détails (cils, reflets, barbe) montrent la perte
// de netteté, invisible sur l'image entière.

import 'dart:math';

import 'package:flutter/material.dart';

import 'peintre_calque.dart';

/// Hauteur de l'horizon dans le cadre : ce qui est à hauteur de l'appareil, à
/// un mètre du sol, y reste quelle que soit sa distance.
const double _horizon = 0.43;
const double _hauteurAppareil = 1;

/// Un mètre vu à [distanceM], en part de la hauteur du cadre : 200 mm de
/// focale, 24 mm de hauteur de capteur.
double _metre(double distanceM) => 200 / 24 / distanceM;

/// Le fond, à 60 m : la lisière d'un bois, où s'enfonce un chemin.
class PeintreSousBois extends PeintreCalque {
  const PeintreSousBois();

  static const double _gauche = -debord, _droite = 1.5 + debord;
  static const double _haut = -debord, _bas = 1 + debord;

  /// Pied des arbres, au sol à 60 m.
  static final double _lisiere = _horizon + _metre(60);

  @override
  void dessiner(Canvas canvas) {
    final alea = Random(21);
    double auHasard(double de, double a) => de + (a - de) * alea.nextDouble();

    // Feuillage : sombre au milieu, où le chemin s'enfonce.
    final bois = Rect.fromLTRB(_gauche, _haut, _droite, _lisiere + 0.02);
    canvas.drawRect(
      bois,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, 0.55),
          radius: 0.9,
          colors: [Color(0xFF1F3B22), Color(0xFF2F5A31), Color(0xFF47793F)],
          stops: [0, 0.45, 1],
        ).createShader(bois),
    );
    for (final (x, largeur) in const [
      (0.03, 0.050),
      (0.25, 0.036),
      (0.45, 0.046),
      (1.06, 0.040),
      (1.25, 0.052),
      (1.45, 0.038),
    ]) {
      canvas
        ..drawRect(
          Rect.fromLTRB(x, _haut, x + largeur, _lisiere),
          plein(0xFF4E3C2E),
        )
        ..drawRect(
          Rect.fromLTRB(x, _haut, x + largeur * 0.35, _lisiere),
          plein(0xFF7B624C),
        );
    }
    const tons = [0xFF2A5230, 0xFF3E723C, 0xFF5C9450, 0xFF8DBA66, 0xFFD5E9E4];
    final touffes = [for (final _ in tons) <Rect>[]];
    for (var i = 0; i < 1100; i++) {
      final p = Offset(auHasard(_gauche, _droite), auHasard(_haut, 0.52));
      // De 0, au pied du bois et au milieu, à 1, en haut et sur les côtés.
      final jour =
          (0.5 - p.dy) * 0.9 + (p.dx - 0.75).abs() * 0.7 + auHasard(-0.2, 0.2);
      final ton = (jour * 4.4).floor().clamp(0, tons.length - 1);
      final r = auHasard(0.010, 0.024);
      touffes[ton].add(
        Rect.fromCenter(center: p, width: 2.4 * r, height: 1.7 * r),
      );
    }
    for (final (i, ton) in tons.indexed) {
      canvas.drawPath(taches(touffes[i]), plein(ton));
    }

    // Herbe, puis chemin : ses bords se rejoignent à l'horizon.
    canvas.drawRect(
      Rect.fromLTRB(_gauche, _lisiere, _droite, _bas),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7FA04C), Color(0xFFA9C46C), Color(0xFF8DAE58)],
          stops: [0, 0.35, 1],
        ).createShader(Rect.fromLTRB(_gauche, _lisiere, _droite, _bas)),
    );
    final chemin = Rect.fromLTRB(0.56, 0, 0.94, 1);
    for (final couleur in const [0xFF3B6A3A, 0xFF558A48, 0xFF7FAE5A]) {
      final buissons = [
        for (var i = 0; i < 70; i++)
          ovale(
            auHasard(_gauche, _droite),
            _lisiere + auHasard(-0.045, 0.012),
            auHasard(0.014, 0.034),
            auHasard(0.010, 0.022),
          ),
      ];
      buissons.removeWhere((b) => chemin.contains(b.center));
      canvas.drawPath(taches(buissons), plein(couleur));
    }
    for (final couleur in const [0xFF5E8240, 0xFFC5D98A]) {
      canvas.drawPath(
        traits([
          for (var i = 0; i < 260; i++)
            () {
              final pied = Offset(
                auHasard(_gauche, _droite),
                auHasard(_lisiere, _bas),
              );
              final h = 0.10 * (pied.dy - _horizon);
              return (pied, pied + Offset(auHasard(-0.3, 0.3) * h, -h));
            }(),
        ]),
        trait(couleur, 0.004),
      );
    }
    // Largeur au sol en m, de part et d'autre de l'axe.
    Path bande(double de, double a, double haut) => Path()
      ..moveTo(0.75 + de * (haut - _horizon), haut)
      ..lineTo(0.75 + a * (haut - _horizon), haut)
      ..lineTo(0.75 + a * (_bas - _horizon), _bas)
      ..lineTo(0.75 + de * (_bas - _horizon), _bas)
      ..close();
    canvas
      ..drawPath(bande(-1.25, 1.25, 0.49), plein(0xFF6F5E45))
      ..drawPath(
        bande(-1.25, 1.25, _lisiere),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: const [Color(0xFFA08961), Color(0xFFD9C39B)],
          ).createShader(Rect.fromLTRB(0, _lisiere, 1.5, 0.78)),
      );
    for (final x in const [-0.62, 0.62]) {
      canvas.drawPath(bande(x - 0.16, x + 0.16, _lisiere), plein(0x40806843));
    }
    Rect caillou() {
      final y = auHasard(_lisiere, _bas), p = y - _horizon;
      return ovale(
        0.75 + auHasard(-1.2, 1.2) * p,
        y,
        auHasard(0.010, 0.030) * p,
        auHasard(0.006, 0.014) * p,
      );
    }

    for (final couleur in const [0xFFB39A70, 0xFFF0E1C2, 0xFF94805E]) {
      canvas.drawPath(
        taches([for (var i = 0; i < 90; i++) caillou()]),
        plein(couleur),
      );
    }
    // Touffes d'herbe sur les bords du chemin.
    for (final couleur in const [0xFF6C9145, 0xFF9DBD62]) {
      canvas.drawPath(
        traits([
          for (var i = 0; i < 150; i++)
            () {
              final y = auHasard(_lisiere, _bas), p = y - _horizon;
              final cote = i.isEven ? 1 : -1;
              final pied = Offset(0.75 + cote * auHasard(1.18, 1.34) * p, y);
              return (
                pied,
                pied + Offset(auHasard(-0.05, 0.05) * p, -0.14 * p),
              );
            }(),
        ]),
        trait(couleur, 0.006),
      );
    }
  }
}

/// Le sujet : un cycliste de face, sur un VTT, qui grandit en approchant.
/// Dessiné en mètres, sur l'axe du chemin : y vaut 0 au sol, et devient
/// négatif en montant.
class PeintreCycliste extends PeintreCalque {
  const PeintreCycliste(this.distanceM);

  final double distanceM;

  /// Hauteur du visage, au-dessous des yeux, en m.
  static const double _hauteurVisage = 1.487;

  /// Centre du visage, en parts du cadre.
  static Offset visage(double distanceM) => Offset(
    0.5,
    _horizon - (_hauteurVisage - _hauteurAppareil) * _metre(distanceM),
  );

  static const _peau = 0xFFEBB48F,
      _peauOmbre = 0xFFC98B66,
      _maillot = 0xFF2C7F93,
      _maillotOmbre = 0xFF1B5664,
      _jaune = 0xFFF2C230,
      _blanc = 0xFFFBF9F2,
      _noir = 0xFF26272C,
      _gris = 0xFF5A5D66,
      _metal = 0xFFBDC1C8,
      _rouge = 0xFFB8322A;

  @override
  bool shouldRepaint(PeintreCycliste ancien) => ancien.distanceM != distanceM;

  @override
  void dessiner(Canvas canvas) {
    canvas
      ..save()
      ..translate(0.75, _horizon)
      ..scale(_metre(distanceM))
      ..translate(0, _hauteurAppareil)
      ..drawOval(ovale(0, -0.004, 0.36, 0.026), plein(0x66302418));
    _jambes(canvas);
    _buste(canvas);
    _roue(canvas);
    _bras(canvas);
    _guidon(canvas);
    _tete(canvas);
    canvas.restore();
  }

  /// Dessine un côté, puis l'autre en miroir.
  static void _desDeuxCotes(Canvas canvas, void Function() dessin) {
    dessin();
    canvas
      ..save()
      ..scale(-1, 1);
    dessin();
    canvas.restore();
  }

  /// Pédale basse à gauche, haute à droite.
  static void _jambes(Canvas canvas) {
    for (final (cote, montee) in const [(-1.0, 0.0), (1.0, 0.33)]) {
      canvas
        ..save()
        ..scale(cote, 1);
      // Manivelle et pédale.
      canvas
        ..drawLine(
          const Offset(0.085, -0.34),
          Offset(0.092, -0.175 - montee),
          trait(_gris, 0.024),
        )
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(0.085, -0.182 - montee, 0.105, 0.022),
            const Radius.circular(0.006),
          ),
          plein(_noir),
        );
      final genou = -0.72 - montee * 0.55;
      final cheville = -0.29 - montee;
      canvas
        // Mollet.
        ..drawPath(
          Path()
            ..moveTo(0.082, genou)
            ..cubicTo(
              0.078,
              genou + 0.16,
              0.098,
              cheville - 0.12,
              0.104,
              cheville,
            )
            ..lineTo(0.166, cheville)
            ..cubicTo(0.178, cheville - 0.12, 0.206, genou + 0.14, 0.188, genou)
            ..close(),
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(_peauOmbre), Color(_peau), Color(_peauOmbre)],
            ).createShader(const Rect.fromLTRB(0.075, -1, 0.205, 0)),
        )
        // Cuisse, dans le cuissard.
        ..drawPath(
          Path()
            ..moveTo(0.020, -1.02)
            ..lineTo(0.200, -1.02)
            ..cubicTo(
              0.222,
              genou - 0.12,
              0.212,
              genou - 0.06,
              0.196,
              genou - 0.015,
            )
            ..quadraticBezierTo(0.135, genou + 0.012, 0.074, genou - 0.015)
            ..cubicTo(0.050, genou - 0.10, 0.030, genou - 0.14, 0.020, -1.02)
            ..close(),
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF1C1D21), Color(0xFF3A3C44), Color(0xFF222328)],
            ).createShader(const Rect.fromLTRB(0.02, -1, 0.215, 0)),
        )
        ..drawPath(
          arc(
            Offset(0.074, genou - 0.022),
            Offset(0.135, genou + 0.004),
            Offset(0.196, genou - 0.022),
          ),
          trait(_jaune, 0.010),
        )
        // Rotule.
        ..drawPath(
          arc(
            Offset(0.108, genou + 0.035),
            Offset(0.135, genou + 0.072),
            Offset(0.164, genou + 0.035),
          ),
          trait(_peauOmbre, 0.007),
        )
        // Chaussette et chaussure.
        ..drawRect(
          Rect.fromLTRB(0.101, cheville - 0.055, 0.169, cheville + 0.03),
          plein(_blanc),
        )
        ..drawLine(
          Offset(0.102, cheville - 0.035),
          Offset(0.168, cheville - 0.035),
          trait(_maillot, 0.012),
        )
        ..drawRRect(
          RRect.fromLTRBAndCorners(
            0.090,
            cheville + 0.012,
            0.180,
            cheville + 0.110,
            topLeft: const Radius.circular(0.034),
            topRight: const Radius.circular(0.034),
            bottomLeft: const Radius.circular(0.018),
            bottomRight: const Radius.circular(0.018),
          ),
          plein(0xFF34363F),
        )
        ..drawLine(
          Offset(0.098, cheville + 0.098),
          Offset(0.172, cheville + 0.098),
          trait(_jaune, 0.012),
        )
        ..drawPath(
          traits([
            for (final y in const [0.035, 0.053, 0.071])
              (Offset(0.118, cheville + y), Offset(0.152, cheville + y)),
          ]),
          trait(_metal, 0.006),
        )
        ..restore();
    }
  }

  static void _buste(Canvas canvas) {
    final buste = Path()
      ..moveTo(0, -1.435)
      ..lineTo(0.058, -1.440)
      ..quadraticBezierTo(0.140, -1.428, 0.200, -1.395)
      ..quadraticBezierTo(0.246, -1.365, 0.238, -1.290)
      ..cubicTo(0.216, -1.160, 0.200, -1.060, 0.182, -0.960)
      ..lineTo(-0.182, -0.960)
      ..cubicTo(-0.200, -1.060, -0.216, -1.160, -0.238, -1.290)
      ..quadraticBezierTo(-0.246, -1.365, -0.200, -1.395)
      ..quadraticBezierTo(-0.140, -1.428, -0.058, -1.440)
      ..close();
    canvas
      ..drawPath(
        buste,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3F9FB4), Color(_maillot), Color(0xFF17424E)],
            stops: [0, 0.4, 1],
          ).createShader(const Rect.fromLTRB(-0.24, -1.44, 0.24, -0.96)),
      )
      ..save()
      ..clipPath(buste);
    // Bandes de la poitrine.
    for (final (y, couleur, largeur) in const [
      (-1.262, _blanc, 0.040),
      (-1.218, _jaune, 0.030),
    ]) {
      canvas.drawPath(
        arc(Offset(-0.26, y), Offset(0, y + 0.075), Offset(0.26, y)),
        trait(couleur, largeur),
      );
    }
    // Plis, fermeture.
    _desDeuxCotes(canvas, () {
      for (final (a, c, b) in const [
        (Offset(0.205, -1.300), Offset(0.150, -1.255), Offset(0.075, -1.262)),
        (Offset(0.200, -1.180), Offset(0.140, -1.120), Offset(0.070, -1.115)),
        (Offset(0.190, -1.110), Offset(0.140, -1.060), Offset(0.090, -1.055)),
      ]) {
        canvas.drawPath(arc(a, c, b), trait(0x55123A45, 0.010));
      }
    });
    canvas
      ..drawLine(
        const Offset(0, -1.43),
        const Offset(0, -1.00),
        trait(_maillotOmbre, 0.007),
      )
      ..restore()
      // Cou, puis col.
      ..drawPath(
        Path()
          ..moveTo(-0.052, -1.470)
          ..lineTo(0.052, -1.470)
          ..lineTo(0.058, -1.425)
          ..quadraticBezierTo(0, -1.360, -0.058, -1.425)
          ..close(),
        plein(0xFFB87A57),
      );
    _desDeuxCotes(canvas, () {
      canvas.drawPath(
        arc(
          const Offset(0.066, -1.446),
          const Offset(0.052, -1.392),
          const Offset(0, -1.376),
        ),
        trait(_maillotOmbre, 0.024),
      );
    });
  }

  static void _roue(Canvas canvas) {
    // Pneu et ses crampons.
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(-0.031, -0.735, 0.031, 0),
          const Radius.circular(0.031),
        ),
        plein(0xFF2A292B),
      )
      ..drawPath(
        traits([
          for (var y = -0.705; y < -0.02; y += 0.034) ...[
            (Offset(-0.017, y), Offset(-0.004, y + 0.011)),
            (Offset(0.017, y), Offset(0.004, y + 0.011)),
            (Offset(-0.027, y + 0.012), Offset(-0.027, y + 0.022)),
            (Offset(0.027, y + 0.012), Offset(0.027, y + 0.022)),
          ],
        ]),
        trait(0xFF67645E, 0.008),
      )
      // Moyeu et disque de frein.
      ..drawLine(
        const Offset(-0.084, -0.365),
        const Offset(0.084, -0.365),
        trait(_metal, 0.018),
      )
      ..drawOval(ovale(0.040, -0.365, 0.004, 0.085), plein(_metal));
    // Fourche suspendue.
    _desDeuxCotes(canvas, () {
      canvas
        ..drawRect(
          const Rect.fromLTRB(0.046, -0.88, 0.071, -0.70),
          plein(0xFFC9973B),
        )
        ..drawRect(
          const Rect.fromLTRB(0.051, -0.88, 0.056, -0.70),
          plein(0xFFF3D58C),
        )
        ..drawPath(
          Path()
            ..moveTo(0.041, -0.72)
            ..lineTo(0.077, -0.72)
            ..lineTo(0.081, -0.350)
            ..lineTo(0.050, -0.350)
            ..close(),
          plein(_noir),
        )
        ..drawLine(
          const Offset(0.050, -0.70),
          const Offset(0.056, -0.40),
          trait(_gris, 0.006),
        );
    });
    canvas
      ..drawPath(
        arc(
          const Offset(-0.060, -0.705),
          const Offset(0, -0.835),
          const Offset(0.060, -0.705),
        ),
        trait(_noir, 0.030),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(-0.086, -0.925, 0.086, -0.868),
          const Radius.circular(0.018),
        ),
        plein(_noir),
      )
      ..drawRect(
        const Rect.fromLTRB(-0.030, -1.04, 0.030, -0.915),
        plein(_rouge),
      );
  }

  static void _bras(Canvas canvas) => _desDeuxCotes(canvas, () {
    canvas
      // Avant-bras.
      ..drawPath(
        Path()
          ..moveTo(0.272, -1.095)
          ..cubicTo(0.276, -1.150, 0.292, -1.200, 0.312, -1.238)
          ..lineTo(0.392, -1.205)
          ..cubicTo(0.388, -1.160, 0.360, -1.120, 0.342, -1.090)
          ..close(),
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(_peauOmbre), Color(_peau), Color(_peauOmbre)],
          ).createShader(const Rect.fromLTRB(0.27, -1.24, 0.39, -1.09)),
      )
      // Manche, et son revers.
      ..drawPath(
        Path()
          ..moveTo(0.160, -1.402)
          ..quadraticBezierTo(0.232, -1.400, 0.268, -1.352)
          ..lineTo(0.402, -1.222)
          ..quadraticBezierTo(0.372, -1.196, 0.310, -1.226)
          ..lineTo(0.205, -1.290)
          ..close(),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF48A8BD), Color(_maillot), Color(_maillotOmbre)],
          ).createShader(const Rect.fromLTRB(0.16, -1.40, 0.40, -1.20)),
      )
      ..drawPath(
        arc(
          const Offset(0.396, -1.226),
          const Offset(0.368, -1.206),
          const Offset(0.316, -1.232),
        ),
        trait(_jaune, 0.014),
      );
  });

  static void _guidon(Canvas canvas) {
    // Câbles, cintre, poignées.
    _desDeuxCotes(canvas, () {
      canvas.drawPath(
        Path()
          ..moveTo(0.205, -1.060)
          ..cubicTo(0.200, -0.960, 0.100, -0.880, 0.040, -0.900),
        trait(_noir, 0.007),
      );
    });
    canvas.drawPath(
      Path()
        ..moveTo(-0.390, -1.066)
        ..lineTo(-0.150, -1.066)
        ..cubicTo(-0.100, -1.066, -0.090, -1.035, -0.045, -1.035)
        ..lineTo(0.045, -1.035)
        ..cubicTo(0.090, -1.035, 0.100, -1.066, 0.150, -1.066)
        ..lineTo(0.390, -1.066),
      trait(_noir, 0.030),
    );
    _desDeuxCotes(canvas, () {
      canvas
        ..drawLine(
          const Offset(0.245, -1.066),
          const Offset(0.390, -1.066),
          trait(0xFF3B3D45, 0.040),
        )
        // Levier de frein, sous l'index.
        ..drawPath(
          Path()
            ..moveTo(0.205, -1.050)
            ..quadraticBezierTo(0.225, -1.012, 0.352, -1.004),
          trait(_metal, 0.013),
        );
      // Gant : le dos, les doigts repliés, l'index sur le frein.
      canvas
        ..drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(0.250, -1.118, 0.362, -1.034),
            const Radius.circular(0.034),
          ),
          plein(0xFF33353E),
        )
        ..drawLine(
          const Offset(0.268, -1.078),
          const Offset(0.268, -1.006),
          trait(0xFF33353E, 0.026),
        )
        ..drawPath(
          traits([
            for (final x in const [0.284, 0.309, 0.334])
              (Offset(x, -1.078), Offset(x, -1.042)),
          ]),
          trait(0xFF17181B, 0.005),
        )
        ..drawPath(
          arc(
            const Offset(0.268, -1.094),
            const Offset(0.306, -1.112),
            const Offset(0.346, -1.092),
          ),
          trait(_jaune, 0.012),
        );
    });

    // Plaque de cadre, numéro 27.
    final plaque = Path()
      ..moveTo(-0.104, -1.092)
      ..lineTo(0.104, -1.092)
      ..quadraticBezierTo(0.120, -1.092, 0.118, -1.076)
      ..lineTo(0.104, -0.930)
      ..quadraticBezierTo(0.102, -0.914, 0.088, -0.914)
      ..lineTo(-0.088, -0.914)
      ..quadraticBezierTo(-0.102, -0.914, -0.104, -0.930)
      ..lineTo(-0.118, -1.076)
      ..quadraticBezierTo(-0.120, -1.092, -0.104, -1.092)
      ..close();
    canvas
      ..drawPath(plaque, plein(_blanc))
      ..save()
      ..clipPath(plaque)
      ..drawRect(
        const Rect.fromLTRB(-0.13, -1.10, 0.13, -1.058),
        plein(0xFF7A5579),
      )
      ..restore()
      ..drawPath(plaque, trait(_noir, 0.005))
      ..drawPath(
        Path()
          ..moveTo(-0.063, -1.012)
          ..cubicTo(-0.058, -1.048, -0.012, -1.044, -0.014, -1.010)
          ..cubicTo(-0.016, -0.982, -0.052, -0.966, -0.064, -0.938)
          ..lineTo(-0.012, -0.938)
          ..moveTo(0.012, -1.032)
          ..lineTo(0.064, -1.032)
          ..quadraticBezierTo(0.038, -0.990, 0.032, -0.938),
        trait(_noir, 0.015),
      );
    _desDeuxCotes(canvas, () {
      canvas.drawCircle(const Offset(0.092, -1.074), 0.006, plein(0xFFE9E4EC));
    });
  }

  static void _tete(Canvas canvas) {
    final visage = Path()
      ..moveTo(0, -1.610)
      ..cubicTo(0.060, -1.610, 0.084, -1.572, 0.082, -1.520)
      ..cubicTo(0.081, -1.468, 0.066, -1.424, 0.040, -1.398)
      ..cubicTo(0.026, -1.384, 0.013, -1.380, 0, -1.380)
      ..cubicTo(-0.013, -1.380, -0.026, -1.384, -0.040, -1.398)
      ..cubicTo(-0.066, -1.424, -0.081, -1.468, -0.082, -1.520)
      ..cubicTo(-0.084, -1.572, -0.060, -1.610, 0, -1.610)
      ..close();
    _desDeuxCotes(canvas, () {
      canvas
        ..drawOval(ovale(0.085, -1.507, 0.013, 0.030), plein(_peau))
        ..drawPath(
          arc(
            const Offset(0.088, -1.528),
            const Offset(0.098, -1.508),
            const Offset(0.086, -1.488),
          ),
          trait(_peauOmbre, 0.004),
        );
    });
    canvas.drawPath(
      visage,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.2, 0.05),
          radius: 0.62,
          colors: [Color(0xFFF8CDAB), Color(_peau), Color(0xFFC58660)],
          stops: [0, 0.6, 1],
        ).createShader(const Rect.fromLTRB(-0.085, -1.61, 0.085, -1.38)),
    );

    // Barbe de quelques jours.
    final alea = Random(8);
    final barbe = <(Offset, Offset)>[];
    for (var i = 0; i < 900; i++) {
      final p = Offset(
        0.17 * alea.nextDouble() - 0.085,
        -1.462 + 0.08 * alea.nextDouble(),
      );
      final joue = p.dy < -1.440 && p.dx.abs() < 0.050 && p.dx.abs() > 0.026;
      if (visage.contains(p) && !joue) {
        barbe.add((p, p + Offset(p.dx * 0.015, 0.0019)));
      }
    }
    canvas.drawPath(traits(barbe), trait(0x855B3A29, 0.0008));

    final joue = ovale(0.048, -1.464, 0.026, 0.020);
    _desDeuxCotes(canvas, () {
      canvas
        // Joue, puis pli du sourire.
        ..drawOval(
          joue,
          Paint()
            ..shader = const RadialGradient(
              colors: [Color(0x4DD9604A), Color(0x00D9604A)],
            ).createShader(joue),
        )
        ..drawPath(
          arc(
            const Offset(0.020, -1.470),
            const Offset(0.040, -1.458),
            const Offset(0.040, -1.434),
          ),
          trait(0xFFBB7A56, 0.0016),
        );
    });
    _nezEtBouche(canvas);
    _desDeuxCotes(canvas, () => _oeil(canvas));
    // Reflet dans l'œil : du même côté des deux.
    for (final x in const [-0.0355, 0.0305]) {
      canvas.drawCircle(Offset(x, -1.5142), 0.0017, plein(0xFFFFFFFF));
    }
    _casque(canvas);
    _lunettes(canvas);
  }

  static void _nezEtBouche(Canvas canvas) {
    canvas
      ..drawPath(
        arc(
          const Offset(0.0075, -1.506),
          const Offset(0.0085, -1.484),
          const Offset(0.0165, -1.467),
        ),
        trait(0xFFCB8C66, 0.0026),
      )
      ..drawOval(ovale(-0.0024, -1.488, 0.0026, 0.019), plein(0x73FFE9D6))
      ..drawPath(
        arc(
          const Offset(-0.0100, -1.4585),
          const Offset(0, -1.4520),
          const Offset(0.0100, -1.4585),
        ),
        trait(0xFFA3633F, 0.0019),
      );
    _desDeuxCotes(canvas, () {
      canvas
        ..drawPath(
          arc(
            const Offset(0.0125, -1.4735),
            const Offset(0.0225, -1.4650),
            const Offset(0.0130, -1.4590),
          ),
          trait(0xFFB5734E, 0.0019),
        )
        ..drawOval(ovale(0.0068, -1.4600, 0.0036, 0.0017), plein(0xFF5E3220));
    });

    const gauche = Offset(-0.0300, -1.4400), droite = Offset(0.0300, -1.4400);
    Path sourire(double haut, double bas) => Path()
      ..moveTo(gauche.dx, gauche.dy)
      ..quadraticBezierTo(0, haut, droite.dx, droite.dy)
      ..quadraticBezierTo(0, bas, gauche.dx, gauche.dy)
      ..close();
    canvas
      ..drawPath(sourire(-1.4300, -1.4020), plein(0xFF6E2521))
      ..drawPath(sourire(-1.4300, -1.4130), plein(0xFFFFFDF8))
      ..drawPath(
        traits([
          for (final x in const [-0.0135, -0.0068, 0.0, 0.0068, 0.0135])
            (
              Offset(x, -1.4345 - x.abs() * 0.08),
              Offset(x, -1.4282 - x.abs() * 0.14),
            ),
        ]),
        trait(0xFFD9D2C6, 0.0007),
      )
      ..drawPath(
        arc(gauche, const Offset(0, -1.4300), droite),
        trait(0xFFB25A4B, 0.0032),
      )
      ..drawPath(
        arc(gauche, const Offset(0, -1.4000), droite),
        trait(0xFFCB7565, 0.0044),
      )
      ..drawPath(
        arc(
          const Offset(-0.0100, -1.4030),
          const Offset(0, -1.3990),
          const Offset(0.0100, -1.4030),
        ),
        trait(0x99B5734E, 0.0020),
      );
  }

  static void _oeil(Canvas canvas) {
    const interne = Offset(0.0170, -1.5095), externe = Offset(0.0505, -1.5115);
    final oeil = Path()
      ..moveTo(interne.dx, interne.dy)
      ..quadraticBezierTo(0.0330, -1.5270, externe.dx, externe.dy)
      ..quadraticBezierTo(0.0340, -1.5000, interne.dx, interne.dy)
      ..close();
    final sourcil = arc(
      const Offset(0.0125, -1.5405),
      const Offset(0.0370, -1.5535),
      const Offset(0.0590, -1.5405),
    );
    canvas
      ..drawPath(oeil, plein(0xFFFDFBF6))
      ..save()
      ..clipPath(oeil)
      ..drawCircle(const Offset(0.0332, -1.5122), 0.0072, plein(0xFF234B49))
      ..drawCircle(const Offset(0.0332, -1.5122), 0.0060, plein(0xFF4B918A))
      ..drawPath(
        traits([
          for (var i = 0; i < 14; i++)
            (
              const Offset(0.0332, -1.5122) +
                  Offset.fromDirection(i * pi / 7, 0.0032),
              const Offset(0.0332, -1.5122) +
                  Offset.fromDirection(i * pi / 7, 0.0055),
            ),
        ]),
        trait(0xFF8CC7BD, 0.0006),
      )
      ..drawCircle(const Offset(0.0332, -1.5122), 0.0031, plein(0xFF0E0F10))
      ..restore()
      // Paupières et cils.
      ..drawPath(
        arc(interne, const Offset(0.0330, -1.5270), externe),
        trait(0xFF3B2518, 0.0026),
      )
      ..drawPath(
        arc(interne, const Offset(0.0340, -1.5000), externe),
        trait(0xFFB57C5A, 0.0011),
      )
      ..drawPath(
        traits(const [
          (Offset(0.0290, -1.5185), Offset(0.0280, -1.5222)),
          (Offset(0.0340, -1.5192), Offset(0.0342, -1.5232)),
          (Offset(0.0390, -1.5183), Offset(0.0404, -1.5222)),
          (Offset(0.0436, -1.5163), Offset(0.0462, -1.5196)),
          (Offset(0.0476, -1.5135), Offset(0.0512, -1.5158)),
        ]),
        trait(0xFF3B2518, 0.0012),
      )
      // Sourcil, poil à poil.
      ..drawPath(sourcil, trait(0x8C4A3222, 0.0032))
      ..drawPath(
        traits([
          for (final (t, p, v) in leLong(sourcil, 30))
            (
              p + Offset(0, 0.0016),
              p + v * 0.0042 + Offset(0, 0.0010 - 0.0036 * (1 - t)),
            ),
        ]),
        trait(0xFF4A3222, 0.0009),
      );
  }

  static void _casque(Canvas canvas) {
    // Ombre de la visière sur le front.
    canvas.drawPath(
      Path()
        ..moveTo(-0.088, -1.560)
        ..quadraticBezierTo(0, -1.596, 0.088, -1.560)
        ..quadraticBezierTo(0, -1.572, -0.088, -1.560)
        ..close(),
      plein(0x663A2418),
    );
    // Sangles, et leurs coutures.
    _desDeuxCotes(canvas, () {
      final sangle = Path()
        ..moveTo(0.074, -1.560)
        ..lineTo(0.0700, -1.452)
        ..moveTo(0.094, -1.550)
        ..lineTo(0.0700, -1.452)
        ..quadraticBezierTo(0.052, -1.390, 0, -1.3735);
      canvas
        ..drawPath(sangle, trait(0xFF2E3038, 0.0070))
        ..drawPath(sangle, trait(0xFF6D717C, 0.0010));
    });
    final coque = Path()
      ..moveTo(-0.106, -1.545)
      ..cubicTo(-0.124, -1.652, -0.072, -1.715, 0, -1.715)
      ..cubicTo(0.072, -1.715, 0.124, -1.652, 0.106, -1.545)
      ..quadraticBezierTo(0.060, -1.588, 0, -1.588)
      ..quadraticBezierTo(-0.060, -1.588, -0.106, -1.545)
      ..close();
    canvas.drawPath(
      coque,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFF1EEE6), Color(0xFFC4C0B4)],
          stops: [0, 0.5, 1],
        ).createShader(const Rect.fromLTRB(-0.12, -1.715, 0.12, -1.545)),
    );
    // Bandes jaunes, aérations.
    canvas.drawOval(ovale(0, -1.672, 0.011, 0.026), plein(0xFF30333B));
    _desDeuxCotes(canvas, () {
      canvas
        ..drawPath(
          arc(
            const Offset(0.018, -1.710),
            const Offset(0.026, -1.660),
            const Offset(0.024, -1.600),
          ),
          trait(_jaune, 0.010),
        )
        ..save()
        ..translate(0.050, -1.664)
        ..rotate(0.24)
        ..drawOval(ovale(0, 0, 0.011, 0.027), plein(0xFF30333B))
        ..restore()
        ..save()
        ..translate(0.084, -1.636)
        ..rotate(0.42)
        ..drawOval(ovale(0, 0, 0.009, 0.025), plein(0xFF30333B))
        ..restore();
    });
    canvas
      ..drawPath(
        Path()
          ..moveTo(-0.106, -1.545)
          ..quadraticBezierTo(-0.060, -1.588, 0, -1.588)
          ..quadraticBezierTo(0.060, -1.588, 0.106, -1.545),
        trait(0xFF30333B, 0.007),
      )
      // Visière.
      ..drawPath(
        Path()
          ..moveTo(-0.088, -1.588)
          ..quadraticBezierTo(0, -1.656, 0.088, -1.588)
          ..quadraticBezierTo(0, -1.612, -0.088, -1.588)
          ..close(),
        plein(0xFF30333B),
      )
      ..drawPath(
        arc(
          const Offset(-0.088, -1.588),
          const Offset(0, -1.612),
          const Offset(0.088, -1.588),
        ),
        trait(0xFF7D818C, 0.0028),
      );
  }

  static void _lunettes(Canvas canvas) {
    final verre = Path()
      ..moveTo(0.0085, -1.5290)
      ..quadraticBezierTo(0.0360, -1.5400, 0.0680, -1.5300)
      ..quadraticBezierTo(0.0770, -1.5240, 0.0735, -1.5090)
      ..cubicTo(0.0670, -1.4860, 0.0400, -1.4800, 0.0225, -1.4880)
      ..quadraticBezierTo(0.0100, -1.4950, 0.0085, -1.5110)
      ..close();
    _desDeuxCotes(canvas, () {
      canvas
        ..drawPath(verre, plein(0x24FFB23E))
        ..drawPath(verre, trait(0xFF1E1F24, 0.0026))
        ..drawPath(
          arc(
            const Offset(0.0085, -1.5290),
            const Offset(0.0360, -1.5400),
            const Offset(0.0680, -1.5300),
          ),
          trait(0xFF1E1F24, 0.0052),
        )
        ..drawLine(
          const Offset(0.0735, -1.5250),
          const Offset(0.0880, -1.5230),
          trait(0xFF1E1F24, 0.0052),
        );
    });
    canvas.drawPath(
      arc(
        const Offset(-0.0090, -1.5230),
        const Offset(0, -1.5290),
        const Offset(0.0090, -1.5230),
      ),
      trait(0xFF1E1F24, 0.0042),
    );
    // Reflets : du même côté des deux verres.
    for (final x in const [-0.0600, 0.0180]) {
      canvas
        ..drawPath(
          Path()
            ..moveTo(x + 0.0100, -1.5290)
            ..lineTo(x + 0.0200, -1.5305)
            ..lineTo(x + 0.0110, -1.4900)
            ..lineTo(x + 0.0030, -1.4960)
            ..close(),
          plein(0x52FFFFFF),
        )
        ..drawLine(
          Offset(x + 0.0250, -1.5305),
          Offset(x + 0.0160, -1.4900),
          trait(0x52FFFFFF, 0.0022),
        );
    }
  }
}
