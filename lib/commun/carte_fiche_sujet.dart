import 'package:flutter/material.dart';

import '../calcul/fiches.dart';
import '../theme/theme.dart';
import 'format_nombres.dart';

/// Carte d'une fiche « Par sujet » : titre, réglages clés en Mono
/// (« f/2.8 · 85 mm · 1/250 ») et bouton « Essayer ».
class CarteFicheSujet extends StatelessWidget {
  const CarteFicheSujet({
    super.key,
    required this.fiche,
    required this.onEssayer,
  });

  final FicheSujet fiche;

  /// Ouvre la fiche.
  final VoidCallback onEssayer;

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    final cles = reglagesCles(fiche);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(espace16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(fiche.titre, style: s.sousTitre),
            ),
            if (cles.isNotEmpty) ...[
              const SizedBox(height: espace8),
              Semantics(
                // Lu « f/2.8, 85 mm, 1/250 » plutôt que « point médian ».
                container: true,
                label:
                    'Réglages clés$espaceInsecable: '
                    '${cles.replaceAll(' · ', ', ')}',
                child: ExcludeSemantics(
                  child: Text(
                    cles,
                    style: s.corps.copyWith(
                      fontFamily: s.valeurReglage.fontFamily,
                      fontVariations: s.valeurReglage.fontVariations,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: espace12),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Semantics(
                container: true,
                label: 'Essayer$espaceInsecable: ${fiche.titre}',
                excludeSemantics: true,
                button: true,
                onTap: onEssayer,
                child: FilledButton(
                  onPressed: onEssayer,
                  child: const Text('Essayer'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
