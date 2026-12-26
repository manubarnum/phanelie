import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../langues/langues.dart';
import '../theme/theme.dart';
import 'a_savoir.dart';
import 'barre_outil.dart';
import 'mots_entiers.dart';

/// Marges d'un bloc dans les listes de `DispositionOutil`.
const EdgeInsets margesBloc = EdgeInsets.fromLTRB(
  espace16,
  espace8,
  espace16,
  0,
);

/// Hauteur au plus de l'image d'un outil à onglets, pour qu'elle se voie entière
/// en paysage : ce qui reste sous les onglets, jusqu'aux barres du système. En
/// portrait, `DispositionOutil` la limite davantage.
///
/// [context] : celui de l'écran. À l'intérieur du `Scaffold`, la barre d'état
/// n'est plus comptée.
double hauteurImageSousOnglets(BuildContext context) {
  const onglets = 76.0; // marges comprises
  // Plus basse, elle ne permettrait plus de viser : elle défile alors.
  const min = 160.0;
  return math.max(
    min,
    MediaQuery.sizeOf(context).height -
        MediaQuery.paddingOf(context).vertical -
        hauteurBarre(context) -
        onglets,
  );
}

/// Un paragraphe. [annonce] : TalkBack lit le texte quand il change.
class TexteOutil extends StatelessWidget {
  const TexteOutil(this.texte, {super.key, this.annonce = false});

  final String texte;
  final bool annonce;

  @override
  Widget build(BuildContext context) => Padding(
    padding: margesBloc,
    child: Semantics(
      liveRegion: annonce,
      child: MotsEntiers(child: Text(texte, style: context.styles.corps)),
    ),
  );
}

/// Un texte secondaire, plus petit.
class LegendeOutil extends StatelessWidget {
  const LegendeOutil(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: margesBloc,
    child: MotsEntiers(child: Text(texte, style: context.styles.legende)),
  );
}

/// Le titre d'une section, lu comme tel par TalkBack.
class TitreOutil extends StatelessWidget {
  const TitreOutil(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: margesBloc,
    child: Semantics(
      header: true,
      child: MotsEntiers(child: Text(texte, style: context.styles.sousTitre)),
    ),
  );
}

/// Une valeur à choisir parmi [valeurs], en pastilles. TalkBack lit [titre].
class ChoixPastilles<T> extends StatelessWidget {
  const ChoixPastilles({
    super.key,
    required this.titre,
    required this.valeurs,
    required this.nom,
    required this.choisie,
    required this.onChoix,
  });

  final String titre;
  final List<T> valeurs;
  final String Function(T valeur) nom;
  final T choisie;
  final ValueChanged<T> onChoix;

  @override
  Widget build(BuildContext context) => Padding(
    padding: margesBloc,
    child: Semantics(
      label: titre,
      container: true,
      child: Wrap(
        spacing: espace8,
        children: [
          for (final v in valeurs)
            ChoiceChip(
              label: LibellePastille(nom(v)),
              selected: v == choisie,
              onSelected: (_) => onChoix(v),
            ),
        ],
      ),
    ),
  );
}

/// Ce que donnent les réglages : [message], annoncé par TalkBack à chaque
/// changement, et [aide], lue à part. L'icône dit si le résultat est [reussi].
class CarteResultat extends StatelessWidget {
  const CarteResultat(
    this.message, {
    super.key,
    required this.reussi,
    this.aide,
  });

  final String message;
  final bool reussi;
  final String? aide;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    return Card(
      margin: margesBloc,
      child: Padding(
        padding: const EdgeInsets.all(espace12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(
                reussi ? Icons.check_circle : Icons.info_outline,
                color: reussi ? c.etatCorrecte : c.texteSecondaire,
              ),
            ),
            const SizedBox(width: espace8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    container: true,
                    liveRegion: true,
                    child: MotsEntiers(child: Text(message, style: s.corps)),
                  ),
                  if (aide case final aide?) ...[
                    const SizedBox(height: espace4),
                    Semantics(
                      container: true,
                      child: MotsEntiers(child: Text(aide, style: s.legende)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// « À savoir » : son titre, puis ses [points]. Un bloc par entrée, pour que
/// TalkBack les lise une à une.
List<Widget> blocsASavoir(BuildContext context, List<PointASavoir> points) => [
  TitreOutil(context.textes.aSavoirTitre),
  for (final p in points) _Point(p),
];

class _Point extends StatelessWidget {
  const _Point(this.point);

  final PointASavoir point;

  @override
  Widget build(BuildContext context) => Padding(
    padding: margesBloc,
    child: MotsEntiers(
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: point.titre,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            TextSpan(text: point.texte),
          ],
        ),
        style: context.styles.corps,
      ),
    ),
  );
}
