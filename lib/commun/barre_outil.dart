import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Barre d'un outil : retour, titre, bouton « Réinitialiser ».
///
/// Sa hauteur suit la taille de texte du système, pour que le titre ne soit
/// jamais coupé en hauteur.
PreferredSizeWidget barreOutil(
  BuildContext context, {
  required String titre,
  required String aideReinitialiser,
  required VoidCallback onReinitialiser,
}) {
  final c = context.couleurs;
  final style = context.styles.titreEcran;
  final hauteur = math.max(
    kToolbarHeight,
    MediaQuery.textScalerOf(context).scale(style.fontSize ?? 24) * 1.6,
  );
  return AppBar(
    toolbarHeight: hauteur,
    backgroundColor: c.fond,
    foregroundColor: c.textePrincipal,
    leading: IconButton(
      icon: const Icon(Icons.arrow_back),
      tooltip: 'Retour',
      onPressed: () => Navigator.of(context).maybePop(),
    ),
    title: Text(titre, style: style),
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
