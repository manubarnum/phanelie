// Scènes dessinées de l'outil « Collimateurs et mise au point ». Un peintre
// par plan : chacun est flouté à part. Les détails fins (nervures,
// moustaches, pelage) comptent : ce sont eux que le flou efface.

import 'dart:math';

import 'package:flutter/material.dart';

import 'vue_trois_plans.dart';

/// Un plan d'une scène, dessiné dans un repère où la hauteur du cadre vaut 1
/// (x va donc de 0 à 1,5 dans un cadre 3:2). Ce qui touche un bord du cadre
/// se prolonge de [_debord] au-delà, dans le fond perdu.
abstract class PeintreCalque extends CustomPainter {
  const PeintreCalque();

  void dessiner(Canvas canvas);

  @override
  void paint(Canvas canvas, Size size) {
    const fondPerdu = VueTroisPlans.fondPerdu;
    final marge = size.width * fondPerdu / (1 + 2 * fondPerdu);
    canvas
      ..save()
      ..translate(marge, marge)
      ..scale(size.height - 2 * marge);
    dessiner(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(PeintreCalque ancien) => false;
}

/// Fond perdu d'un cadre 3:2 (0,07 × 1,5), arrondi au-dessus.
const double _debord = 0.11;

Paint _plein(int couleur) => Paint()..color = Color(couleur);

Paint _trait(int couleur, double largeur) => Paint()
  ..color = Color(couleur)
  ..style = PaintingStyle.stroke
  ..strokeWidth = largeur
  ..strokeCap = StrokeCap.round;

/// Arc de [a] à [b], tiré vers [c].
Path _arc(Offset a, Offset c, Offset b) => Path()
  ..moveTo(a.dx, a.dy)
  ..quadraticBezierTo(c.dx, c.dy, b.dx, b.dy);

Rect _ovale(double x, double y, double rx, double ry) =>
    Rect.fromCenter(center: Offset(x, y), width: 2 * rx, height: 2 * ry);

/// Réunit des traits courts en un seul tracé. Sous Android, la scène est
/// redessinée à chaque rafraîchissement de l'écran : des centaines de traits
/// posés un par un feraient saccader le défilement de la page.
Path _traits(Iterable<(Offset, Offset)> segments) {
  final trace = Path();
  for (final (a, b) in segments) {
    trace
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy);
  }
  return trace;
}

/// Réunit de même des taches rondes.
Path _taches(Iterable<Rect> ovales) {
  final trace = Path();
  ovales.forEach(trace.addOval);
  return trace;
}

/// Points et directions répartis le long de [trace].
Iterable<(double, Offset, Offset)> _leLong(Path trace, int n) sync* {
  final mesure = trace.computeMetrics().first;
  for (var i = 0; i <= n; i++) {
    final t = mesure.getTangentForOffset(mesure.length * i / n)!;
    yield (i / n, t.position, t.vector);
  }
}

// ── Un chat derrière une branche ─────────────────────────────────────────────

/// Le fond : ciel, collines, grand arbre, grange et pré fleuri.
class PeintreCampagne extends PeintreCalque {
  const PeintreCampagne();

  @override
  void dessiner(Canvas canvas) {
    const cadre = Rect.fromLTWH(0, 0, 1.5, 1);
    final gauche = cadre.left - _debord, droite = cadre.right + _debord;
    final bas = cadre.bottom + _debord;
    canvas.drawRect(
      cadre.inflate(_debord),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8CC0E4), Color(0xFFE6F2F4)],
          stops: [0, 0.5],
        ).createShader(cadre),
    );
    for (final (x, y, r) in const [
      (0.20, 0.13, 0.045),
      (0.26, 0.11, 0.06),
      (0.33, 0.135, 0.04),
      (1.22, 0.09, 0.035),
      (1.28, 0.075, 0.05),
      (1.35, 0.095, 0.035),
    ]) {
      canvas.drawOval(_ovale(x, y, r * 1.3, r * 0.7), _plein(0xCCFFFFFF));
    }

    canvas
      ..drawPath(
        Path()
          ..moveTo(gauche, 0.45)
          ..lineTo(0, 0.42)
          ..cubicTo(0.25, 0.30, 0.45, 0.36, 0.70, 0.43)
          ..cubicTo(0.95, 0.47, 1.20, 0.30, 1.5, 0.36)
          ..lineTo(droite, 0.38)
          ..lineTo(droite, bas)
          ..lineTo(gauche, bas)
          ..close(),
        _plein(0xFFA9C5C1),
      )
      ..drawPath(
        Path()
          ..moveTo(gauche, 0.56)
          ..lineTo(0, 0.53)
          ..cubicTo(0.30, 0.44, 0.60, 0.50, 0.90, 0.52)
          ..cubicTo(1.15, 0.53, 1.30, 0.46, 1.5, 0.49)
          ..lineTo(droite, 0.50)
          ..lineTo(droite, bas)
          ..lineTo(gauche, bas)
          ..close(),
        _plein(0xFF93B585),
      );

    // Haie au loin.
    final alea = Random(3);
    for (final (rang, couleur) in const [(0, 0xFF6F9A63), (1, 0xFF7FA96D)]) {
      canvas.drawPath(
        _taches([
          for (var i = rang; i < 38; i += 2)
            Rect.fromCircle(
              center: Offset(
                gauche + i * 0.046 + 0.02 * alea.nextDouble(),
                0.565 + 0.012 * alea.nextDouble(),
              ),
              radius: 0.022 + 0.016 * alea.nextDouble(),
            ),
        ]),
        _plein(couleur),
      );
    }

    // Pré.
    canvas.drawRect(
      Rect.fromLTRB(gauche, 0.58, droite, bas),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFC3D691), Color(0xFF9DBB6A)],
        ).createShader(const Rect.fromLTRB(0, 0.58, 1.5, 1)),
    );
    double auHasard(double de, double a) => de + (a - de) * alea.nextDouble();
    (Offset, Offset) brin() {
      final y = auHasard(0.59, bas);
      final pied = Offset(auHasard(gauche, droite), y);
      final penche = 0.008 * (alea.nextDouble() - 0.5);
      return (pied, pied + Offset(penche, -0.012 - 0.02 * (y - 0.55)));
    }

    for (final couleur in const [0xFF7E9F50, 0xFFDDE8AE]) {
      canvas.drawPath(
        _traits([for (var i = 0; i < 300; i++) brin()]),
        _trait(couleur, 0.0028),
      );
    }
    Rect fleur() {
      final y = auHasard(0.62, bas);
      return Rect.fromCircle(
        center: Offset(auHasard(gauche, droite), y),
        radius: 0.004 + 0.008 * (y - 0.55),
      );
    }

    for (final (couleur, nombre) in const [
      (0xFFFFFFFF, 64),
      (0xFFF4D03F, 32),
      (0xFFD9483B, 32),
    ]) {
      canvas.drawPath(
        _taches([for (var i = 0; i < nombre; i++) fleur()]),
        _plein(couleur),
      );
    }

    _grange(canvas);
    _arbre(canvas, const Offset(0.72, 0.31), alea);
  }

  static void _grange(Canvas canvas) {
    canvas
      ..drawRect(
        const Rect.fromLTRB(1.325, 0.485, 1.465, 0.60),
        _plein(0xFFEADFC8),
      )
      ..drawPath(
        Path()
          ..moveTo(1.305, 0.49)
          ..lineTo(1.345, 0.415)
          ..lineTo(1.445, 0.415)
          ..lineTo(1.485, 0.49)
          ..close(),
        _plein(0xFFB4624A),
      )
      ..drawRect(
        const Rect.fromLTRB(1.375, 0.53, 1.415, 0.60),
        _plein(0xFF7A5A44),
      )
      ..drawLine(
        const Offset(1.395, 0.53),
        const Offset(1.395, 0.60),
        _trait(0xFF54402F, 0.003),
      );
    for (final x in const [1.338, 1.430]) {
      final fenetre = Rect.fromLTWH(x, 0.515, 0.022, 0.026);
      canvas
        ..drawRect(fenetre, _plein(0xFF4E6070))
        ..drawRect(fenetre, _trait(0xFFFFFFFF, 0.003))
        ..drawLine(
          fenetre.topCenter,
          fenetre.bottomCenter,
          _trait(0xFFFFFFFF, 0.003),
        );
    }
    for (var y = 0.43; y < 0.485; y += 0.014) {
      final retrait = (0.49 - y) * 0.53;
      canvas.drawLine(
        Offset(1.309 + retrait, y),
        Offset(1.481 - retrait, y),
        _trait(0xFF8F4936, 0.0025),
      );
    }
  }

  static void _arbre(Canvas canvas, Offset c, Random alea) {
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - 0.018, 0.61)
        ..lineTo(c.dx - 0.010, c.dy)
        ..lineTo(c.dx + 0.010, c.dy)
        ..lineTo(c.dx + 0.020, 0.61)
        ..close(),
      _plein(0xFF6B5443),
    );
    const touffes = [
      (Offset(0, 0.08), 0.125),
      (Offset(-0.09, 0.03), 0.09),
      (Offset(0.09, 0.04), 0.09),
      (Offset(-0.05, -0.06), 0.095),
      (Offset(0.05, -0.07), 0.095),
      (Offset(0, -0.13), 0.07),
    ];
    for (final (d, r) in touffes) {
      canvas.drawCircle(c + d, r, _plein(0xFF5F8F55));
    }
    // Feuillage : petites touches, claires en haut, sombres en bas.
    final claires = <Rect>[], sombres = <Rect>[];
    for (var i = 0; i < 900; i++) {
      final (d, r) = touffes[i % touffes.length];
      final a = 2 * pi * alea.nextDouble();
      final p = c + d + Offset(cos(a), sin(a)) * r * sqrt(alea.nextDouble());
      final clair = alea.nextDouble() > 0.45 + 2 * (p.dy - c.dy);
      (clair ? claires : sombres).add(
        Rect.fromCenter(center: p, width: 0.016, height: 0.010),
      );
    }
    canvas
      ..drawPath(_taches(sombres), _plein(0xFF44733F))
      ..drawPath(_taches(claires), _plein(0xFF86B26B));
  }
}

/// Le sujet : un chat roux assis sur un muret.
class PeintreChat extends PeintreCalque {
  const PeintreChat();

  static const _roux = 0xFFDD9145,
      _ombre = 0xFFB96F2B,
      _raie = 0xFF9A551B,
      _blanc = 0xFFFDF6EA;

  /// Axe de la tête : le visage y est symétrique.
  static const _axe = 0.93;

  @override
  void dessiner(Canvas canvas) {
    _muret(canvas);
    _corps(canvas);
    _tete(canvas);
  }

  static void _muret(Canvas canvas) {
    final alea = Random(5);
    canvas.drawRect(
      const Rect.fromLTRB(-_debord, 0.87, 1.5 + _debord, 1 + _debord),
      _plein(0xFF6E665B),
    );
    const teintes = [0xFFB8B0A2, 0xFFA79E90, 0xFFC6BFB1, 0xFF9C9486];
    final pierres = [for (final _ in teintes) Path()];
    final clairs = <Rect>[], sombres = <Rect>[];
    for (final (haut, bas, debut, pas) in const [
      (0.862, 0.905, -0.265, 0.205),
      (0.911, 0.965, -0.130, 0.150),
      (0.971, 1.030, -0.205, 0.175),
      (1.036, 1.120, -0.130, 0.190),
    ]) {
      for (var x = debut; x < 1.5 + _debord; x += pas) {
        final pierre = Rect.fromLTRB(
          x + 0.003,
          haut,
          x + pas - 0.004 - 0.012 * alea.nextDouble(),
          bas,
        );
        pierres[alea.nextInt(teintes.length)].addRRect(
          RRect.fromRectAndRadius(pierre, const Radius.circular(0.012)),
        );
        for (var i = 0; i < 9; i++) {
          (i.isEven ? sombres : clairs).add(
            Rect.fromCircle(
              center: Offset(
                pierre.left + pierre.width * alea.nextDouble(),
                haut + pierre.height * alea.nextDouble(),
              ),
              radius: 0.0025,
            ),
          );
        }
      }
    }
    for (final (i, couleur) in teintes.indexed) {
      canvas.drawPath(pierres[i], _plein(couleur));
    }
    canvas
      ..drawPath(_taches(sombres), _plein(0xFF7F776B))
      ..drawPath(_taches(clairs), _plein(0xFFE0DACD));
    // Ombre du chat sur le muret.
    canvas.drawOval(_ovale(1.04, 0.868, 0.25, 0.014), _plein(0x66302418));
  }

  static void _corps(Canvas canvas) {
    final corps = Path()
      ..moveTo(0.862, 0.455)
      ..cubicTo(0.835, 0.52, 0.812, 0.58, 0.815, 0.66)
      ..cubicTo(0.817, 0.74, 0.826, 0.80, 0.822, 0.865)
      ..lineTo(1.235, 0.865)
      ..cubicTo(1.290, 0.84, 1.288, 0.74, 1.258, 0.655)
      ..cubicTo(1.225, 0.55, 1.165, 0.44, 1.03, 0.405)
      ..close();

    // Queue, qui pend devant le muret.
    final queue = Path()
      ..moveTo(1.225, 0.835)
      ..cubicTo(1.345, 0.835, 1.365, 0.93, 1.325, 0.99);
    canvas
      ..drawPath(queue, _trait(_ombre, 0.062))
      ..drawPath(queue, _trait(_roux, 0.054));
    for (final (t, p, v) in _leLong(queue, 7)) {
      if (t < 0.25) continue;
      final n = Offset(-v.dy, v.dx) * 0.024;
      canvas.drawLine(p - n, p + n, _trait(_raie, 0.012));
    }

    canvas.drawPath(
      corps,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFFE8A45A), Color(_roux), Color(0xFFC57F37)],
        ).createShader(const Rect.fromLTRB(0.81, 0.40, 1.29, 0.87)),
    );

    // Pelage : petits poils couchés vers le bas.
    final alea = Random(11);
    for (final couleur in const [0x99B96F2B, 0x99F5CD95]) {
      final poils = <(Offset, Offset)>[];
      for (var i = 0; i < 310; i++) {
        final p = Offset(
          0.81 + 0.48 * alea.nextDouble(),
          0.41 + 0.45 * alea.nextDouble(),
        );
        final penche = (p.dx - 0.95) * 0.03;
        final longueur = 0.014 + 0.008 * alea.nextDouble();
        if (corps.contains(p)) poils.add((p, p + Offset(penche, longueur)));
      }
      canvas.drawPath(_traits(poils), _trait(couleur, 0.0028));
    }

    // Raies du dos et de la cuisse.
    for (final (a, c, b) in const [
      (Offset(1.080, 0.428), Offset(1.075, 0.470), Offset(1.045, 0.505)),
      (Offset(1.125, 0.452), Offset(1.122, 0.505), Offset(1.080, 0.550)),
      (Offset(1.165, 0.488), Offset(1.162, 0.548), Offset(1.112, 0.598)),
      (Offset(1.200, 0.535), Offset(1.196, 0.598), Offset(1.145, 0.640)),
      (Offset(1.230, 0.590), Offset(1.222, 0.645), Offset(1.175, 0.680)),
      (Offset(1.257, 0.660), Offset(1.244, 0.705), Offset(1.200, 0.725)),
      (Offset(1.272, 0.730), Offset(1.255, 0.765), Offset(1.215, 0.775)),
    ]) {
      canvas.drawPath(_arc(a, c, b), _trait(_raie, 0.014));
    }

    // Cuisse et patte arrière.
    canvas
      ..drawPath(
        Path()
          ..moveTo(1.080, 0.850)
          ..cubicTo(1.030, 0.740, 1.115, 0.660, 1.190, 0.705),
        _trait(_ombre, 0.007),
      )
      ..drawOval(_ovale(1.085, 0.852, 0.062, 0.021), _plein(_blanc))
      ..drawOval(_ovale(1.085, 0.852, 0.062, 0.021), _trait(_ombre, 0.004));
    for (final x in const [1.040, 1.058]) {
      canvas.drawLine(
        Offset(x, 0.854),
        Offset(x, 0.869),
        _trait(_ombre, 0.004),
      );
    }

    // Plastron blanc, au bord effilé.
    canvas.drawPath(
      Path()
        ..moveTo(0.872, 0.46)
        ..cubicTo(0.838, 0.54, 0.838, 0.62, 0.864, 0.690)
        ..lineTo(0.880, 0.665)
        ..lineTo(0.893, 0.712)
        ..lineTo(0.908, 0.675)
        ..lineTo(0.922, 0.722)
        ..lineTo(0.936, 0.675)
        ..lineTo(0.950, 0.708)
        ..lineTo(0.962, 0.665)
        ..cubicTo(0.992, 0.61, 1.000, 0.53, 0.990, 0.46)
        ..close(),
      _plein(_blanc),
    );
    Offset meche() => Offset(
      0.865 + 0.105 * alea.nextDouble(),
      0.52 + 0.15 * alea.nextDouble(),
    );
    canvas.drawPath(
      _traits([
        for (final p in [for (var i = 0; i < 70; i++) meche()])
          (p, p + const Offset(0.002, 0.018)),
      ]),
      _trait(0xFFDCCBB0, 0.0026),
    );

    // Pattes avant : séparation, raies, chaussettes blanches.
    canvas
      ..drawLine(
        const Offset(0.913, 0.735),
        const Offset(0.913, 0.860),
        _trait(_ombre, 0.007),
      )
      ..drawPath(
        _arc(
          const Offset(1.000, 0.700),
          const Offset(1.012, 0.780),
          const Offset(1.003, 0.858),
        ),
        _trait(_ombre, 0.007),
      );
    for (final y in const [0.742, 0.768, 0.794]) {
      canvas
        ..drawLine(
          Offset(0.830, y),
          Offset(0.866, y + 0.006),
          _trait(_raie, 0.009),
        )
        ..drawLine(
          Offset(0.964, y + 0.006),
          Offset(0.996, y),
          _trait(_raie, 0.009),
        );
    }
    for (final x in const [0.866, 0.958]) {
      final patte = _ovale(x, 0.849, 0.046, 0.024);
      canvas
        ..drawOval(patte, _plein(_blanc))
        ..drawOval(patte, _trait(_ombre, 0.004));
      for (final dx in const [-0.015, 0.015]) {
        canvas.drawLine(
          Offset(x + dx, 0.852),
          Offset(x + dx, 0.868),
          _trait(_ombre, 0.004),
        );
      }
    }

    // Collier et grelot.
    canvas
      ..drawPath(
        _arc(
          const Offset(0.856, 0.470),
          const Offset(0.930, 0.556),
          const Offset(1.020, 0.455),
        ),
        _trait(0xFFB8322A, 0.017),
      )
      ..drawCircle(const Offset(0.932, 0.526), 0.016, _plein(0xFFE9BC45))
      ..drawCircle(const Offset(0.932, 0.526), 0.016, _trait(0xFF8A6414, 0.003))
      ..drawLine(
        const Offset(0.932, 0.527),
        const Offset(0.932, 0.540),
        _trait(0xFF5E430B, 0.004),
      );
  }

  static void _tete(Canvas canvas) {
    // Un côté, puis l'autre en miroir.
    void desDeuxCotes(void Function() dessin) {
      dessin();
      canvas
        ..save()
        ..translate(2 * _axe, 0)
        ..scale(-1, 1);
      dessin();
      canvas.restore();
    }

    desDeuxCotes(() {
      canvas
        ..drawPath(
          Path()
            ..moveTo(0.816, 0.360)
            ..quadraticBezierTo(0.800, 0.270, 0.822, 0.205)
            ..quadraticBezierTo(0.876, 0.236, 0.912, 0.300)
            ..close(),
          _plein(_roux),
        )
        ..drawPath(
          Path()
            ..moveTo(0.832, 0.335)
            ..quadraticBezierTo(0.822, 0.275, 0.833, 0.236)
            ..quadraticBezierTo(0.868, 0.262, 0.888, 0.305)
            ..close(),
          _plein(0xFFE8A797),
        );
      for (final (x, y) in const [
        (0.840, 0.275),
        (0.850, 0.282),
        (0.862, 0.292),
      ]) {
        canvas.drawLine(
          Offset(x + 0.012, 0.322),
          Offset(x, y),
          _trait(_blanc, 0.004),
        );
      }
    });

    final tete = Path()
      ..moveTo(_axe, 0.286)
      ..cubicTo(0.992, 0.284, 1.046, 0.325, 1.053, 0.385)
      ..cubicTo(1.058, 0.438, 1.010, 0.482, _axe, 0.486)
      ..cubicTo(0.850, 0.482, 0.802, 0.438, 0.807, 0.385)
      ..cubicTo(0.814, 0.325, 0.868, 0.284, _axe, 0.286)
      ..close();
    canvas.drawPath(
      tete,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFEBAA62), Color(_roux), Color(0xFFCB8640)],
          stops: [0, 0.65, 1],
        ).createShader(_ovale(_axe, 0.37, 0.135, 0.135)),
    );
    final alea = Random(7);
    for (final couleur in const [0x88B96F2B, 0x88F5CD95]) {
      final poils = <(Offset, Offset)>[];
      for (var i = 0; i < 130; i++) {
        final p = Offset(
          0.805 + 0.25 * alea.nextDouble(),
          0.29 + 0.19 * alea.nextDouble(),
        );
        final v = p - const Offset(_axe, 0.41);
        if (tete.contains(p)) poils.add((p, p + v / v.distance * 0.012));
      }
      canvas.drawPath(_traits(poils), _trait(couleur, 0.0026));
    }

    canvas.drawLine(
      const Offset(_axe, 0.294),
      const Offset(_axe, 0.336),
      _trait(_raie, 0.010),
    );
    desDeuxCotes(() {
      for (final (a, c, b) in const [
        (Offset(0.904, 0.296), Offset(0.904, 0.315), Offset(0.912, 0.337)),
        (Offset(0.878, 0.305), Offset(0.880, 0.322), Offset(0.892, 0.340)),
        (Offset(0.812, 0.388), Offset(0.828, 0.392), Offset(0.846, 0.402)),
        (Offset(0.814, 0.416), Offset(0.830, 0.416), Offset(0.848, 0.420)),
      ]) {
        canvas.drawPath(_arc(a, c, b), _trait(_raie, 0.009));
      }
      // Museau et joues.
      canvas.drawOval(_ovale(0.907, 0.440, 0.033, 0.026), _plein(_blanc));
    });
    canvas.drawOval(_ovale(_axe, 0.464, 0.026, 0.016), _plein(_blanc));

    desDeuxCotes(() {
      // Œil en amande, pupille allongée.
      final oeil = Path()
        ..moveTo(0.859, 0.380)
        ..cubicTo(0.864, 0.352, 0.898, 0.350, 0.910, 0.384)
        ..cubicTo(0.900, 0.404, 0.870, 0.404, 0.859, 0.380)
        ..close();
      canvas
        ..drawPath(oeil, _plein(0xFFC6D65C))
        ..drawPath(oeil, _trait(0xFF33241A, 0.006))
        ..drawOval(_ovale(0.885, 0.379, 0.0095, 0.0165), _plein(0xFF17110D));
      // Points des moustaches.
      for (final p in const [
        Offset(0.893, 0.434),
        Offset(0.888, 0.443),
        Offset(0.900, 0.446),
      ]) {
        canvas.drawCircle(p, 0.0024, _plein(0xFF7A5236));
      }
    });
    // Reflets : du même côté dans les deux yeux.
    for (final x in const [0.881, 0.971]) {
      canvas.drawCircle(Offset(x, 0.372), 0.0050, _plein(0xFFFFFFFF));
    }

    // Nez et bouche.
    canvas.drawPath(
      Path()
        ..moveTo(0.918, 0.415)
        ..quadraticBezierTo(_axe, 0.409, 0.942, 0.415)
        ..quadraticBezierTo(0.938, 0.426, _axe, 0.430)
        ..quadraticBezierTo(0.922, 0.426, 0.918, 0.415)
        ..close(),
      _plein(0xFFD3756C),
    );
    canvas.drawLine(
      const Offset(_axe, 0.430),
      const Offset(_axe, 0.442),
      _trait(0xFF6E3F2C, 0.004),
    );
    desDeuxCotes(() {
      canvas.drawPath(
        _arc(
          const Offset(_axe, 0.442),
          const Offset(0.920, 0.456),
          const Offset(0.904, 0.449),
        ),
        _trait(0xFF6E3F2C, 0.004),
      );
      for (final (c, b) in const [
        (Offset(0.830, 0.412), Offset(0.772, 0.408)),
        (Offset(0.830, 0.436), Offset(0.764, 0.444)),
        (Offset(0.835, 0.460), Offset(0.778, 0.482)),
      ]) {
        canvas.drawPath(
          _arc(const Offset(0.892, 0.440), c, b),
          _trait(0xFFFFFFFF, 0.0034),
        );
      }
    });
  }
}

/// Le premier plan : une branche feuillue venue du bord gauche.
class PeintreBranche extends PeintreCalque {
  const PeintreBranche();

  @override
  void dessiner(Canvas canvas) {
    _tige(
      canvas,
      Path()
        ..moveTo(-_debord, 0.607)
        ..cubicTo(0.13, 0.615, 0.27, 0.500, 0.46, 0.520)
        ..cubicTo(0.60, 0.536, 0.68, 0.500, 0.80, 0.515),
      0.036,
      0.010,
    );
    _tige(
      canvas,
      Path()
        ..moveTo(0.40, 0.520)
        ..cubicTo(0.46, 0.490, 0.52, 0.440, 0.60, 0.345),
      0.016,
      0.006,
    );
    _tige(
      canvas,
      Path()
        ..moveTo(0.13, 0.592)
        ..cubicTo(0.18, 0.550, 0.20, 0.490, 0.21, 0.420),
      0.015,
      0.006,
    );
    _tige(
      canvas,
      Path()
        ..moveTo(0.24, 0.560)
        ..cubicTo(0.28, 0.590, 0.31, 0.630, 0.33, 0.690),
      0.012,
      0.005,
    );

    for (final (pied, pointe, largeur, teinte) in const [
      // Bord gauche.
      (Offset(0.03, 0.60), Offset(0.09, 0.75), 0.10, 1),
      (Offset(0.06, 0.60), Offset(-0.02, 0.47), 0.10, 0),
      (Offset(0.20, 0.47), Offset(0.10, 0.40), 0.09, 2),
      (Offset(0.21, 0.43), Offset(0.22, 0.28), 0.09, 0),
      (Offset(0.20, 0.49), Offset(0.31, 0.41), 0.08, 1),
      (Offset(0.29, 0.61), Offset(0.20, 0.71), 0.09, 0),
      (Offset(0.33, 0.68), Offset(0.36, 0.81), 0.08, 2),
      (Offset(0.30, 0.61), Offset(0.42, 0.65), 0.08, 1),
      // Collimateur gauche.
      (Offset(0.33, 0.53), Offset(0.48, 0.42), 0.12, 2),
      (Offset(0.31, 0.53), Offset(0.45, 0.545), 0.11, 0),
      // Collimateur haut gauche.
      (Offset(0.52, 0.445), Offset(0.50, 0.30), 0.10, 1),
      (Offset(0.53, 0.435), Offset(0.66, 0.415), 0.09, 0),
      (Offset(0.545, 0.42), Offset(0.62, 0.285), 0.12, 2),
      // Collimateur central, puis devant la joue et l'épaule du chat.
      (Offset(0.62, 0.525), Offset(0.70, 0.620), 0.08, 1),
      (Offset(0.63, 0.522), Offset(0.71, 0.410), 0.09, 0),
      (Offset(0.70, 0.510), Offset(0.85, 0.440), 0.09, 1),
      (Offset(0.66, 0.515), Offset(0.82, 0.565), 0.10, 2),
      (Offset(0.76, 0.512), Offset(0.90, 0.535), 0.08, 0),
    ]) {
      _feuille(canvas, pied, pointe, largeur, teinte);
    }
  }

  /// Rameau qui s'affine de [debut] à [fin], avec son écorce.
  static void _tige(Canvas canvas, Path trace, double debut, double fin) {
    final points = _leLong(trace, 48).toList();
    // Point du rameau à [cote] demi-épaisseurs de son axe.
    Offset aCote(int i, double cote) {
      final (t, p, v) = points[i];
      return p + Offset(-v.dy, v.dx) * (debut + (fin - debut) * t) / 2 * cote;
    }

    for (final (couleur, part) in const [
      (0xFF3D2A1E, 1.0),
      (0xFF6B4C38, 0.7),
    ]) {
      canvas.drawPath(
        Path()..addPolygon([
          for (var i = 0; i < points.length; i++) aCote(i, -part),
          for (var i = points.length - 1; i >= 0; i--) aCote(i, part),
        ], true),
        _plein(couleur),
      );
    }
    for (final (couleur, rang, cote) in const [
      (0xFFA6846A, 0, -0.45),
      (0xFF3D2A1E, 1, 0.25),
    ]) {
      canvas.drawPath(
        _traits([
          for (var i = rang; i < points.length; i += 2)
            (aCote(i, cote), aCote(i, cote) + points[i].$3 * 0.012),
        ]),
        _trait(couleur, debut * 0.09),
      );
    }
  }

  /// Teintes d'une feuille : limbe, moitié à l'ombre, nervures.
  static const _teintes = [
    (0xFF3E7D34, 0xFF316A2B, 0xFFB5D98A),
    (0xFF549641, 0xFF447F35, 0xFFD2EBA6),
    (0xFF2F6A33, 0xFF25572A, 0xFFA3CC80),
  ];

  static void _feuille(
    Canvas canvas,
    Offset pied,
    Offset pointe,
    double largeur,
    int teinte,
  ) {
    final (limbe, ombre, nervure) = _teintes[teinte];
    final axe = pointe - pied;
    final u = axe / axe.distance;
    final n = Offset(-u.dy, u.dx);
    final ventre = pied + axe * 0.42;
    Path moitie(double cote) => Path()
      ..moveTo(pied.dx, pied.dy)
      ..quadraticBezierTo(
        ventre.dx + n.dx * largeur * cote,
        ventre.dy + n.dy * largeur * cote,
        pointe.dx,
        pointe.dy,
      )
      ..close();
    canvas
      ..drawPath(moitie(1), _plein(limbe))
      ..drawPath(moitie(-1), _plein(ombre));
    final nervures = <(Offset, Offset)>[];
    for (final cote in const [1.0, -1.0]) {
      canvas.drawPath(moitie(cote), _trait(0xFF1F4522, 0.0022));
      for (final t in const [0.18, 0.32, 0.46, 0.60, 0.74]) {
        final depart = pied + axe * t;
        final portee = largeur * 0.40 * sin(pi * (t * 0.8 + 0.18));
        nervures.add((depart, depart + n * portee * cote + u * portee * 0.75));
      }
    }
    canvas.drawPath(_traits(nervures), _trait(nervure, 0.0028));
    canvas.drawLine(pied, pied + axe * 0.95, _trait(nervure, 0.0045));
  }
}
