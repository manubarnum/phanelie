import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Largeur à partir de laquelle un écran paysage passe en deux colonnes.
const double largeurDeuxColonnes = 600;

/// Corps d'un écran d'outil : une colonne qui défile sur téléphone en
/// portrait ; deux colonnes défilant chacune de leur côté quand l'écran est
/// large (≥ 600 dp) et en paysage. [gauche] reçoit d'ordinaire la jauge ou
/// l'image, [droite] les réglages.
class DispositionOutil extends StatelessWidget {
  const DispositionOutil({
    super.key,
    required this.gauche,
    required this.droite,
  });

  final List<Widget> gauche;
  final List<Widget> droite;

  static const _marges = EdgeInsets.only(top: espace16, bottom: espace24);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, contraintes) {
        final deuxColonnes =
            contraintes.maxWidth >= largeurDeuxColonnes &&
            contraintes.maxWidth > contraintes.maxHeight;
        if (!deuxColonnes) {
          return ListView(padding: _marges, children: [...gauche, ...droite]);
        }
        return SafeArea(
          top: false,
          bottom: false,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ListView(padding: _marges, children: gauche),
              ),
              Expanded(
                child: ListView(padding: _marges, children: droite),
              ),
            ],
          ),
        );
      },
    );
  }
}
