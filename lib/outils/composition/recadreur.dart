import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../calcul/composition.dart';
import '../../commun/grille_composition.dart';
import '../../commun/mots_entiers.dart';
import '../../langues/langues.dart';
import '../../theme/theme.dart';
import 'scenes_composition.dart';
import 'textes_composition.dart';

/// Recadreur : un cadre au format choisi, déplaçable (un doigt) et
/// redimensionnable (deux doigts ou boutons), posé sur une photo. La grille
/// des tiers suit le cadre ; le point fort proche du point d'intérêt
/// s'allume (couleur, forme et libellé).
class Recadreur extends StatefulWidget {
  const Recadreur({super.key, required this.scene, this.onPointFort});

  /// Photo et point d'intérêt.
  final PhotoComposition scene;

  /// Appelé quand le point fort allumé change (parcours guidé).
  final ValueChanged<int?>? onPointFort;

  @override
  State<Recadreur> createState() => _RecadreurState();
}

class _RecadreurState extends State<Recadreur>
    with AutomaticKeepAliveClientMixin {
  /// Garde le cadre quand la page défile loin du recadreur.
  @override
  bool get wantKeepAlive => true;

  FormatCadre _format = FormatCadre.troisDeux;
  late Rectangle<double> _cadre;
  int? _allume;

  /// Pointeurs posés sur l'image, en px écran.
  final Map<int, Offset> _doigts = {};

  SceneComposition get _scene => widget.scene.scene;
  Rectangle<double> get _image => _scene.image;
  double get _largeurMin => largeurMinRelative * _scene.largeur;

  @override
  void initState() {
    super.initState();
    _cadre = contraindreCadre(_image, _image, _format);
    _allume = pointFortAllume(_scene.pointInteret, _cadre);
  }

  void _appliquer(Rectangle<double> cadre, {FormatCadre? format}) {
    final f = format ?? _format;
    final contraint = contraindreCadre(
      cadre,
      _image,
      f,
      largeurMin: _largeurMin,
    );
    // Cadre en butée ou troisième doigt : rien ne change, rien à redessiner.
    if (contraint == _cadre && f == _format) return;
    final allume = pointFortAllume(_scene.pointInteret, contraint);
    setState(() {
      _format = f;
      _cadre = contraint;
    });
    if (allume != _allume) {
      _allume = allume;
      widget.onPointFort?.call(allume);
    }
  }

  void _deplacer(double dx, double dy) => _appliquer(
    Rectangle(_cadre.left + dx, _cadre.top + dy, _cadre.width, _cadre.height),
  );

  void _redimensionner(double facteur) {
    final w = _cadre.width * facteur, h = _cadre.height * facteur;
    final cx = _cadre.left + _cadre.width / 2;
    final cy = _cadre.top + _cadre.height / 2;
    _appliquer(Rectangle(cx - w / 2, cy - h / 2, w, h));
  }

  void _bouger(PointerMoveEvent e, double echelle) {
    final avant = Map.of(_doigts);
    _doigts[e.pointer] = e.localPosition;
    if (_doigts.length == 1) {
      _deplacer(e.delta.dx / echelle, e.delta.dy / echelle);
      return;
    }
    // Deux doigts : l'écart donne la taille, le milieu le déplacement.
    final ids = _doigts.keys.take(2).toList();
    final a0 = avant[ids[0]]!, b0 = avant[ids[1]]!;
    final a1 = _doigts[ids[0]]!, b1 = _doigts[ids[1]]!;
    final ecart0 = (a0 - b0).distance, ecart1 = (a1 - b1).distance;
    // Doigts confondus, avant ou après : pas de rapport d'écarts.
    if (ecart0 < 1 || ecart1 < 1) return;
    final facteur = ecart1 / ecart0; // écarter les doigts agrandit le cadre
    final milieu = ((a1 + b1) - (a0 + b0)) / 2 / echelle;
    final w = _cadre.width * facteur, h = _cadre.height * facteur;
    final cx = _cadre.left + _cadre.width / 2 + milieu.dx;
    final cy = _cadre.top + _cadre.height / 2 + milieu.dy;
    _appliquer(Rectangle(cx - w / 2, cy - h / 2, w, h));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final c = context.couleurs;
    final s = context.styles;
    final pas = 0.05 * _scene.largeur;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: espace8,
          children: [
            for (final f in FormatCadre.values)
              ChoiceChip(
                label: LibellePastille(libelleFormat(f)),
                selected: f == _format,
                tooltip: context.textes.compoFormat(format: libelleFormat(f)),
                onSelected: (_) => _appliquer(_cadre, format: f),
              ),
          ],
        ),
        const SizedBox(height: espace8),
        // En paysage, l'image ne dépasse pas 60 % de l'écran : la page
        // reste facile à faire défiler hors de l'image.
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.6,
            ),
            child: Semantics(
              container: true,
              image: true,
              label: context.textes.compoRecadreurLu(
                description: widget.scene.photo.description(context.textes),
                format: libelleFormat(_format),
              ),
              child: AspectRatio(
                aspectRatio: _scene.largeur / _scene.hauteur,
                child: LayoutBuilder(
                  builder: (context, contraintes) {
                    final echelle = contraintes.maxWidth / _scene.largeur;
                    return RawGestureDetector(
                      // Le recadreur garde ses gestes : la page ne défile pas
                      // pendant qu'on déplace le cadre.
                      gestures: {
                        EagerGestureRecognizer:
                            GestureRecognizerFactoryWithHandlers<
                              EagerGestureRecognizer
                            >(EagerGestureRecognizer.new, (_) {}),
                      },
                      child: Listener(
                        onPointerDown: (e) =>
                            _doigts[e.pointer] = e.localPosition,
                        onPointerMove: (e) => _bouger(e, echelle),
                        onPointerUp: (e) => _doigts.remove(e.pointer),
                        onPointerCancel: (e) => _doigts.remove(e.pointer),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(rayonCarte),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              RepaintBoundary(
                                child: Image.asset(
                                  widget.scene.photo.chemin,
                                  fit: BoxFit.fill,
                                ),
                              ),
                              CustomPaint(
                                painter: PeintreCadre(
                                  cadre: _cadre,
                                  echelle: echelle,
                                  allume: _allume,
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
            ),
          ),
        ),
        const SizedBox(height: espace4),
        Text(widget.scene.photo.credit(context.textes), style: s.legende),
        const SizedBox(height: espace8),
        Semantics(
          liveRegion: true,
          child: Row(
            children: [
              ExcludeSemantics(
                child: Icon(
                  _allume == null ? Icons.radio_button_unchecked : Icons.adjust,
                  color: _allume == null ? c.texteSecondaire : c.accent,
                ),
              ),
              const SizedBox(width: espace8),
              Expanded(
                child: Text(
                  etatRecadreur(context.textes, _allume),
                  style: _allume == null
                      ? s.corps
                      : s.corps.copyWith(
                          color: c.accentTexte,
                          fontWeight: FontWeight.w600,
                        ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: espace8),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            _Bouton(
              Icons.arrow_back,
              context.textes.compoCadreGauche,
              () => _deplacer(-pas, 0),
            ),
            _Bouton(
              Icons.arrow_upward,
              context.textes.compoCadreHaut,
              () => _deplacer(0, -pas),
            ),
            _Bouton(
              Icons.arrow_downward,
              context.textes.compoCadreBas,
              () => _deplacer(0, pas),
            ),
            _Bouton(
              Icons.arrow_forward,
              context.textes.compoCadreDroite,
              () => _deplacer(pas, 0),
            ),
            _Bouton(
              Icons.remove,
              context.textes.compoCadrePetit,
              () => _redimensionner(0.9),
            ),
            _Bouton(
              Icons.add,
              context.textes.compoCadreGrand,
              () => _redimensionner(1 / 0.9),
            ),
          ],
        ),
      ],
    );
  }
}

class _Bouton extends StatelessWidget {
  const _Bouton(this.icone, this.aide, this.onPressed);

  final IconData icone;
  final String aide;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) =>
      IconButton(icon: Icon(icone), tooltip: aide, onPressed: onPressed);
}

/// Voile hors du cadre, bord du cadre, tiers en pointillés fins et points
/// forts ; le point fort allumé est plein, plus grand et en couleur accent.
class PeintreCadre extends CustomPainter {
  PeintreCadre({
    required this.cadre,
    required this.echelle,
    required this.allume,
    required this.accent,
  });

  final Rectangle<double> cadre;
  final double echelle;
  final int? allume;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(
      cadre.left * echelle,
      cadre.top * echelle,
      cadre.width * echelle,
      cadre.height * echelle,
    );
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        Path()..addRect(r),
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.5),
    );
    canvas.drawRect(
      r,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    dessinerGrille(canvas, r);
    final forts = pointsForts(cadre);
    for (var i = 0; i < forts.length; i++) {
      final centre = Offset(forts[i].x * echelle, forts[i].y * echelle);
      if (i == allume) {
        canvas.drawCircle(centre, 11, Paint()..color = Colors.white);
        canvas.drawCircle(centre, 9, Paint()..color = accent);
      } else {
        canvas.drawCircle(
          centre,
          5,
          Paint()
            ..color = Colors.black.withValues(alpha: 0.5)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5,
        );
        canvas.drawCircle(
          centre,
          5,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
    }
  }

  @override
  bool shouldRepaint(PeintreCadre ancien) =>
      ancien.cadre != cadre ||
      ancien.echelle != echelle ||
      ancien.allume != allume ||
      ancien.accent != accent;
}
