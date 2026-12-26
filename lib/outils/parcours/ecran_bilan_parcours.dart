import 'package:flutter/material.dart';

import '../../calcul/parcours.dart';
import '../../commun/barre_outil.dart';
import '../../commun/largeur_page.dart';
import '../../commun/mots_entiers.dart';
import '../../fiches/ecran_liste_fiches.dart';
import '../../langues/langues.dart';
import '../../theme/theme.dart';
import 'depot_progression.dart';
import 'donnees_parcours.dart';
import 'ecran_parcours.dart';
import 'textes_parcours.dart';

/// Fin du parcours : ce qui a été fait (étapes, quiz, missions), puis les
/// fiches Par sujet restant à explorer.
class EcranBilanParcours extends StatelessWidget {
  const EcranBilanParcours({super.key, required this.donnees, this.depot});

  final DonneesParcours donnees;
  final DepotProgression? depot;

  DepotProgression get _depot => depot ?? DepotProgression.instance;

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    final etapes = donnees.etapes;
    final n = etapes.length;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: hauteurBarre(context),
        title: TitreBarre(context.textes.parcBilanTitre),
      ),
      body: ValueListenableBuilder<ProgressionParcours>(
        valueListenable: _depot.progression,
        builder: (context, p, _) => ListView(
          padding: margesLecture(context, const EdgeInsets.all(espace16)),
          children: [
            Semantics(
              header: true,
              child: MotsEntiers(
                child: Text(context.textes.parcBilanTitre, style: s.titreEcran),
              ),
            ),
            const SizedBox(height: espace8),
            Text(context.textes.parcBilanTexte, style: s.corps),
            const SizedBox(height: espace16),
            _Ligne(
              Icons.flag_outlined,
              context.textes.parcBilanEtapes(
                nombre: '${p.nombreFaites(etapes)}',
                total: '$n',
              ),
            ),
            _Ligne(
              Icons.quiz_outlined,
              context.textes.parcBilanQuiz(
                nombre: '${p.quizReussis.length}',
                total: '$n',
              ),
            ),
            _Ligne(
              Icons.photo_camera_outlined,
              context.textes.parcBilanMissions(
                nombre: '${p.missionsDeclarees.length}',
                total: '$n',
              ),
            ),
            const SizedBox(height: espace24),
            Semantics(
              header: true,
              child: MotsEntiers(
                child: Text(context.textes.parcAExplorer, style: s.sousTitre),
              ),
            ),
            for (final id in fichesAExplorer)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(zoneTactileMin, zoneTactileMin),
                  ),
                  onPressed: () =>
                      ouvrirFiche(context, donnees.fiche(id), donnees.fiches),
                  icon: const Icon(Icons.arrow_forward),
                  label: Text(
                    context.textes.parcFiche(titre: donnees.fiche(id).titre),
                  ),
                ),
              ),
            const SizedBox(height: espace24),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(zoneTactileMin, zoneTactileMin),
                ),
                onPressed: () async {
                  if (await confirmerRecommencer(context)) {
                    await _depot.modifier((p) => p.recommencer());
                    if (context.mounted) Navigator.of(context).pop();
                  }
                },
                icon: const Icon(Icons.restart_alt),
                label: Text(context.textes.parcRecommencer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Ligne extends StatelessWidget {
  const _Ligne(this.icone, this.texte);

  final IconData icone;
  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: espace8),
    child: Row(
      children: [
        ExcludeSemantics(child: Icon(icone, color: context.couleurs.accent)),
        const SizedBox(width: espace12),
        Expanded(child: Text(texte, style: context.styles.corps)),
      ],
    ),
  );
}
