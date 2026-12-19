import 'package:flutter/material.dart';

import '../../calcul/balance_blancs.dart';
import '../../theme/theme.dart';
import 'mire_reference.dart';

/// Icône d'un préréglage, comme sur un boîtier.
IconData iconeLumiere(PrereglageLumiere p) => switch (p) {
  PrereglageLumiere.bougie => Icons.local_fire_department_outlined,
  PrereglageLumiere.ampoule => Icons.wb_incandescent_outlined,
  PrereglageLumiere.neon => Icons.wb_iridescent_outlined,
  PrereglageLumiere.soleil => Icons.wb_sunny_outlined,
  PrereglageLumiere.flash => Icons.flash_on,
  PrereglageLumiere.nuageux => Icons.wb_cloudy_outlined,
  PrereglageLumiere.ombre => Icons.wb_shade,
};

/// Dessin de la mire, sous les multiplicateurs [dominante].
class PeintreMire extends CustomPainter {
  PeintreMire({this.dominante = (r: 1, g: 1, b: 1)});

  final Rvb dominante;

  @override
  void paint(Canvas canvas, Size size) {
    for (final z in zonesMire) {
      final c = couleurAvecDominante(z.couleur, dominante);
      canvas.drawRect(
        Rect.fromLTWH(
          z.gauche * size.width,
          z.haut * size.height,
          z.largeur * size.width,
          z.hauteur * size.height,
        ),
        Paint()..color = Color.from(alpha: 1, red: c.r, green: c.g, blue: c.b),
      );
    }
  }

  @override
  bool shouldRepaint(PeintreMire ancien) => ancien.dominante != dominante;
}

/// La mire vue à travers les multiplicateurs [correction] (matrice
/// d'affichage), avec la dominante [dominante] déjà dans l'image. Appui
/// long : la photo sans [correction], annoncée par [badge]. Un toucher
/// renvoie le point (de 0 à 1) à [onToucher] ; [point] est marqué.
class PhotoBalance extends StatefulWidget {
  const PhotoBalance({
    super.key,
    required this.correction,
    required this.badge,
    required this.semantique,
    this.dominante = (r: 1, g: 1, b: 1),
    this.onToucher,
    this.point,
  });

  final Rvb correction;
  final Rvb dominante;
  final String badge;
  final String semantique;
  final ValueChanged<Offset>? onToucher;
  final Offset? point;

  @override
  State<PhotoBalance> createState() => _PhotoBalanceState();
}

class _PhotoBalanceState extends State<PhotoBalance> {
  bool _avant = false;

  void _avantApres(bool v) => setState(() => _avant = v);

  @override
  Widget build(BuildContext context) {
    final neutre = (r: 1.0, g: 1.0, b: 1.0);
    return Semantics(
      image: true,
      label: widget.semantique,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(rayonCarte),
        child: AspectRatio(
          aspectRatio: rapportMire,
          child: LayoutBuilder(
            builder: (context, contraintes) {
              final taille = contraintes.biggest;
              return GestureDetector(
                onTapUp: widget.onToucher == null
                    ? null
                    : (d) => widget.onToucher!(
                        Offset(
                          (d.localPosition.dx / taille.width).clamp(0.0, 1.0),
                          (d.localPosition.dy / taille.height).clamp(0.0, 1.0),
                        ),
                      ),
                onLongPressStart: (_) => _avantApres(true),
                onLongPressEnd: (_) => _avantApres(false),
                onLongPressCancel: () => _avantApres(false),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColorFiltered(
                      colorFilter: ColorFilter.matrix(
                        matriceAffichage(_avant ? neutre : widget.correction),
                      ),
                      child: CustomPaint(
                        painter: PeintreMire(dominante: widget.dominante),
                      ),
                    ),
                    if (widget.point case final p?)
                      Positioned(
                        left: p.dx * taille.width - 12,
                        top: p.dy * taille.height - 12,
                        child: IgnorePointer(
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                              boxShadow: const [
                                BoxShadow(color: Colors.black54, blurRadius: 3),
                              ],
                            ),
                          ),
                        ),
                      ),
                    if (_avant)
                      Positioned(
                        left: espace8,
                        top: espace8,
                        child: _Badge(widget.badge),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: espace8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        texte,
        style: context.styles.legende.copyWith(color: Colors.white),
      ),
    );
  }
}
