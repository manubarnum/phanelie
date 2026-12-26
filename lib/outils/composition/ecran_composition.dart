import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/navigation.dart';
import '../../app/signalement.dart';
import '../../calcul/identifiants.dart';
import '../../commun/avant_apres.dart';
import '../../commun/barre_outil.dart';
import '../../commun/largeur_page.dart';
import '../../commun/photo_illustration.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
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
  /// Change à chaque réinitialisation, pour recréer le recadreur et le jeu
  /// sans toucher à la position de la page.
  int _generation = 0;

  @override
  Widget build(BuildContext context) {
    final nom = nomOutil(context.textes, OutilId.composition);
    return Scaffold(
      appBar: barreOutil(
        context,
        titre: nom,
        aideReinitialiser: context.textes.compoReinitialiser,
        onReinitialiser: () => setState(() => _generation++),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: margesLecture(context, const EdgeInsets.all(espace16)),
          children: [
            _Titre(context.textes.compoTitreInteret),
            for (final p in textesPointInteret(context.textes)) _Paragraphe(p),
            _Titre(context.textes.compoTitrePlacer),
            for (final p in textesPlacer(context.textes)) _Paragraphe(p),
            _Comparaison(
              photo: sceneRecadreur.photo,
              description: context.textes.compoDescriptionIlot,
              avant: cadreIlotCentre,
              apres: cadreIlotTiers,
            ),
            const SizedBox(height: espace16),
            _Comparaison(
              photo: photoSymetrie,
              description: context.textes.compoDescriptionLac,
              avant: cadreSymetrieTiers,
              apres: cadreSymetrieCentre,
            ),
            const SizedBox(height: espace16),
            Text(
              context.textes.compoConsigneRecadreur,
              style: context.styles.corps,
            ),
            const SizedBox(height: espace8),
            Recadreur(
              key: ValueKey('recadreur$_generation'),
              scene: sceneRecadreur,
            ),
            _Titre(context.textes.compoTitreValeur),
            for (final p in textesMettreEnValeur(context.textes))
              _Paragraphe(p),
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
            JeuRegard(key: ValueKey('jeu$_generation'), manches: manchesJeu),
            _Titre(context.textes.compoTitrePieges),
            for (final p in textesPieges(context.textes))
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
            if (LienSignalement.utile(context)) const LienSignalement(),
          ],
        ),
      ),
    );
  }
}

/// Avant / après sur deux cadrages 3:2 d'une même photo, avec son crédit.
class _Comparaison extends StatelessWidget {
  const _Comparaison({
    required this.photo,
    required this.description,
    required this.avant,
    required this.apres,
  });

  final PhotoIllustration photo;
  final String description;
  final Rectangle<double> avant, apres;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AvantApres(
        description: description,
        avant: PhotoRecadree(photo, cadre: avant),
        apres: PhotoRecadree(photo, cadre: apres),
      ),
      const SizedBox(height: espace4),
      // Ce que montre la paire ; TalkBack le lit déjà sur l'image.
      ExcludeSemantics(
        child: Text(
          context.textes.avantApresLegende(description: description),
          style: context.styles.corps,
        ),
      ),
      const SizedBox(height: espace4),
      Text(photo.credit(context.textes), style: context.styles.legende),
    ],
  );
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
    final nom = nomOutil(context.textes, outil);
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
