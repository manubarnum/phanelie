import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Message affiché quand la photo d'un outil n'a pas pu être lue.
const String messagePhotoIllisible = 'Photo illisible.';

/// Message d'échec d'une lecture, avec un bouton « Réessayer », à la place
/// d'un sablier qui ne s'arrêterait jamais.
class MessageReessayer extends StatelessWidget {
  const MessageReessayer({
    super.key,
    required this.message,
    required this.onReessayer,
  });

  final String message;
  final VoidCallback onReessayer;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(espace16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: context.styles.corps,
            ),
          ),
          const SizedBox(height: espace12),
          OutlinedButton(
            onPressed: onReessayer,
            child: const Text('Réessayer'),
          ),
        ],
      ),
    ),
  );
}
