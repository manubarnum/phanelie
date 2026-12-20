import 'package:flutter/material.dart';

import '../../app/navigation.dart';
import '../../calcul/identifiants.dart';
import '../../commun/avant_apres.dart';
import '../../commun/barre_outil.dart';
import '../../theme/theme.dart';
import 'jeu_regard.dart';
import 'recadreur.dart';
import 'scenes_composition.dart';
import 'textes_composition.dart';

/// Outil 7, Cadrage et composition : une page qui défile, en quatre
/// sections, avec le recadreur, deux avant / après et le jeu
/// « Où regarde-t-on ? ».
class EcranComposition extends StatefulWidget {
  const EcranComposition({super.key});

  @override
  State<EcranComposition> createState() => _EcranCompositionState();
}

class _EcranCompositionState extends State<EcranComposition> {
  /// Change à chaque réinitialisation, pour reconstruire les interactions.
  int _generation = 0;

  @override
  Widget build(BuildContext context) {
    final nom = outils.firstWhere((o) => o.id == OutilId.composition).nom;
    return Scaffold(
      appBar: barreOutil(
        context,
        titre: nom,
        aideReinitialiser: 'Réinitialiser le recadreur et le jeu',
        onReinitialiser: () => setState(() => _generation++),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          key: ValueKey(_generation),
          padding: const EdgeInsets.all(espace16),
          children: [
            const _Titre(titrePointInteret),
            for (final p in textesPointInteret) _Paragraphe(p),
            const AvantApres(
              description:
                  'le même personnage devant un fond chargé, avec un poteau '
                  'derrière la tête, puis devant un fond uni.',
              avant: CustomPaint(painter: PeintrePortraitFond(charge: true)),
              apres: CustomPaint(painter: PeintrePortraitFond(charge: false)),
            ),
            const _Titre(titrePlacer),
            for (final p in textesPlacer) _Paragraphe(p),
            const AvantApres(
              description:
                  'un arbre au centre et l’horizon au milieu, puis l’arbre '
                  'sur un point fort et l’horizon sur la ligne du bas.',
              avant: CustomPaint(painter: PeintreArbre()),
              apres: CustomPaint(
                painter: PeintreArbre(horizon: 2000 * 2 / 3, arbreX: 1000),
              ),
            ),
            const SizedBox(height: espace16),
            Text(consigneRecadreur, style: context.styles.corps),
            const SizedBox(height: espace8),
            const Recadreur(
              scene: sceneRecadreur,
              peintre: PeintreArbre(),
              description: descriptionArbre,
            ),
            const _Titre(titreMettreEnValeur),
            for (final p in textesMettreEnValeur) _Paragraphe(p),
            Wrap(
              spacing: espace8,
              children: [
                for (final o in const [
                  OutilId.profondeurChamp,
                  OutilId.heureDoree,
                  OutilId.capteurs,
                ])
                  _LienOutil(o),
              ],
            ),
            const SizedBox(height: espace16),
            const JeuRegard(
              scene: sceneJeu,
              peintre: PeintreRue(),
              description: descriptionParapluie,
            ),
            const _Titre(titrePieges),
            for (final p in textesPieges)
              Padding(
                padding: const EdgeInsets.only(bottom: espace8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(
                      child: Text('–  ', style: context.styles.corps),
                    ),
                    Expanded(child: Text(p, style: context.styles.corps)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Titre extends StatelessWidget {
  const _Titre(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: espace24, bottom: espace8),
    child: Semantics(
      header: true,
      child: Text(texte, style: context.styles.sousTitre),
    ),
  );
}

class _Paragraphe extends StatelessWidget {
  const _Paragraphe(this.p);

  final Paragraphe p;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: espace12),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '${p.titre}. ',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          TextSpan(text: p.texte),
        ],
      ),
      style: context.styles.corps,
    ),
  );
}

class _LienOutil extends StatelessWidget {
  const _LienOutil(this.outil);

  final OutilId outil;

  @override
  Widget build(BuildContext context) {
    final nom = outils.firstWhere((o) => o.id == outil).nom;
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(zoneTactileMin, zoneTactileMin),
      ),
      onPressed: () => ouvrirOutil(context, outil),
      icon: const Icon(Icons.arrow_forward),
      label: Text(nom),
    );
  }
}
