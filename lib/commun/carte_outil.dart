import 'package:flutter/material.dart';

import '../langues/langues.dart';
import '../theme/theme.dart';
import 'annotation_carnet.dart';
import 'mots_entiers.dart';

/// Carte d'accueil d'un outil : icône au trait, titre, une ligne de
/// description. Un outil à venir porte la mention « Bientôt » (annotation
/// manuscrite) et ne s'ouvre pas ; de même, dans un navigateur, un outil
/// réservé à Android, avec la mention « Dans l'appli Android ».
class CarteOutil extends StatelessWidget {
  const CarteOutil({
    super.key,
    required this.icone,
    required this.titre,
    required this.description,
    this.onOuvrir,
    this.bientot = false,
    this.reserveAndroid = false,
  });

  final IconData icone;
  final String titre;
  final String description;

  /// Ouvre l'outil ; ignoré si [bientot] ou [reserveAndroid].
  final VoidCallback? onOuvrir;
  final bool bientot;

  /// Outil absent de la version web ; l'emporte sur [bientot].
  final bool reserveAndroid;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final t = context.textes;
    final absent = bientot || reserveAndroid;
    final actif = !absent && onOuvrir != null;
    return Semantics(
      container: true,
      button: true,
      enabled: actif,
      label: reserveAndroid
          ? t.carteAndroidLue(outil: titre)
          : bientot
          ? t.carteBientotLue(outil: titre)
          : titre,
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
                      color: absent ? c.texteSecondaire : c.textePrincipal,
                    ),
                    const SizedBox(width: espace16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MotsEntiers(child: Text(titre, style: s.sousTitre)),
                          const SizedBox(height: espace4),
                          MotsEntiers(
                            child: Text(description, style: s.legende),
                          ),
                          if (reserveAndroid)
                            AnnotationCarnet(t.carteAndroid)
                          else if (bientot)
                            AnnotationCarnet(t.carteBientot),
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
