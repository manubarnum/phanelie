import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../calcul/boussole.dart';
import '../../commun/mots_entiers.dart';
import '../../langues/langues.dart';
import '../../natif/boussole.dart';
import '../../theme/couleurs.dart';
import '../../theme/theme.dart';
import 'textes_heure_doree.dart';

/// Petite rose fixe : nord en haut, flèche vers l'[azimutDeg].
class FlecheDirection extends StatelessWidget {
  const FlecheDirection({super.key, required this.azimutDeg, this.taille = 44});

  final double azimutDeg;
  final double taille;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    return SizedBox(
      width: taille,
      height: taille,
      child: CustomPaint(
        painter: _PeintreFleche(
          azimutDeg: azimutDeg,
          couleurs: c,
          styleNord: context.styles.legende.copyWith(
            color: c.texteSecondaire,
            fontSize: 9,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _PeintreFleche extends CustomPainter {
  _PeintreFleche({
    required this.azimutDeg,
    required this.couleurs,
    required this.styleNord,
  });

  final double azimutDeg;
  final CouleursPhanelie couleurs;
  final TextStyle styleNord;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 1;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = couleurs.trait
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    final n = TextPainter(
      text: TextSpan(text: 'N', style: styleNord),
      textDirection: TextDirection.ltr,
    )..layout();
    n.paint(canvas, Offset(c.dx - n.width / 2, c.dy - r + 1));
    n.dispose();

    // Flèche du centre vers l'azimut (0 = haut, sens horaire).
    final a = azimutDeg * pi / 180;
    final dir = Offset(sin(a), -cos(a));
    final pointe = c + dir * (r - 3);
    final queue = c - dir * (r * 0.45);
    canvas.drawLine(
      queue,
      pointe,
      Paint()
        ..color = couleurs.textePrincipal
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    final normale = Offset(-dir.dy, dir.dx);
    final a1 = pointe - dir * 7 + normale * 4.5;
    final a2 = pointe - dir * 7 - normale * 4.5;
    final tete = Path()
      ..moveTo(pointe.dx, pointe.dy)
      ..lineTo(a1.dx, a1.dy)
      ..lineTo(a2.dx, a2.dy)
      ..close();
    canvas.drawPath(tete, Paint()..color = couleurs.heureDoree);
    canvas.drawPath(
      tete,
      Paint()
        ..color = couleurs.textePrincipal
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_PeintreFleche ancien) =>
      ancien.azimutDeg != azimutDeg ||
      ancien.couleurs != couleurs ||
      ancien.styleNord != styleNord;
}

/// Boussole en direct : cadran tourné selon le cap du téléphone, soleil à
/// l'azimut du lever ou du coucher, consigne pour lui faire face.
///
/// Le capteur n'écoute que si l'écran est visible (aucune page par-dessus :
/// [TickerMode]) et l'appli au premier plan. Sans boussole, la carte
/// disparaît : le cap reste affiché dans les lignes Lever et Coucher.
class BoussoleDirecte extends StatefulWidget {
  const BoussoleDirecte({
    super.key,
    required this.azimutLeverDeg,
    required this.azimutCoucherDeg,
    required this.coucher,
    required this.onChoix,
    required this.latitude,
    required this.longitude,
    this.lectures = lecturesBoussole,
  });

  final double? azimutLeverDeg;
  final double? azimutCoucherDeg;

  /// Lieu choisi : transmis à l'écoute, pour corriger le cap de la
  /// déclinaison magnétique.
  final double latitude;
  final double longitude;

  /// Coucher (vrai) ou lever. Le choix est tenu par l'écran : la carte est
  /// détruite quand la liste défile loin d'elle (E3).
  final bool coucher;

  /// Lever (faux) ou coucher (vrai) choisi par l'utilisateur.
  final ValueChanged<bool> onChoix;

  /// Source des lectures (remplacée dans les tests).
  final SourceBoussole lectures;

  @override
  State<BoussoleDirecte> createState() => _BoussoleDirecteState();
}

class _BoussoleDirecteState extends State<BoussoleDirecte> {
  LectureBoussole? _lecture;
  StreamSubscription<LectureBoussole>? _abonnement;
  late final AppLifecycleListener _cycle;
  bool _visible = false;
  bool _premierPlan = true;

  @override
  void initState() {
    super.initState();
    _cycle = AppLifecycleListener(
      onShow: () => _changer(premierPlan: true),
      onHide: () => _changer(premierPlan: false),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _changer(visible: TickerMode.valuesOf(context).enabled);
  }

  @override
  void didUpdateWidget(BoussoleDirecte ancien) {
    super.didUpdateWidget(ancien);
    // Autre lieu : nouvelle écoute, avec sa déclinaison.
    if (_abonnement != null &&
        (ancien.latitude != widget.latitude ||
            ancien.longitude != widget.longitude)) {
      _abonnement!.cancel();
      _abonnement = null;
      _changer();
    }
  }

  void _changer({bool? visible, bool? premierPlan}) {
    _visible = visible ?? _visible;
    _premierPlan = premierPlan ?? _premierPlan;
    final ecouter = _visible && _premierPlan;
    if (ecouter && _abonnement == null) {
      _abonnement = widget
          .lectures(latitude: widget.latitude, longitude: widget.longitude)
          .listen((l) {
            if (mounted) setState(() => _lecture = l);
          });
    } else if (!ecouter && _abonnement != null) {
      _abonnement!.cancel();
      _abonnement = null;
    }
  }

  @override
  void dispose() {
    _abonnement?.cancel();
    _cycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final lecture = _lecture;
    final lever = widget.azimutLeverDeg;
    final coucher = widget.azimutCoucherDeg;
    if ((lecture != null && !lecture.disponible) ||
        (lever == null && coucher == null)) {
      return const SizedBox.shrink();
    }
    final surCoucher = coucher != null && (widget.coucher || lever == null);
    final cible = surCoucher ? coucher : lever!;
    final cap = lecture?.cap;
    final t = context.textes;
    final capCible = libelleCap(t, cible);
    final consigne = cap == null
        ? t.boussoleLecture
        : guideBoussole(t, angleRelatif(cible, cap), lever: !surCoucher);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: espace16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          espace16,
          espace8,
          espace16,
          espace12,
        ),
        child: Column(
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: espace8,
              children: [
                Tooltip(
                  message: '${t.boussoleAide}\n${t.boussoleAideCap}',
                  triggerMode: TooltipTriggerMode.tap,
                  showDuration: const Duration(seconds: 8),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: zoneTactileMin,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(child: Text(t.boussole, style: s.sousTitre)),
                        const SizedBox(width: espace4),
                        Icon(
                          Icons.info_outline,
                          size: 16,
                          color: c.accentTexte,
                        ),
                      ],
                    ),
                  ),
                ),
                Wrap(
                  spacing: espace8,
                  children: [
                    ChoiceChip(
                      label: LibellePastille(t.soleilLever),
                      selected: !surCoucher,
                      onSelected: lever == null
                          ? null
                          : (_) => widget.onChoix(false),
                    ),
                    ChoiceChip(
                      label: LibellePastille(t.soleilCoucher),
                      selected: surCoucher,
                      onSelected: coucher == null
                          ? null
                          : (_) => widget.onChoix(true),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: espace12),
            Semantics(
              label: consigne,
              child: SizedBox(
                width: 200,
                height: 200,
                child: CustomPaint(
                  painter: _PeintreCadran(
                    cap: cap,
                    cible: cible,
                    couleurs: c,
                    styleLettres: s.corps.copyWith(fontWeight: FontWeight.w700),
                    textes: t,
                  ),
                ),
              ),
            ),
            const SizedBox(height: espace12),
            ExcludeSemantics(
              child: Text(
                consigne,
                textAlign: TextAlign.center,
                style: s.sousTitre,
              ),
            ),
            if (cap != null)
              Padding(
                padding: const EdgeInsets.only(top: espace4),
                child: Text(
                  '${libelleCapTelephone(t, cap)} · '
                  '${surCoucher ? t.boussoleCoucherA(cap: capCible) : t.boussoleLeverA(cap: capCible)}',
                  textAlign: TextAlign.center,
                  style: s.legende.copyWith(color: c.texteSecondaire),
                ),
              ),
            if (lecture?.aEtalonner ?? false)
              Padding(
                padding: const EdgeInsets.only(top: espace8),
                child: Row(
                  children: [
                    Icon(Icons.screen_rotation_alt, color: c.accentTexte),
                    const SizedBox(width: espace8),
                    Expanded(child: Text(t.boussoleEtalonnage, style: s.corps)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Cadran : rose des vents tournée de −cap (le haut = où pointe le
/// téléphone), soleil à l'azimut [cible], repère fixe en haut.
class _PeintreCadran extends CustomPainter {
  _PeintreCadran({
    required this.cap,
    required this.cible,
    required this.couleurs,
    required this.styleLettres,
    required this.textes,
  });

  final double? cap;
  final double cible;
  final CouleursPhanelie couleurs;
  final TextStyle styleLettres;

  /// Pour les lettres des points cardinaux.
  final Textes textes;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 14;
    canvas.drawCircle(c, r, Paint()..color = couleurs.fond);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = couleurs.trait
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    final rotation = -(cap ?? 0) * pi / 180;
    Offset point(double azimut, double rayon) {
      final a = azimut * pi / 180 + rotation;
      return c + Offset(sin(a), -cos(a)) * rayon;
    }

    // Graduations tous les 15°, plus longues tous les 90°.
    for (var d = 0; d < 360; d += 15) {
      final cardinal = d % 90 == 0;
      canvas.drawLine(
        point(d.toDouble(), r),
        point(d.toDouble(), r - (cardinal ? 10 : 5)),
        Paint()
          ..color = cardinal ? couleurs.textePrincipal : couleurs.trait
          ..strokeWidth = cardinal ? 2 : 1,
      );
    }

    final lettres = {
      0: textes.cardinalNord,
      90: textes.cardinalEst,
      180: textes.cardinalSud,
      270: textes.cardinalOuest,
    };
    lettres.forEach((d, lettre) {
      final tp = TextPainter(
        text: TextSpan(
          text: lettre,
          style: styleLettres.copyWith(
            color: d == 0 ? couleurs.accentTexte : couleurs.textePrincipal,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final p = point(d.toDouble(), r - 22);
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
      tp.dispose();
    });

    // Direction du soleil : trait du centre et soleil sur le bord. L'or
    // est cerné (trait d'encre dessous) : seul, il n'a que 2,1:1 sur le
    // papier.
    if (cap != null) {
      final bord = point(cible, r);
      canvas.drawLine(
        c,
        bord,
        Paint()
          ..color = couleurs.textePrincipal
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        c,
        bord,
        Paint()
          ..color = couleurs.heureDoree
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
      final soleil = point(cible, r + 2);
      canvas.drawCircle(soleil, 10, Paint()..color = couleurs.heureDoree);
      canvas.drawCircle(
        soleil,
        10,
        Paint()
          ..color = couleurs.textePrincipal
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
    canvas.drawCircle(c, 4, Paint()..color = couleurs.textePrincipal);

    // Repère fixe : là où pointe le téléphone.
    final triangle = Path()
      ..moveTo(c.dx, c.dy - r - 12)
      ..lineTo(c.dx - 8, c.dy - r - 1)
      ..lineTo(c.dx + 8, c.dy - r - 1)
      ..close();
    canvas.drawPath(triangle, Paint()..color = couleurs.accent);
  }

  @override
  bool shouldRepaint(_PeintreCadran ancien) =>
      ancien.cap != cap ||
      ancien.cible != cible ||
      ancien.couleurs != couleurs ||
      ancien.styleLettres != styleLettres ||
      ancien.textes != textes;
}

/// Pour TalkBack : « Direction du soleil : 127° SE ».
String semantiqueDirection(Textes t, double azimutDeg) =>
    t.soleilDirectionLue(cap: libelleCap(t, azimutDeg));
