import 'package:flutter/material.dart';

import '../calcul/fiches.dart';
import '../calcul/identifiants.dart';
import '../commun/barre_outil.dart';
import '../commun/carte_fiche_sujet.dart';
import '../theme/theme.dart';
import 'donnees_fiches.dart';
import 'ecran_fiche_sujet.dart';

/// Rubrique « Par sujet » : les 9 fiches, dans l'ordre des données.
class EcranListeFiches extends StatelessWidget {
  const EcranListeFiches({super.key, this.fiches});

  /// Fiches à afficher (tests) ; sinon lues dans les assets.
  final List<FicheSujet>? fiches;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final donnees = fiches;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: hauteurBarre(context),
        backgroundColor: c.fond,
        foregroundColor: c.textePrincipal,
        title: Text(
          nomRubrique(RubriqueId.parSujet),
          style: context.styles.titreEcran,
        ),
      ),
      body: SafeArea(
        child: donnees != null
            ? _Liste(donnees)
            : FutureBuilder<List<FicheSujet>>(
                future: chargerFiches(),
                builder: (context, etat) => switch (etat) {
                  AsyncSnapshot(hasData: true, :final data?) => _Liste(data),
                  AsyncSnapshot(hasError: true) => Center(
                    child: Text(
                      'Les fiches n’ont pas pu être lues.',
                      style: context.styles.corps,
                    ),
                  ),
                  _ => const Center(child: CircularProgressIndicator()),
                },
              ),
      ),
    );
  }
}

class _Liste extends StatelessWidget {
  const _Liste(this.fiches);

  final List<FicheSujet> fiches;

  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: const EdgeInsets.all(espace16),
    itemCount: fiches.length,
    separatorBuilder: (_, _) => const SizedBox(height: espace12),
    itemBuilder: (context, i) => CarteFicheSujet(
      fiche: fiches[i],
      onEssayer: () => ouvrirFiche(context, fiches[i], fiches),
    ),
  );
}

/// Ouvre la fiche [fiche] ; [fiches] sert aux liens entre fiches.
Future<void> ouvrirFiche(
  BuildContext context,
  FicheSujet fiche,
  List<FicheSujet> fiches,
) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => EcranFicheSujet(fiche: fiche, fiches: fiches),
  ),
);
