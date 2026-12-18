import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Bouton secondaire, en bas d'un outil : passer de la simulation à
/// l'appareil photo (outil Prise de vue).
class BoutonEssayerPhoto extends StatelessWidget {
  const BoutonEssayerPhoto({super.key, required this.onEssayer});

  /// Ouvre la Prise de vue ; `null` désactive le bouton.
  final VoidCallback? onEssayer;

  static const libelle = 'Essayer avec l’appareil photo';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(espace16, espace12, espace16, espace4),
      child: OutlinedButton.icon(
        onPressed: onEssayer,
        icon: const Icon(Icons.photo_camera_outlined),
        label: const Text(libelle),
      ),
    );
  }
}
