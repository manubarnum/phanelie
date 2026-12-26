import 'package:flutter/material.dart';

import '../../calcul/parcours.dart';
import '../../commun/annotation_carnet.dart';
import '../../commun/mots_entiers.dart';
import '../../langues/langues.dart';
import '../../theme/theme.dart';
import 'textes_parcours.dart';

/// Les 12 étapes par niveau, reliées par un fil en pointillés. Étape faite :
/// rond coché, libellé « Étape faite » et annotation manuscrite ; étape
/// suggérée : libellé « Suggérée ». Le niveau en cours est en accent.
class FilParcours extends StatelessWidget {
  const FilParcours({
    super.key,
    required this.etapes,
    required this.progression,
    required this.onOuvrir,
  });

  final List<EtapeParcours> etapes;
  final ProgressionParcours progression;
  final ValueChanged<EtapeParcours> onOuvrir;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final suivante = progression.etapeSuivante(etapes);
    final niveauEnCours = suivante == null ? null : niveauDe(suivante);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final n in NiveauParcours.values) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              espace16,
              espace24,
              espace16,
              espace8,
            ),
            child: Semantics(
              header: true,
              child: MotsEntiers(
                child: Text(
                  titreNiveau(context.textes, n),
                  style: s.sousTitre.copyWith(
                    color: n == niveauEnCours ? c.accentTexte : null,
                  ),
                ),
              ),
            ),
          ),
          for (final e in etapes.where((e) => e.niveau == n))
            _LigneEtape(
              etape: e,
              faite: progression.estFaite(e),
              suggeree: e.id == suivante,
              premiere: e == etapes.firstWhere((x) => x.niveau == n),
              derniere: e == etapes.lastWhere((x) => x.niveau == n),
              onTap: () => onOuvrir(e),
            ),
        ],
      ],
    );
  }
}

class _LigneEtape extends StatelessWidget {
  const _LigneEtape({
    required this.etape,
    required this.faite,
    required this.suggeree,
    required this.premiere,
    required this.derniere,
    required this.onTap,
  });

  final EtapeParcours etape;
  final bool faite, suggeree, premiere, derniere;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final numero = etape.id.index + 1;
    final etat = faite
        ? context.textes.parcEtapeFaite
        : suggeree
        ? context.textes.parcSuggeree
        : null;
    final duree = etape.dureeMinutes;
    return Semantics(
      button: true,
      label: [
        context.textes.parcEtapeLue(numero: '$numero', titre: etape.titre),
        ?etat,
        if (duree != null) libelleDuree(context.textes, duree),
      ].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: espace16 + 40,
                child: CustomPaint(
                  painter: _PeintreFil(
                    couleur: c.trait,
                    haut: !premiere,
                    bas: !derniere,
                  ),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.only(left: espace16),
                      child: _Repere(
                        numero: numero,
                        faite: faite,
                        suggeree: suggeree,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: espace12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: espace12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      MotsEntiers(
                        child: Text(
                          etape.titre,
                          style: s.corps.copyWith(
                            fontWeight: suggeree ? FontWeight.w700 : null,
                          ),
                        ),
                      ),
                      Wrap(
                        spacing: espace8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (etat != null)
                            Text(
                              etat,
                              style: s.legende.copyWith(
                                color: c.accentTexte,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          if (duree != null)
                            Text(
                              libelleDuree(context.textes, duree),
                              style: s.legende,
                            ),
                          if (faite)
                            AnnotationCarnet(
                              context.textes.parcAnnotationFaite,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(right: espace16),
                child: Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rond numéroté ; coché (plein, accent) si l'étape est faite ; cerclé
/// d'accent si elle est suggérée.
class _Repere extends StatelessWidget {
  const _Repere({
    required this.numero,
    required this.faite,
    required this.suggeree,
  });

  final int numero;
  final bool faite, suggeree;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    return SizedBox.square(
      dimension: 32,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: faite ? c.accent : c.fond,
          border: Border.all(
            color: faite || suggeree ? c.accent : c.trait,
            width: suggeree ? 2.5 : 1.5,
          ),
        ),
        child: Center(
          child: faite
              ? Icon(Icons.check, size: 20, color: c.fond)
              : MediaQuery.withNoTextScaling(
                  child: Text(
                    '$numero',
                    style: context.styles.legende.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Fil vertical en pointillés, au centre de la colonne des repères.
class _PeintreFil extends CustomPainter {
  _PeintreFil({required this.couleur, required this.haut, required this.bas});

  final Color couleur;
  final bool haut, bas;

  @override
  void paint(Canvas canvas, Size size) {
    final x = espace16 + (size.width - espace16) / 2;
    final p = Paint()
      ..color = couleur
      ..strokeWidth = 1.5;
    final milieu = size.height / 2;
    final debut = haut ? 0.0 : milieu;
    final fin = bas ? size.height : milieu;
    for (var y = debut; y < fin; y += 6) {
      canvas.drawLine(Offset(x, y), Offset(x, (y + 3).clamp(debut, fin)), p);
    }
  }

  @override
  bool shouldRepaint(_PeintreFil ancien) =>
      ancien.couleur != couleur || ancien.haut != haut || ancien.bas != bas;
}
