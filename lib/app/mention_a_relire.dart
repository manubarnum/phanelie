import 'package:flutter/material.dart';

import '../langues/etat_langue.dart';
import '../langues/langues.dart';
import '../theme/theme.dart';
import 'preferences_appli.dart';
import 'signalement.dart';

/// « Traduction à relire. Une erreur ? Dites-le-nous. », dans une langue
/// qu'aucun relecteur n'a encore validée. Rien dans les autres.
class MentionARelire extends StatelessWidget {
  const MentionARelire({super.key, required this.ecran, this.fermable = false});

  /// Nom de l'écran où elle s'affiche, pour le message.
  final String ecran;

  /// Vrai sur l'accueil : fermée, elle ne revient pas dans cette langue.
  final bool fermable;

  @override
  Widget build(BuildContext context) {
    final t = context.textes;
    if (t.etat != EtatLangue.aRelire) return const SizedBox.shrink();
    final prefs = PreferencesAppli.instance;
    return ValueListenableBuilder<Set<String>>(
      valueListenable: prefs.mentionsFermees,
      builder: (context, fermees, _) {
        if (fermable && fermees.contains(t.langue.name)) {
          return const SizedBox.shrink();
        }
        return Card(
          margin: const EdgeInsets.only(bottom: espace16),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(espace16, espace8, espace8, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: espace8),
                        child: Text(
                          t.traductionARelire,
                          style: context.styles.corps,
                        ),
                      ),
                    ),
                    if (fermable)
                      IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: t.fermer,
                        onPressed: () => prefs.fermerMention(t.langue),
                      ),
                  ],
                ),
                LienSignalement(ecran: ecran, marges: EdgeInsets.zero),
              ],
            ),
          ),
        );
      },
    );
  }
}
