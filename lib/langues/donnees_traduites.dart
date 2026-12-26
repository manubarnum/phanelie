import 'package:flutter/material.dart';

import '../commun/format_nombres.dart';
import 'langues.dart';

/// Écran ouvert avec des données déjà lues (fiches, étapes du parcours) : si
/// la langue change pendant qu'il est ouvert, elles sont relues dans la
/// nouvelle, sans refermer l'écran ni perdre son état.
class DonneesTraduites<T> extends StatefulWidget {
  const DonneesTraduites({
    super.key,
    required this.initiales,
    required this.lire,
    required this.builder,
  });

  final T initiales;
  final Future<T> Function(Langue langue) lire;
  final Widget Function(BuildContext context, T donnees) builder;

  @override
  State<DonneesTraduites<T>> createState() => _DonneesTraduitesState<T>();
}

class _DonneesTraduitesState<T> extends State<DonneesTraduites<T>> {
  late T _donnees = widget.initiales;
  Langue? _langue;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final langue = context.textes.langue;
    final ancienne = _langue;
    _langue = langue;
    if (ancienne != null && ancienne != langue) _relire(langue);
  }

  Future<void> _relire(Langue langue) async {
    try {
      final donnees = await widget.lire(langue);
      if (mounted && _langue == langue) setState(() => _donnees = donnees);
    } catch (e) {
      // Fichier illisible : l'écran garde les textes qu'il a.
      debugPrint('Données en ${langue.name} : $e');
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _donnees);
}
