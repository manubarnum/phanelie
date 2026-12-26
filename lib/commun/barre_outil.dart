import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../langues/langues.dart';
import '../theme/theme.dart';

/// Hauteur d'une barre d'application dont le titre est en
/// `styles.titreEcran` : elle suit la taille de texte du système, pour que
/// le titre ne soit jamais coupé en hauteur.
double hauteurBarre(BuildContext context) => math.max(
  kToolbarHeight,
  MediaQuery.textScalerOf(context)
          .scale(context.styles.titreEcran.fontSize ?? 24) *
      1.6,
);

/// Barre d'un outil : retour, titre, bouton « Réinitialiser ». Sa hauteur
/// est [hauteurBarre]. Un titre trop long pour la largeur est réduit, jamais
/// coupé.
PreferredSizeWidget barreOutil(
  BuildContext context, {
  required String titre,
  required String aideReinitialiser,
  required VoidCallback onReinitialiser,
}) {
  final c = context.couleurs;
  final style = context.styles.titreEcran;
  return AppBar(
    toolbarHeight: hauteurBarre(context),
    backgroundColor: c.fond,
    foregroundColor: c.textePrincipal,
    leading: IconButton(
      icon: const Icon(Icons.arrow_back),
      tooltip: context.textes.retour,
      onPressed: () => Navigator.of(context).maybePop(),
    ),
    // « Du capteur à l'image (RAW) » demande 316 dp ; il en reste 224 sur un
    // écran de 360 dp.
    title: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(titre, style: style),
    ),
    actions: [
      IconButton(
        icon: const Icon(Icons.restart_alt),
        tooltip: aideReinitialiser,
        onPressed: onReinitialiser,
      ),
    ],
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(epaisseurTrait),
      child: Container(height: epaisseurTrait, color: c.trait),
    ),
  );
}
