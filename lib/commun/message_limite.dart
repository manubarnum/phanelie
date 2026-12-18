import 'package:flutter/material.dart';

import '../theme/theme.dart';
import 'format_nombres.dart';

/// Texte par défaut du bandeau.
const String texteLimiteAtteinte =
    'Limite atteinte$espaceInsecable: déverrouillez un autre réglage';

/// Bandeau « Limite atteinte » : bordé de la couleur « limite », avec l'icône
/// cadenas (la couleur seule ne suffit pas, surtout la nuit où elle est proche
/// de l'accent). Annoncé par TalkBack dès qu'il apparaît.
class MessageLimite extends StatelessWidget {
  const MessageLimite({super.key, this.message = texteLimiteAtteinte});

  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: espace16,
          vertical: espace12,
        ),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(rayonCarte),
          border: Border.all(color: c.etatLimite, width: 2),
        ),
        child: Row(
          children: [
            ExcludeSemantics(child: Icon(Icons.lock, color: c.etatLimite)),
            const SizedBox(width: espace12),
            Expanded(child: Text(message, style: context.styles.corps)),
          ],
        ),
      ),
    );
  }
}
