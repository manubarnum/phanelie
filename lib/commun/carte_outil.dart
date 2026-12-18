import 'package:flutter/material.dart';

import '../theme/theme.dart';
import 'annotation_carnet.dart';

/// Carte d'accueil d'un outil : icône au trait, titre, une ligne de
/// description. Un outil à venir porte la mention « Bientôt » (annotation
/// manuscrite) et ne s'ouvre pas.
class CarteOutil extends StatelessWidget {
  const CarteOutil({
    super.key,
    required this.icone,
    required this.titre,
    required this.description,
    this.onOuvrir,
    this.bientot = false,
  });

  final IconData icone;
  final String titre;
  final String description;

  /// Ouvre l'outil ; ignoré si [bientot].
  final VoidCallback? onOuvrir;
  final bool bientot;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final actif = !bientot && onOuvrir != null;
    return Semantics(
      container: true,
      button: true,
      enabled: actif,
      label: bientot ? '$titre, bientôt disponible' : titre,
      hint: description,
      onTap: actif ? onOuvrir : null,
      child: ExcludeSemantics(
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: actif ? onOuvrir : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: zoneTactileMin),
              child: Padding(
                padding: const EdgeInsets.all(espace16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      icone,
                      size: 32,
                      color: bientot ? c.texteSecondaire : c.textePrincipal,
                    ),
                    const SizedBox(width: espace16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(titre, style: s.sousTitre),
                          const SizedBox(height: espace4),
                          Text(description, style: s.legende),
                          if (bientot) const AnnotationCarnet('Bientôt'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
