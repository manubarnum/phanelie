import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../theme/theme.dart';

/// Geste attendu par la zone de retouche.
enum GesteRetouche { toucher, glisser, peindre }

/// Glissement trop court pour être pris en compte (px écran).
const double gesteMinimal = 8;

/// Déplacement en dessous duquel un geste est un simple toucher : le seuil
/// habituel de Flutter, pour qu'un doigt qui roule un peu compte encore.
const double toucherMaximal = kTouchSlop;

/// Point de l'image (en pixels) sous le point [local] d'une zone de taille
/// [zone] où l'image [largeur] × [hauteur] est affichée en `BoxFit.contain`,
/// centrée ; `null` hors de l'image.
Point<double>? pointImage(Offset local, Size zone, int largeur, int hauteur) {
  final e = echelleContain(zone, largeur, hauteur);
  final marge = _marge(zone, largeur, hauteur, e);
  final x = (local.dx - marge.dx) / e, y = (local.dy - marge.dy) / e;
  if (x < 0 || y < 0 || x > largeur || y > hauteur) return null;
  return Point(min(x, largeur - 1.0), min(y, hauteur - 1.0));
}

/// Points d'un trait, espacés de deux [pas] au plus : les points manquants
/// d'un geste rapide sont ajoutés en ligne droite, pour que le trait reste
/// continu ; les points plus proches que [pas] du précédent sont omis.
List<Point<double>> traitContinu(List<Point<double>> bruts, double pas) {
  final points = <Point<double>>[];
  for (final p in bruts) {
    if (points.isEmpty) {
      points.add(p);
      continue;
    }
    final a = points.last;
    final n = (a.distanceTo(p) / pas).floor();
    for (var i = 1; i <= n; i++) {
      points.add(a + (p - a) * (i / n));
    }
  }
  return points;
}

/// Échelle (px écran par pixel d'image) d'une image en `BoxFit.contain`.
double echelleContain(Size zone, int largeur, int hauteur) =>
    min(zone.width / largeur, zone.height / hauteur);

Offset _marge(Size zone, int largeur, int hauteur, double e) =>
    Offset((zone.width - largeur * e) / 2, (zone.height - hauteur * e) / 2);

/// Image retouchée qui reçoit les gestes : toucher (taches), glisser
/// (filtre dégradé) ou peindre (pinceau). Le geste en cours est dessiné
/// par-dessus ; l'opération est transmise au relâchement, en pixels de
/// l'image. Pour un glissement ou un trait, la zone garde ses gestes : la
/// page ne défile pas pendant un tracé. Pour un simple toucher, elle les
/// laisse : la page défile si l'on glisse sur la photo.
class ZoneRetouche extends StatefulWidget {
  const ZoneRetouche({
    super.key,
    required this.image,
    required this.geste,
    required this.description,
    this.rayonPinceau = 0,
    this.eclaircir = true,
    this.onToucher,
    this.onGlisser,
    this.onPeindre,
  });

  final ui.Image image;
  final GesteRetouche geste;

  /// Ce que montre la photo et le geste attendu, pour TalkBack.
  final String description;

  /// Rayon du pinceau, en pixels de l'image (tracé en surimpression).
  final double rayonPinceau;

  /// Couleur du tracé : clair pour éclaircir, sombre pour assombrir.
  final bool eclaircir;

  final ValueChanged<Point<double>>? onToucher;

  /// Début et fin d'un glissement.
  final void Function(Point<double> debut, Point<double> fin)? onGlisser;

  /// Points d'un trait de pinceau.
  final ValueChanged<List<Point<double>>>? onPeindre;

  @override
  State<ZoneRetouche> createState() => _ZoneRetoucheState();
}

class _ZoneRetoucheState extends State<ZoneRetouche> {
  int? _pointeur;
  Offset? _debut;
  final List<Offset> _trace = [];

  int get _l => widget.image.width;
  int get _h => widget.image.height;

  void _poser(PointerDownEvent e) {
    if (_pointeur != null) return; // un seul doigt à la fois
    setState(() {
      _pointeur = e.pointer;
      _debut = e.localPosition;
      _trace
        ..clear()
        ..add(e.localPosition);
    });
  }

  void _bouger(PointerMoveEvent e) {
    if (e.pointer != _pointeur) return;
    setState(() => _trace.add(e.localPosition));
  }

  void _lever(PointerUpEvent e, Size zone) {
    if (e.pointer != _pointeur) return;
    final debut = _debut!;
    final fin = e.localPosition;
    final trace = [..._trace, fin];
    _annuler();
    final deplacement = (fin - debut).distance;
    switch (widget.geste) {
      case GesteRetouche.toucher:
        final p = pointImage(fin, zone, _l, _h);
        if (deplacement < toucherMaximal && p != null) {
          widget.onToucher?.call(p);
        }
      case GesteRetouche.glisser:
        final a = pointImage(debut, zone, _l, _h);
        final b = _borner(fin, zone);
        if (deplacement >= gesteMinimal && a != null) {
          widget.onGlisser?.call(a, b);
        }
      case GesteRetouche.peindre:
        // Un point tous les quarts de rayon suffit : le masque est le
        // maximum des cercles.
        final points = traitContinu([
          for (final o in trace) ?pointImage(o, zone, _l, _h),
        ], max(1.0, widget.rayonPinceau / 4));
        if (points.isNotEmpty) widget.onPeindre?.call(points);
    }
  }

  /// Point de l'image le plus proche de [o], même hors de l'image.
  Point<double> _borner(Offset o, Size zone) {
    final e = echelleContain(zone, _l, _h);
    final m = _marge(zone, _l, _h, e);
    return Point(
      ((o.dx - m.dx) / e).clamp(0, _l - 1.0),
      ((o.dy - m.dy) / e).clamp(0, _h - 1.0),
    );
  }

  void _annuler() => setState(() {
    _pointeur = null;
    _debut = null;
    _trace.clear();
  });

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    return Semantics(
      container: true,
      image: true,
      label: widget.description,
      child: AspectRatio(
        aspectRatio: _l / _h,
        child: LayoutBuilder(
          builder: (context, contraintes) {
            final zone = contraintes.biggest;
            return RawGestureDetector(
              gestures: {
                if (widget.geste != GesteRetouche.toucher)
                  EagerGestureRecognizer:
                      GestureRecognizerFactoryWithHandlers<
                        EagerGestureRecognizer
                      >(EagerGestureRecognizer.new, (_) {}),
              },
              child: Listener(
                onPointerDown: _poser,
                onPointerMove: _bouger,
                onPointerUp: (e) => _lever(e, zone),
                onPointerCancel: (e) {
                  if (e.pointer == _pointeur) _annuler();
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(rayonCarte),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      RawImage(image: widget.image, fit: BoxFit.contain),
                      CustomPaint(
                        painter: _PeintreGeste(
                          geste: widget.geste,
                          trace: List.of(_trace),
                          epaisseur:
                              2 *
                              widget.rayonPinceau *
                              echelleContain(zone, _l, _h),
                          eclaircir: widget.eclaircir,
                          accent: c.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Geste en cours : flèche du dégradé (plein effet au départ) ou trait du
/// pinceau, en surimpression.
class _PeintreGeste extends CustomPainter {
  _PeintreGeste({
    required this.geste,
    required this.trace,
    required this.epaisseur,
    required this.eclaircir,
    required this.accent,
  });

  final GesteRetouche geste;
  final List<Offset> trace;
  final double epaisseur;
  final bool eclaircir;
  final Color accent;

  /// Liseré sombre sous les traits blancs : visibles sur un ciel pâle.
  static final Color lisere = Colors.black.withValues(alpha: 0.6);

  @override
  void paint(Canvas canvas, Size size) {
    if (trace.isEmpty) return;
    Paint cercle(Color couleur, double epaisseur) => Paint()
      ..color = couleur
      ..style = PaintingStyle.stroke
      ..strokeWidth = epaisseur;
    switch (geste) {
      case GesteRetouche.toucher:
        return;
      case GesteRetouche.glisser:
        if (trace.length < 2) return;
        final a = trace.first, b = trace.last;
        canvas.drawLine(
          a,
          b,
          Paint()
            ..color = lisere
            ..strokeWidth = 4,
        );
        canvas.drawLine(
          a,
          b,
          Paint()
            ..color = Colors.white
            ..strokeWidth = 2,
        );
        // Plein effet : disque plein ; fin de l'effet : cercle vide.
        canvas.drawCircle(a, 10, Paint()..color = lisere);
        canvas.drawCircle(a, 9, Paint()..color = Colors.white);
        canvas.drawCircle(a, 7, Paint()..color = accent);
        canvas.drawCircle(b, 8, cercle(lisere, 4));
        canvas.drawCircle(b, 8, cercle(Colors.white, 2));
      case GesteRetouche.peindre:
        if (trace.length >= 2) {
          final chemin = Path()..moveTo(trace.first.dx, trace.first.dy);
          for (final o in trace.skip(1)) {
            chemin.lineTo(o.dx, o.dy);
          }
          canvas.drawPath(
            chemin,
            Paint()
              ..color = (eclaircir ? Colors.white : Colors.black).withValues(
                alpha: 0.35,
              )
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round
              ..strokeWidth = max(2, epaisseur),
          );
        }
        // Taille du pinceau sous le doigt, dès le premier contact.
        final rayon = max(1.0, epaisseur / 2);
        canvas.drawCircle(trace.last, rayon, cercle(lisere, 3));
        canvas.drawCircle(trace.last, rayon, cercle(Colors.white, 1.5));
    }
  }

  @override
  bool shouldRepaint(_PeintreGeste ancien) => true;
}
