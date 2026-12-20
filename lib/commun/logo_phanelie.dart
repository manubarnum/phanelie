import 'package:flutter/material.dart';

/// Logo complet (bac de révélateur et nom), repris du site de présentation.
const String cheminLogoPhanelie = 'assets/images/logo/phanelie-logo.png';

/// Icône seule (bac de révélateur), sans le nom.
const String cheminIconePhanelie = 'assets/images/logo/phanelie-icone.png';

/// Logo de Phanélie, lu par TalkBack comme le nom de l'appli.
///
/// Sa largeur se réduit si l'écran est trop étroit.
class LogoPhanelie extends StatelessWidget {
  const LogoPhanelie({super.key, this.hauteur = 64, this.iconeSeule = false});

  final double hauteur;

  /// Affiche seulement le bac, par exemple dans une barre d'application.
  final bool iconeSeule;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Phanélie',
      image: true,
      child: ExcludeSemantics(
        child: Image.asset(
          iconeSeule ? cheminIconePhanelie : cheminLogoPhanelie,
          height: hauteur,
          fit: BoxFit.contain,
          alignment: AlignmentDirectional.centerStart,
          // Tant que l'image n'est pas décodée, la place reste réservée.
          frameBuilder: (context, child, frame, synchrone) =>
              SizedBox(height: hauteur, child: child),
        ),
      ),
    );
  }
}
