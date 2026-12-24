import 'package:flutter/material.dart';

/// Choix du mode d'un outil, en segments.
///
/// Les noms restent sur une ligne : si le texte est très agrandi, ils
/// rétrécissent plutôt que de se couper au milieu d'un mot.
class OngletsModes<T> extends StatelessWidget {
  const OngletsModes({
    super.key,
    required this.modes,
    required this.nom,
    required this.choisi,
    required this.onChoix,
  });

  final List<T> modes;
  final String Function(T mode) nom;
  final T choisi;
  final ValueChanged<T> onChoix;

  @override
  Widget build(BuildContext context) => SegmentedButton<T>(
    segments: [
      for (final mode in modes)
        ButtonSegment(
          value: mode,
          label: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(nom(mode), softWrap: false),
          ),
        ),
    ],
    selected: {choisi},
    showSelectedIcon: false,
    onSelectionChanged: (choix) => onChoix(choix.first),
  );
}
