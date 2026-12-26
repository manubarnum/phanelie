import 'package:flutter/material.dart';

import '../../calcul/identifiants.dart';
import '../../calcul/prise_de_vue.dart' show OrigineReglages;
import '../../commun/barre_outil.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
import '../../theme/theme.dart';

/// Remplace l'outil Prise de vue dans un navigateur. L'appli web n'y mène par
/// aucun lien (voir `outilReserveAndroid`) : cet écran permet surtout de
/// compiler sans l'appareil photo ni ML Kit.
///
/// Même constructeur que la version Android, services de test mis à part.
class EcranPriseDeVue extends StatelessWidget {
  const EcranPriseDeVue({
    super.key,
    this.origine,
    this.ouverture,
    this.vitesse,
    this.ecartEnTiers = 0,
    this.filtreNd = 0,
  });

  final OrigineReglages? origine;
  final int? ouverture;
  final int? vitesse;
  final int ecartEnTiers;
  final int filtreNd;

  static const message = 'Disponible dans l’appli Android';

  @override
  Widget build(BuildContext context) {
    final nom = nomOutil(context.textes, OutilId.priseDeVue);
    return Scaffold(
      appBar: AppBar(toolbarHeight: hauteurBarre(context), title: Text(nom)),
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(espace16),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: context.styles.corps,
            ),
          ),
        ),
      ),
    );
  }
}
