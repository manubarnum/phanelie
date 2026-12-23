import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Largeur maximale de l'appli dans un navigateur, en dp.
const double largeurMaxAppli = 1200;

/// Largeur maximale du texte d'une page de lecture : au-delà, les lignes
/// deviennent trop longues pour être suivies.
const double largeurMaxLecture = 720;

/// Marges d'une page de lecture : [base] sur un téléphone ; sur un écran
/// large, le texte est centré et garde [largeurMaxLecture]. [interieur] :
/// marge que le contenu ajoute déjà de chaque côté.
///
/// Des marges plutôt qu'une page étroite : on peut faire défiler depuis toute
/// la largeur de l'écran.
EdgeInsets margesLecture(
  BuildContext context,
  EdgeInsets base, {
  double interieur = 0,
}) {
  final cote = (MediaQuery.sizeOf(context).width - largeurMaxLecture) / 2;
  final ajout = math.max(0.0, cote - base.left - interieur);
  return base.copyWith(left: base.left + ajout, right: base.right + ajout);
}

/// Centre l'appli dans une fenêtre plus large que [largeurMaxAppli]. Les
/// écrans lisent la largeur réduite dans [MediaQuery].
///
/// Même arbre quelle que soit la largeur : redimensionner la fenêtre ne doit
/// pas recréer les écrans ouverts.
class CadreGrandEcran extends StatelessWidget {
  const CadreGrandEcran({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final largeur = math.min(media.size.width, largeurMaxAppli);
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Center(
        child: SizedBox(
          width: largeur,
          height: double.infinity,
          child: MediaQuery(
            data: media.copyWith(size: Size(largeur, media.size.height)),
            child: child,
          ),
        ),
      ),
    );
  }
}
