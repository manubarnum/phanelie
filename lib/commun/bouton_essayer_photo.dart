import 'package:flutter/material.dart';

import '../langues/langues.dart';
import '../theme/theme.dart';

/// Bouton secondaire, en bas d'un outil : passer de la simulation à
/// l'appareil photo (outil Prise de vue).
class BoutonEssayerPhoto extends StatelessWidget {
  const BoutonEssayerPhoto({super.key, required this.onEssayer});

  /// Ouvre la Prise de vue ; `null` désactive le bouton.
  final VoidCallback? onEssayer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(espace16, espace12, espace16, espace4),
      child: OutlinedButton.icon(
        onPressed: onEssayer,
        icon: const Icon(Icons.photo_camera_outlined),
        label: Text(context.textes.essayerPhoto),
      ),
    );
  }
}
