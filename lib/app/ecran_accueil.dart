import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../calcul/identifiants.dart';
import '../commun/barre_outil.dart';
import '../commun/carte_outil.dart';
import '../commun/logo_phanelie.dart';
import '../commun/mots_entiers.dart';
import '../commun/plateforme.dart';
import '../fiches/ecran_liste_fiches.dart';
import '../langues/etat_langue.dart';
import '../langues/langues.dart';
import '../langues/textes_calcul.dart';
import '../outils/parcours/carte_reprendre_parcours.dart';
import '../theme/theme.dart';
import 'demo_composants.dart';
import 'ecran_a_propos.dart';
import 'mention_a_relire.dart';
import 'navigation.dart';
import 'textes_accueil.dart';

/// Icône au trait de chaque outil.
IconData iconeOutil(OutilId id) => switch (id) {
  OutilId.exposition => Icons.exposure,
  OutilId.profondeurChamp => Icons.blur_on,
  OutilId.capteurs => Icons.crop_free,
  OutilId.balanceBlancs => Icons.wb_auto_outlined,
  OutilId.raw => Icons.grain,
  OutilId.heureDoree => Icons.wb_twilight,
  OutilId.composition => Icons.grid_on,
  OutilId.collimateurs => Icons.filter_center_focus,
  OutilId.mesureLumiere => Icons.tonality,
  OutilId.priseDeVue => Icons.photo_camera_outlined,
  OutilId.compressionJpeg => Icons.compress,
  OutilId.developpement => Icons.tune,
  OutilId.retouche => Icons.auto_fix_high,
};

/// Accueil : la carte du parcours, puis les rubriques dans l'ordre de la
/// liste unique des outils, et la rubrique « Par sujet ».
class EcranAccueil extends StatelessWidget {
  const EcranAccueil({super.key, this.web = surLeWeb});

  /// Version web : la carte de la Prise de vue est inactive.
  final bool web;

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: hauteurBarre(context),
        // Le titre donne déjà le nom : l'icône est décorative.
        leading: const ExcludeSemantics(
          child: Padding(
            padding: EdgeInsets.all(espace8),
            child: Center(child: LogoPhanelie(hauteur: 32, iconeSeule: true)),
          ),
        ),
        title: const TitreBarre(nomAppli),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: context.textes.aProposTitre,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const EcranAPropos()),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, contraintes) {
            // Deux colonnes de cartes sur un écran large.
            final colonnes = contraintes.maxWidth >= 720 ? 2 : 1;
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                espace16,
                espace16,
                espace16,
                espace32,
              ),
              children: [
                MotsEntiers(
                  child: Text(context.textes.accroche, style: s.sousTitre),
                ),
                const SizedBox(height: espace4),
                Text(context.textes.presentationCourte, style: s.corps),
                const SizedBox(height: espace16),
                if (context.textes.etat == EtatLangue.aRelire)
                  MentionARelire(
                    ecran: context.textes.accueilNom,
                    fermable: true,
                  ),
                const CarteReprendreParcours(),
                for (final r in RubriqueId.values) ...[
                  _TitreRubrique(nomRubrique(context.textes, r)),
                  _Grille(
                    colonnes: colonnes,
                    cartes: [
                      if (r == RubriqueId.parSujet)
                        CarteOutil(
                          icone: Icons.menu_book_outlined,
                          titre: context.textes.fichesTitre,
                          description: context.textes.fichesDescription,
                          onOuvrir: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const EcranListeFiches(),
                            ),
                          ),
                        ),
                      for (final o in outils.where((o) => o.rubrique == r))
                        CarteOutil(
                          icone: iconeOutil(o.id),
                          titre: nomOutil(context.textes, o.id),
                          description: descriptionOutil(context.textes, o.id),
                          bientot: !outilDisponible(o.id, web: web),
                          reserveAndroid: outilReserveAndroid(o.id, web: web),
                          onOuvrir: () => ouvrirOutil(context, o.id),
                        ),
                    ],
                  ),
                ],
                if (kDebugMode) ...[
                  const SizedBox(height: espace24),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const DemoComposants(),
                      ),
                    ),
                    child: const Text('Composants (debug)'),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TitreRubrique extends StatelessWidget {
  const _TitreRubrique(this.titre);

  final String titre;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: espace24, bottom: espace8),
    child: Semantics(
      header: true,
      child: MotsEntiers(child: Text(titre, style: context.styles.sousTitre)),
    ),
  );
}

/// Cartes en [colonnes] colonnes, de même hauteur sur une ligne.
class _Grille extends StatelessWidget {
  const _Grille({required this.colonnes, required this.cartes});

  final int colonnes;
  final List<Widget> cartes;

  @override
  Widget build(BuildContext context) {
    if (colonnes == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: cartes,
      );
    }
    return Column(
      children: [
        for (var i = 0; i < cartes.length; i += colonnes)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var k = i; k < i + colonnes; k++)
                  Expanded(
                    child: k < cartes.length
                        ? cartes[k]
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
