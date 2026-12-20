import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../calcul/developpement.dart';
import '../../theme/theme.dart';

/// Nombre de points intérieurs au plus.
const int pointsInterieursMax = 4;

/// Écart minimal entre deux abscisses voisines.
const double ecartMinimal = 0.04;

/// Courbe en S douce, proposée en un bouton.
const List<Point<double>> courbeEnS = [
  Point(0, 0),
  Point(0.25, 0.18),
  Point(0.75, 0.82),
  Point(1, 1),
];

/// Éditeur de la courbe des tonalités : les extrémités (0, 0) et (1, 1)
/// restent fixes ; toucher ajoute un point, glisser le déplace (abscisses
/// toujours strictement croissantes), appui long le retire. Les boutons
/// « Courbe en S » et « Droite » offrent la même chose sans geste.
class EditeurCourbe extends StatefulWidget {
  const EditeurCourbe({
    super.key,
    required this.points,
    required this.onChanged,
    this.onFin,
  });

  final List<Point<double>> points;
  final ValueChanged<List<Point<double>>> onChanged;

  /// Fin d'un geste (calcul complet).
  final VoidCallback? onFin;

  @override
  State<EditeurCourbe> createState() => _EditeurCourbeState();
}

class _EditeurCourbeState extends State<EditeurCourbe> {
  int? _saisi;
  Offset? _depart;
  bool _bouge = false;
  Timer? _minuterie;

  /// Point le plus proche de [p] (px), à moins de 24 px ; extrémités exclues.
  int? _proche(Offset p, Size taille) {
    int? meilleur;
    var dMin = 24.0;
    final pts = widget.points;
    for (var i = 1; i < pts.length - 1; i++) {
      final q = _versEcran(pts[i], taille);
      final d = (q - p).distance;
      if (d < dMin) {
        dMin = d;
        meilleur = i;
      }
    }
    return meilleur;
  }

  static Offset _versEcran(Point<double> p, Size t) =>
      Offset(p.x * t.width, (1 - p.y) * t.height);

  static Point<double> _versCourbe(Offset o, Size t) => Point(
    (o.dx / t.width).clamp(0.0, 1.0),
    (1 - o.dy / t.height).clamp(0.0, 1.0),
  );

  void _bas(Offset p, Size taille) {
    _depart = p;
    _bouge = false;
    _saisi = _proche(p, taille);
    _minuterie?.cancel();
    // Appui long sur un point : il est retiré (le geste « avide » empêche
    // un détecteur d'appui long classique).
    if (_saisi != null) {
      _minuterie = Timer(kLongPressTimeout, () {
        if (_bouge || _saisi == null) return;
        _retirer(p, taille);
        _bouge = true; // le relâchement n'ajoutera pas de point
      });
    }
  }

  @override
  void dispose() {
    _minuterie?.cancel();
    super.dispose();
  }

  void _deplacer(Offset p, Size taille) {
    final i = _saisi;
    if (i == null) return;
    if (!_bouge && (p - _depart!).distance < 4) return;
    _bouge = true;
    final pts = List.of(widget.points);
    final c = _versCourbe(p, taille);
    final x = c.x.clamp(
      pts[i - 1].x + ecartMinimal,
      pts[i + 1].x - ecartMinimal,
    );
    pts[i] = Point(x, c.y);
    widget.onChanged(pts);
  }

  void _haut(Offset p, Size taille) {
    _minuterie?.cancel();
    if (_saisi == null && !_bouge) _ajouter(_versCourbe(p, taille));
    if (_bouge) widget.onFin?.call();
    _saisi = null;
    _bouge = false;
  }

  void _ajouter(Point<double> c) {
    final pts = widget.points;
    if (pts.length - 2 >= pointsInterieursMax) return;
    final i = pts.indexWhere((q) => q.x > c.x);
    if (i <= 0) return;
    if (c.x - pts[i - 1].x < ecartMinimal || pts[i].x - c.x < ecartMinimal) {
      return;
    }
    widget.onChanged([...pts.take(i), c, ...pts.skip(i)]);
    widget.onFin?.call();
  }

  void _retirer(Offset p, Size taille) {
    final i = _proche(p, taille);
    if (i == null) return;
    widget.onChanged([...widget.points]..removeAt(i));
    widget.onFin?.call();
    _saisi = null;
  }

  void _remplacer(List<Point<double>> pts) {
    widget.onChanged(pts);
    widget.onFin?.call();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          label:
              'Courbe des tonalités, ${widget.points.length - 2} point(s) '
              'ajouté(s). Utilisez les boutons ci-dessous.',
          child: ExcludeSemantics(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: LayoutBuilder(
                    builder: (context, contraintes) {
                      final taille = contraintes.biggest;
                      return RawGestureDetector(
                        // L'éditeur garde ses gestes : la page ne défile pas
                        // pendant qu'on déplace un point.
                        gestures: {
                          EagerGestureRecognizer:
                              GestureRecognizerFactoryWithHandlers<
                                EagerGestureRecognizer
                              >(EagerGestureRecognizer.new, (_) {}),
                        },
                        child: Listener(
                          onPointerDown: (e) => _bas(e.localPosition, taille),
                          onPointerMove: (e) =>
                              _deplacer(e.localPosition, taille),
                          onPointerUp: (e) => _haut(e.localPosition, taille),
                          child: CustomPaint(
                            size: taille,
                            painter: PeintreCourbe(
                              widget.points,
                              trait: c.textePrincipal,
                              grille: c.trait,
                              accent: c.accent,
                              fond: c.surface,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: espace8,
          children: [
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(zoneTactileMin, zoneTactileMin),
              ),
              onPressed: () => _remplacer(courbeEnS),
              child: const Text('Courbe en S'),
            ),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(zoneTactileMin, zoneTactileMin),
              ),
              onPressed: () => _remplacer(courbeIdentite),
              child: const Text('Droite'),
            ),
          ],
        ),
      ],
    );
  }
}

class PeintreCourbe extends CustomPainter {
  PeintreCourbe(
    this.points, {
    required this.trait,
    required this.grille,
    required this.accent,
    required this.fond,
  });

  final List<Point<double>> points;
  final Color trait, grille, accent, fond;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = fond);
    final g = Paint()
      ..color = grille
      ..strokeWidth = 1;
    for (final f in const [0.25, 0.5, 0.75]) {
      canvas.drawLine(
        Offset(size.width * f, 0),
        Offset(size.width * f, size.height),
        g,
      );
      canvas.drawLine(
        Offset(0, size.height * f),
        Offset(size.width, size.height * f),
        g,
      );
    }
    canvas.drawLine(Offset(0, size.height), Offset(size.width, 0), g);
    final f = courbeTonalites(points);
    final chemin = Path();
    for (var i = 0; i <= 100; i++) {
      final x = i / 100;
      final o = Offset(x * size.width, (1 - f(x)) * size.height);
      i == 0 ? chemin.moveTo(o.dx, o.dy) : chemin.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(
      chemin,
      Paint()
        ..color = trait
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (var i = 1; i < points.length - 1; i++) {
      final o = Offset(
        points[i].x * size.width,
        (1 - points[i].y) * size.height,
      );
      canvas.drawCircle(o, 8, Paint()..color = fond);
      canvas.drawCircle(o, 6, Paint()..color = accent);
    }
  }

  @override
  bool shouldRepaint(PeintreCourbe ancien) =>
      !identical(ancien.points, points) || ancien.trait != trait;
}
