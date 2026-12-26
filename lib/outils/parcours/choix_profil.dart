import 'package:flutter/material.dart';

import '../../calcul/parcours.dart';
import '../../commun/mots_entiers.dart';
import '../../langues/langues.dart';
import '../../theme/theme.dart';
import 'textes_parcours.dart';

/// Choix de l'appareil : deux grands boutons, le choix courant marqué.
class ChoixProfil extends StatelessWidget {
  const ChoixProfil({super.key, required this.onChoix, this.actuel});

  final ValueChanged<ProfilAppareil> onChoix;
  final ProfilAppareil? actuel;

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: MotsEntiers(
            child: Text(context.textes.parcQuestionProfil, style: s.sousTitre),
          ),
        ),
        const SizedBox(height: espace8),
        MotsEntiers(
          child: Text(context.textes.parcDetailProfil, style: s.corps),
        ),
        const SizedBox(height: espace16),
        for (final p in ProfilAppareil.values)
          Padding(
            padding: const EdgeInsets.only(bottom: espace12),
            child: _BoutonProfil(
              profil: p,
              choisi: p == actuel,
              onPressed: () => onChoix(p),
            ),
          ),
      ],
    );
  }
}

class _BoutonProfil extends StatelessWidget {
  const _BoutonProfil({
    required this.profil,
    required this.choisi,
    required this.onPressed,
  });

  final ProfilAppareil profil;
  final bool choisi;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final icone = Icon(
      profil == ProfilAppareil.telephone
          ? Icons.smartphone
          : Icons.photo_camera_outlined,
    );
    final texte = Row(
      children: [
        icone,
        const SizedBox(width: espace12),
        Expanded(
          child: MotsEntiers(child: Text(choixProfil(context.textes, profil))),
        ),
        if (choisi) const Icon(Icons.check),
      ],
    );
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(64, 56)),
      alignment: AlignmentDirectional.centerStart,
    );
    return Semantics(
      selected: choisi,
      child: choisi
          ? FilledButton(style: style, onPressed: onPressed, child: texte)
          : OutlinedButton(style: style, onPressed: onPressed, child: texte),
    );
  }
}

/// Ouvre le choix du profil dans une feuille du bas ; renvoie le choix.
Future<ProfilAppareil?> demanderProfil(
  BuildContext context,
  ProfilAppareil? actuel,
) => showModalBottomSheet<ProfilAppareil>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(espace16, 0, espace16, espace16),
      child: ChoixProfil(
        actuel: actuel,
        onChoix: (p) => Navigator.of(context).pop(p),
      ),
    ),
  ),
);
