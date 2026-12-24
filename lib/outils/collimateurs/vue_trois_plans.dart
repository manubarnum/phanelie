import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Une scène en calques superposés, chacun avec son propre flou : la
/// profondeur de champ simulée, sans calcul d'image.
class VueTroisPlans extends StatelessWidget {
  const VueTroisPlans({super.key, required this.calques, required this.taches});

  /// Du plus proche au plus loin. Chaque calque remplit le cadre et son
  /// [fondPerdu] ; ses parties vides sont transparentes.
  final List<Widget> calques;

  /// Diamètre de la tache de flou de chaque calque, en part de la largeur du
  /// cadre (`tacheRelative`) ; 0 pour un calque net.
  final List<double> taches;

  /// Ce qu'un calque montre au-delà du cadre, de chaque côté, en part de la
  /// largeur du cadre : le flou y puise la suite de l'image. Sans lui, le
  /// tour de l'image laisserait voir la page (dans un navigateur, `TileMode`
  /// n'y change rien). Soit trois écarts types de la plus grande tache.
  static const double fondPerdu = 0.07;

  /// Écart type en dessous duquel le flou ne se verrait pas, en dp.
  static const double _ecartTypeMin = 0.1;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, contraintes) {
      final largeur = contraintes.maxWidth;
      final marge = -fondPerdu * largeur;
      // La pile coupe ce qui dépasse du cadre.
      return Stack(
        children: [
          for (var i = calques.length - 1; i >= 0; i--)
            Positioned(
              left: marge,
              top: marge,
              right: marge,
              bottom: marge,
              child: _flouter(calques[i], taches[i] * largeur),
            ),
        ],
      );
    },
  );

  /// Un disque uniforme de diamètre [tache] a pour écart type tache / 4.
  Widget _flouter(Widget calque, double tache) => ImageFiltered(
    enabled: tache / 4 >= _ecartTypeMin,
    imageFilter: ui.ImageFilter.blur(
      sigmaX: tache / 4,
      sigmaY: tache / 4,
      tileMode: TileMode.decal,
    ),
    child: calque,
  );
}
