import 'dart:math';

import 'package:flutter/material.dart';

import '../../calcul/composition.dart';
import '../../commun/mots_entiers.dart';
import '../../langues/langues.dart';
import '../../theme/couleurs.dart';
import '../../theme/theme.dart';
import 'scenes_composition.dart';
import 'textes_composition.dart';

/// Jeu « Où regarde-t-on ? » : on touche la photo, puis le point d'intérêt
/// est entouré et l'explication s'affiche. Avec TalkBack, ou sans viser,
/// le bouton « Voir la réponse » donne le même retour. Une photo par manche ;
/// « Photo suivante » passe à la manche suivante.
class JeuRegard extends StatefulWidget {
  const JeuRegard({super.key, required this.manches, this.onReussite});

  final List<PhotoComposition> manches;

  /// Appelé à chaque touche réussie, y compris après « Recommencer » et à
  /// chaque manche (parcours guidé : ignorer les appels suivants).
  final VoidCallback? onReussite;

  @override
  State<JeuRegard> createState() => _JeuRegardState();
}

class _JeuRegardState extends State<JeuRegard>
    with AutomaticKeepAliveClientMixin {
  /// Garde la manche en cours quand la page défile loin du jeu.
  @override
  bool get wantKeepAlive => true;

  int _manche = 0;

  PhotoComposition get _courante => widget.manches[_manche];
  SceneComposition get _scene => _courante.scene;
  bool get _derniere => _manche == widget.manches.length - 1;

  /// Touche, en px image ; `null` avant de jouer.
  Point<double>? _touche;

  /// Vrai si la réponse a été demandée sans toucher.
  bool _reponse = false;

  bool get _joue => _touche != null || _reponse;
  bool get _reussie {
    final t = _touche;
    return t != null &&
        toucheReussie(t, _scene.pointInteret, _scene.rayonTouche);
  }

  void _toucher(Offset position, double echelle) {
    if (_joue) return;
    setState(
      () => _touche = Point(position.dx / echelle, position.dy / echelle),
    );
    if (_reussie) widget.onReussite?.call();
  }

  void _recommencer() => setState(() {
    _touche = null;
    _reponse = false;
  });

  /// Manche suivante ; après la dernière, retour à la première.
  void _suivante() => setState(() {
    _manche = _derniere ? 0 : _manche + 1;
    _touche = null;
    _reponse = false;
  });

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final c = context.couleurs;
    final s = context.styles;
    final scene = _scene;
    final n = widget.manches.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.textes.compoConsigneJeu, style: s.corps),
        if (n > 1)
          Text(
            context.textes.photoNumero(numero: '${_manche + 1}', total: '$n'),
            style: s.legende,
          ),
        const SizedBox(height: espace8),
        // En paysage, l'image ne dépasse pas 60 % de l'écran : la photo se
        // voit d'un coup d'œil.
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.6,
            ),
            child: Semantics(
              container: true,
              image: true,
              label: _courante.photo.description(context.textes),
              child: AspectRatio(
                aspectRatio: scene.largeur / scene.hauteur,
                child: LayoutBuilder(
                  builder: (context, contraintes) {
                    final echelle = contraintes.maxWidth / scene.largeur;
                    return GestureDetector(
                      // Le double appui de TalkBack toucherait la photo en
                      // (0, 0) : « Voir la réponse » le remplace.
                      excludeFromSemantics: true,
                      onTapUp: (d) => _toucher(d.localPosition, echelle),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(rayonCarte),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            RepaintBoundary(
                              child: Image.asset(
                                _courante.photo.chemin,
                                fit: BoxFit.fill,
                              ),
                            ),
                            if (_joue)
                              CustomPaint(
                                painter: PeintreReponse(
                                  interet: scene.pointInteret,
                                  rayon: scene.rayonTouche,
                                  touche: _touche,
                                  echelle: echelle,
                                  accent: c.accent,
                                ),
                              ),
                          ],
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
        Text(_courante.photo.credit(context.textes), style: s.legende),
        const SizedBox(height: espace8),
        if (!_joue)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(zoneTactileMin, zoneTactileMin),
              ),
              onPressed: () => setState(() => _reponse = true),
              child: Text(context.textes.voirReponse),
            ),
          )
        else
          Semantics(
            liveRegion: true,
            container: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_touche != null)
                  Row(
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          _reussie ? Icons.check_circle : Icons.info_outline,
                          color: _reussie ? c.etatCorrecte : c.texteSecondaire,
                        ),
                      ),
                      const SizedBox(width: espace8),
                      Expanded(
                        child: Text(
                          retourJeu(context.textes, reussie: _reussie),
                          style: s.corps.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: espace8),
                if (_courante.explication case final explication?)
                  Text(explication(context.textes), style: s.corps),
                const SizedBox(height: espace8),
                Wrap(
                  spacing: espace8,
                  runSpacing: espace4,
                  children: [
                    for (final a in AttraitRegard.values)
                      if (scene.attraits.contains(a))
                        Chip(
                          avatar: Icon(_iconeAttrait(a), size: 18),
                          label: LibellePastille(nomAttrait(context.textes, a)),
                        ),
                  ],
                ),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: espace8,
                  children: [
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(zoneTactileMin, zoneTactileMin),
                      ),
                      onPressed: _recommencer,
                      child: Text(context.textes.recommencer),
                    ),
                    if (n > 1)
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(
                            zoneTactileMin,
                            zoneTactileMin,
                          ),
                        ),
                        onPressed: _suivante,
                        child: Text(
                          _derniere
                              ? context.textes.jeuPremierePhoto
                              : context.textes.photoSuivante,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

IconData _iconeAttrait(AttraitRegard a) => switch (a) {
  AttraitRegard.nettete => Icons.center_focus_strong,
  AttraitRegard.lumiere => Icons.light_mode_outlined,
  AttraitRegard.couleur => Icons.palette_outlined,
  AttraitRegard.lignes => Icons.timeline,
  AttraitRegard.cadre => Icons.crop_free,
};

/// Cercle en pointillés autour du point d'intérêt et croix à l'endroit
/// touché.
class PeintreReponse extends CustomPainter {
  PeintreReponse({
    required this.interet,
    required this.rayon,
    required this.touche,
    required this.echelle,
    required this.accent,
  });

  final Point<double> interet;
  final double rayon, echelle;
  final Point<double>? touche;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(interet.x * echelle, interet.y * echelle);
    final r = rayon * echelle;
    final ombre = Paint()
      ..color = cerneContraste(accent).withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    final trait = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    const n = 24;
    for (var i = 0; i < n; i += 1) {
      final a = 2 * pi * i / n;
      final rect = Rect.fromCircle(center: centre, radius: r);
      canvas.drawArc(rect, a, pi / n, false, ombre);
      canvas.drawArc(rect, a, pi / n, false, trait);
    }
    final t = touche;
    if (t != null) {
      final p = Offset(t.x * echelle, t.y * echelle);
      final sombre = Paint()
        ..color = Colors.black.withValues(alpha: 0.5)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round;
      final croix = Paint()
        ..color = Colors.white
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      for (final trait in [sombre, croix]) {
        canvas.drawLine(p - const Offset(8, 8), p + const Offset(8, 8), trait);
        canvas.drawLine(
          p - const Offset(8, -8),
          p + const Offset(8, -8),
          trait,
        );
      }
    }
  }

  @override
  bool shouldRepaint(PeintreReponse ancien) =>
      ancien.interet != interet ||
      ancien.rayon != rayon ||
      ancien.touche != touche ||
      ancien.echelle != echelle ||
      ancien.accent != accent;
}
