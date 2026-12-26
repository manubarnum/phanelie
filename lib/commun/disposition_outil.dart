import 'package:flutter/material.dart';

import '../app/signalement.dart';
import '../theme/theme.dart';

/// Largeur à partir de laquelle un écran paysage passe en deux colonnes.
const double largeurDeuxColonnes = 600;

/// Hauteur disponible en dessous de laquelle [DispositionOutil.fixe] défile
/// avec le reste : il ne resterait presque rien pour les réglages.
const double hauteurMinFixe = 360;

/// Part de la hauteur disponible laissée au plus à [DispositionOutil.fixe].
const double partMaxFixe = 0.55;

/// Corps d'un écran d'outil : une colonne qui défile sur téléphone en
/// portrait, sous l'image [fixe] s'il y en a une ; deux colonnes défilant
/// chacune de leur côté quand l'écran est large (≥ 600 dp) et en paysage.
/// [gauche] reçoit d'ordinaire la jauge ou l'image, [droite] les réglages.
/// « Signaler une erreur de traduction » suit [droite], dans une traduction.
class DispositionOutil extends StatelessWidget {
  const DispositionOutil({
    super.key,
    required this.gauche,
    required this.droite,
    this.fixe,
    this.placeFixe = 0,
    this.page,
  }) : assert(placeFixe >= 0);

  final List<Widget> gauche;
  final List<Widget> droite;

  /// Image à garder sous les yeux pendant les réglages. Sur une colonne,
  /// elle reste en haut, sur [partMaxFixe] de la hauteur au plus : elle doit
  /// pouvoir rétrécir (image dans un `Flexible`, colonne en
  /// `MainAxisSize.min`). [gauche] puis [droite] défilent dessous. Sur deux
  /// colonnes, ou si la hauteur manque ([hauteurMinFixe]), elle défile avec
  /// les autres, à la place [placeFixe] de [gauche].
  final Widget? fixe;

  /// Place de [fixe] dans [gauche] quand elle défile avec eux (0 : en tête).
  final int placeFixe;

  /// Page affichée, pour un outil en plusieurs pages : en changer ramène les
  /// listes en haut, sans reconstruire [fixe].
  final Object? page;

  static const _margesLien = EdgeInsets.fromLTRB(
    espace16,
    espace24,
    espace16,
    0,
  );
  static const _marges = EdgeInsets.only(top: espace16, bottom: espace24);

  @override
  Widget build(BuildContext context) {
    final cle = page == null ? null : ValueKey(page);
    final image = fixe;
    final droite = [
      ...this.droite,
      if (LienSignalement.utile(context))
        const LienSignalement(marges: _margesLien),
    ];
    final gaucheComplete = [
      ...gauche.take(placeFixe),
      ?image,
      ...gauche.skip(placeFixe),
    ];
    return LayoutBuilder(
      builder: (context, contraintes) {
        final deuxColonnes =
            contraintes.maxWidth >= largeurDeuxColonnes &&
            contraintes.maxWidth > contraintes.maxHeight;
        if (!deuxColonnes) {
          if (image == null || contraintes.maxHeight < hauteurMinFixe) {
            return ListView(
              key: cle,
              padding: _marges,
              children: [...gaucheComplete, ...droite],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: contraintes.maxHeight * partMaxFixe,
                ),
                child: Padding(
                  padding: const EdgeInsets.only(top: espace16),
                  child: image,
                ),
              ),
              Expanded(
                child: ListView(
                  key: cle,
                  padding: const EdgeInsets.only(
                    top: espace8,
                    bottom: espace24,
                  ),
                  children: [...gauche, ...droite],
                ),
              ),
            ],
          );
        }
        return SafeArea(
          top: false,
          bottom: false,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ListView(
                  key: cle,
                  padding: _marges,
                  children: gaucheComplete,
                ),
              ),
              Expanded(
                child: ListView(key: cle, padding: _marges, children: droite),
              ),
            ],
          ),
        );
      },
    );
  }
}
