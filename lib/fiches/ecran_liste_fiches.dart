import 'package:flutter/material.dart';

import '../calcul/fiches.dart';
import '../calcul/identifiants.dart';
import '../commun/barre_outil.dart';
import '../commun/carte_fiche_sujet.dart';
import '../commun/largeur_page.dart';
import '../commun/message_reessayer.dart';
import '../langues/donnees_traduites.dart';
import '../langues/langues.dart';
import '../langues/textes_calcul.dart';
import '../theme/theme.dart';
import 'donnees_fiches.dart';
import 'ecran_fiche_sujet.dart';

/// Rubrique « Par sujet » : les 10 fiches, dans l'ordre des données.
class EcranListeFiches extends StatefulWidget {
  const EcranListeFiches({super.key, this.fiches, this.lire});

  /// Fiches à afficher (tests) ; sinon lues dans les assets.
  final List<FicheSujet>? fiches;

  /// Lecture des fiches (remplacée dans les tests) ; `chargerFiches` par
  /// défaut.
  final Future<List<FicheSujet>> Function()? lire;

  @override
  State<EcranListeFiches> createState() => _EcranListeFichesState();
}

class _EcranListeFichesState extends State<EcranListeFiches> {
  late Future<List<FicheSujet>> _lecture;

  Future<List<FicheSujet>> _lire() =>
      widget.lire?.call() ?? chargerFiches(context.textes.langue);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.fiches == null) _lecture = _lire();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final donnees = widget.fiches;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: hauteurBarre(context),
        backgroundColor: c.fond,
        foregroundColor: c.textePrincipal,
        title: TitreBarre(nomRubrique(context.textes, RubriqueId.parSujet)),
      ),
      body: SafeArea(
        child: donnees != null
            ? _Liste(donnees)
            : FutureBuilder<List<FicheSujet>>(
                future: _lecture,
                builder: (context, etat) => switch (etat) {
                  AsyncSnapshot(hasData: true, :final data?) => _Liste(data),
                  AsyncSnapshot(hasError: true) => MessageReessayer(
                    message: context.textes.fichesIllisibles,
                    onReessayer: () => setState(() {
                      _lecture = _lire();
                    }),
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
    padding: margesLecture(context, const EdgeInsets.all(espace16)),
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
    builder: (_) => DonneesTraduites(
      initiales: fiches,
      lire: chargerFiches,
      builder: (_, fiches) => EcranFicheSujet(
        fiche: fiches.firstWhere((f) => f.id == fiche.id),
        fiches: fiches,
      ),
    ),
  ),
);
