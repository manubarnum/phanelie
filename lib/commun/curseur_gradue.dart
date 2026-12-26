import 'package:flutter/material.dart';

import '../langues/langues.dart';
import '../theme/theme.dart';
import 'mots_entiers.dart';

/// Opacité des éléments d'un réglage verrouillé : estompés mais lisibles.
const double opaciteVerrouille = 0.55;

/// Réglage par index (en tiers d'IL pour l'exposition) : libellé, valeur en
/// Mono, boutons − / +, cadenas facultatif, puis piste dessinée comme une
/// règle graduée (grands traits tous les 3 crans) avec un curseur en barre
/// verticale accent.
///
/// Sans [onMoins] ou [onPlus], le bouton est désactivé. Verrouillé : cadenas
/// fermé (accent), règle, boutons et curseur estompés et figés.
class CurseurGradue extends StatelessWidget {
  const CurseurGradue({
    super.key,
    required this.nom,
    required this.valeur,
    required this.index,
    required this.indexMax,
    required this.aideMoins,
    required this.aidePlus,
    required this.onIndex,
    required this.onMoins,
    required this.onPlus,
    this.detail,
    this.onDebut,
    this.verrouille,
    this.onVerrou,
    this.etatVerrouille,
    this.crans = 3,
  }) : assert(indexMax > 0, 'au moins 2 valeurs (Slider sans division)'),
       assert(
         verrouille == null || etatVerrouille != null,
         'le cadenas doit être annoncé',
       );

  /// Nom du réglage (« Ouverture »).
  final String nom;

  /// Valeur affichée et lue par TalkBack (« f/8 »).
  final String valeur;

  /// Petite ligne sous la valeur (ex. focale équivalente).
  final String? detail;

  final int index;
  final int indexMax;

  final String aideMoins;
  final String aidePlus;
  final ValueChanged<int> onIndex;
  final VoidCallback? onMoins;
  final VoidCallback? onPlus;

  /// Début d'un glissement sur la piste.
  final VoidCallback? onDebut;

  /// Null : pas de cadenas. Sinon, état du cadenas.
  final bool? verrouille;
  final VoidCallback? onVerrou;

  /// Mot ajouté à la lecture TalkBack quand le réglage est verrouillé
  /// (« Ouverture f/8, verrouillée » ; « ISO 100, verrouillé »).
  final String? etatVerrouille;

  /// Un grand trait tous les [crans] index (3 = 1 IL en tiers d'IL).
  final int crans;

  bool get _verrouille => verrouille ?? false;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final actif = !_verrouille;
    final annonce =
        '$nom $valeur${detail == null ? '' : ', $detail'}'
        '${_verrouille ? ', $etatVerrouille' : ''}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(espace4, espace8, espace4, 0),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove),
                  tooltip: aideMoins,
                  onPressed: actif ? onMoins : null,
                ),
                Expanded(
                  child: Semantics(
                    container: true,
                    label: annonce,
                    child: ExcludeSemantics(
                      child: Opacity(
                        opacity: actif ? 1 : opaciteVerrouille,
                        child: Column(
                          children: [
                            MotsEntiers(
                              child: Text(
                                nom,
                                style: s.legende,
                                textAlign: TextAlign.center,
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(valeur, style: s.valeurReglage),
                            ),
                            if (detail != null)
                              MotsEntiers(
                                child: Text(
                                  detail!,
                                  style: s.legende,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add),
                  tooltip: aidePlus,
                  onPressed: actif ? onPlus : null,
                ),
                if (verrouille != null)
                  IconButton(
                    icon: Icon(_verrouille ? Icons.lock : Icons.lock_open),
                    color: _verrouille ? c.accent : c.texteSecondaire,
                    tooltip: _verrouille
                        ? context.textes.curseurDeverrouiller(reglage: nom)
                        : context.textes.curseurVerrouiller(reglage: nom),
                    isSelected: _verrouille,
                    onPressed: onVerrou,
                  ),
              ],
            ),
            Opacity(
              opacity: actif ? 1 : opaciteVerrouille,
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 24,
                  trackShape: RegleGraduee(
                    divisions: indexMax,
                    crans: crans,
                    couleur: c.trait,
                  ),
                  thumbShape: BarreCurseur(couleur: c.accent),
                  overlayColor: c.accent.withValues(alpha: 0.15),
                  tickMarkShape: SliderTickMarkShape.noTickMark,
                  showValueIndicator: ShowValueIndicator.never,
                ),
                child: Slider(
                  value: index.clamp(0, indexMax).toDouble(),
                  max: indexMax.toDouble(),
                  divisions: indexMax,
                  // Le curseur n'accepte pas de libellé propre : son nom passe dans
                  // la valeur lue (« Ouverture f/8 » et non « 62 % »).
                  semanticFormatterCallback: (_) => '$nom $valeur',
                  onChangeStart: actif && onDebut != null
                      ? (_) => onDebut!()
                      : null,
                  onChanged: actif
                      ? (v) {
                          if (v.round() != index) onIndex(v.round());
                        }
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Piste du curseur : une règle au trait, petit trait à chaque index, grand
/// trait tous les [crans] index.
class RegleGraduee extends SliderTrackShape with BaseSliderTrackShape {
  const RegleGraduee({
    required this.divisions,
    required this.crans,
    required this.couleur,
  });

  final int divisions;
  final int crans;
  final Color couleur;

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isEnabled = false,
    bool isDiscrete = false,
    required TextDirection textDirection,
  }) {
    final rect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    final pinceau = Paint()
      ..color = couleur
      ..strokeWidth = epaisseurTrait;
    final canvas = context.canvas;
    final y = rect.center.dy;
    canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), pinceau);
    if (divisions <= 0) return;
    for (var i = 0; i <= divisions; i++) {
      final x = rect.left + rect.width * i / divisions;
      final demi = i % crans == 0 ? rect.height / 2 : rect.height / 5;
      canvas.drawLine(Offset(x, y - demi), Offset(x, y + demi), pinceau);
    }
  }
}

/// Curseur : barre verticale arrondie.
class BarreCurseur extends SliderComponentShape {
  const BarreCurseur({required this.couleur});

  final Color couleur;

  static const Size taille = Size(6, 32);

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => taille;

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    context.canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center,
          width: taille.width,
          height: taille.height,
        ),
        const Radius.circular(3),
      ),
      Paint()..color = couleur,
    );
  }
}
