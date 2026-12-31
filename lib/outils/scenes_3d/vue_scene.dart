import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../calcul/scenes_3d.dart';
import '../../commun/mots_entiers.dart';
import '../../langues/langues.dart';
import '../../theme/theme.dart';
import 'images_scenes_3d.dart';
import 'loupe_scene.dart';
import 'textes_scenes_3d.dart';

/// La photo d'une scène, point fait sur [point] à cette [ouverture], et la
/// loupe s'il y en a une. TalkBack lit ce que montre l'image, ce qui y est
/// net, et propose une action par sujet à regarder de près.
class VueScene extends StatelessWidget {
  const VueScene({
    super.key,
    required this.scene,
    required this.point,
    required this.ouverture,
    required this.loupe,
    required this.onLoupe,
  });

  final SceneId scene;
  final SujetScene point;
  final int ouverture;

  /// Milieu de la loupe, en pixels de l'image ; `null` : pas de loupe.
  final Offset? loupe;

  /// Un endroit à regarder de près, en pixels de l'image.
  final ValueChanged<Offset> onLoupe;

  String _valeur(Textes t) {
    final etat = etatScene(t, point, ouverture);
    final centre = loupe;
    if (centre == null) return etat;
    final sujet = SujetScene.values
        .where((s) => centreSujet(scene, s) == centre)
        .firstOrNull;
    return '$etat ${sujet == null ? t.sceneLoupe : actionLoupe(t, sujet)}';
  }

  @override
  Widget build(BuildContext context) {
    final t = context.textes;
    return AspectRatio(
      aspectRatio: tailleImageScene.aspectRatio,
      child: Semantics(
        container: true,
        image: true,
        label: descriptionScene(t, scene),
        value: _valeur(t),
        customSemanticsActions: {
          for (final s in SujetScene.values)
            CustomSemanticsAction(label: actionLoupe(t, s)): () =>
                onLoupe(centreSujet(scene, s)),
        },
        child: ExcludeSemantics(
          child: LayoutBuilder(
            builder: (context, contraintes) {
              final echelle = contraintes.maxWidth / tailleImageScene.width;
              return GestureDetector(
                excludeFromSemantics: true,
                onTapUp: (d) => onLoupe(d.localPosition / echelle),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _image(),
                    if (loupe case final centre?)
                      ..._loupe(zoneLoupe(centre), echelle),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// L'image d'avant reste affichée tant que la nouvelle n'est pas prête.
  Widget _image() => Image.asset(
    cheminScene(scene, point, ouverture),
    fit: BoxFit.fill,
    gaplessPlayback: true,
    filterQuality: FilterQuality.medium,
  );

  List<Widget> _loupe(Rect zone, double echelle) {
    final place = placeLoupe(zone);
    final grande = tailleImageScene * echelle * agrandissementLoupe;
    return [
      Positioned.fromRect(
        rect: _aLEchelle(place, echelle),
        child: ClipRect(
          child: Stack(
            children: [
              Positioned(
                left: -zone.left * echelle * agrandissementLoupe,
                top: -zone.top * echelle * agrandissementLoupe,
                width: grande.width,
                height: grande.height,
                child: _image(),
              ),
            ],
          ),
        ),
      ),
      CustomPaint(
        painter: _PeintreCadres([
          _aLEchelle(place, echelle),
          _aLEchelle(zone, echelle),
        ]),
      ),
    ];
  }
}

Rect _aLEchelle(Rect r, double e) =>
    Rect.fromLTWH(r.left * e, r.top * e, r.width * e, r.height * e);

/// Cadres blancs cernés de noir, visibles sur toute photo : la zone montrée,
/// et la même, agrandie.
class _PeintreCadres extends CustomPainter {
  const _PeintreCadres(this.cadres);

  final List<Rect> cadres;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (couleur, epaisseur) in [
      (Colors.black, 4.0),
      (Colors.white, 2.0),
    ]) {
      final trait = Paint()
        ..style = PaintingStyle.stroke
        ..color = couleur
        ..strokeWidth = epaisseur;
      // Vers l'intérieur : au bord de la photo, le trait serait coupé.
      for (final cadre in cadres) {
        canvas.drawRect(cadre.deflate(2), trait);
      }
    }
  }

  @override
  bool shouldRepaint(_PeintreCadres ancien) =>
      !_memesCadres(ancien.cadres, cadres);

  static bool _memesCadres(List<Rect> a, List<Rect> b) =>
      a.length == b.length && a.indexed.every((e) => e.$2 == b[e.$1]);
}

/// La scène en illustration, dans une fiche : le citron net, à f/8.
class ApercuScene extends StatelessWidget {
  const ApercuScene(this.scene, {super.key});

  final SceneId scene;

  static const SujetScene _point = SujetScene.citron;
  static const int _ouverture = 15;
  static const double _hauteurMax = 320;

  @override
  Widget build(BuildContext context) {
    final t = context.textes;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: _hauteurMax),
            child: AspectRatio(
              aspectRatio: tailleImageScene.aspectRatio,
              child: Semantics(
                image: true,
                label:
                    '${descriptionScene(t, scene)} '
                    '${etatScene(t, _point, _ouverture)}',
                child: ExcludeSemantics(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(rayonCarte),
                    child: LayoutBuilder(
                      builder: (context, contraintes) => Image.asset(
                        cheminScene(scene, _point, _ouverture),
                        fit: BoxFit.cover,
                        // Décode à la taille affichée : moins de mémoire.
                        cacheWidth: math.max(
                          1,
                          (contraintes.maxWidth *
                                  MediaQuery.devicePixelRatioOf(context))
                              .round(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: espace4),
          MotsEntiers(
            child: Text(t.sceneImageSynthese, style: context.styles.legende),
          ),
        ],
      ),
    );
  }
}
