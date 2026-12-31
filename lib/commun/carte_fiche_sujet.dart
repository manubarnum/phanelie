import 'package:flutter/material.dart';

import '../calcul/fiches.dart';
import '../langues/langues.dart';
import '../theme/theme.dart';
import 'mots_entiers.dart';

/// Carte d'une fiche « Par sujet » : titre, réglages clés en Mono
/// (« f/2.8 · 85 mm · 1/250 »), étiquette « Défi photo » s'il y en a un, et
/// bouton « Voir la fiche ». Toute la carte ouvre la fiche, comme les cartes
/// d'outils de l'accueil.
class CarteFicheSujet extends StatelessWidget {
  const CarteFicheSujet({
    super.key,
    required this.fiche,
    required this.onEssayer,
  });

  final FicheSujet fiche;

  /// Ouvre la fiche.
  final VoidCallback onEssayer;

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    final t = context.textes;
    final cles = reglagesCles(fiche, langue: t.langue);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEssayer,
        // Le bouton suffit à TalkBack et au clavier.
        excludeFromSemantics: true,
        canRequestFocus: false,
        child: Padding(
          padding: const EdgeInsets.all(espace16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: MotsEntiers(
                  child: Text(fiche.titre, style: s.sousTitre),
                ),
              ),
              if (cles.isNotEmpty) ...[
                const SizedBox(height: espace8),
                Semantics(
                  // Lu « f/2.8, 85 mm, 1/250 » plutôt que « point médian ».
                  container: true,
                  label: t.ficheReglagesCles(
                    reglages: cles.replaceAll(' · ', ', '),
                  ),
                  child: ExcludeSemantics(
                    child: Text(
                      cles,
                      style: s.corps.copyWith(
                        fontFamily: s.valeurReglage.fontFamily,
                        fontVariations: s.valeurReglage.fontVariations,
                      ),
                    ),
                  ),
                ),
              ],
              if (fiche.defi != null) ...[
                const SizedBox(height: espace8),
                const _EtiquetteDefi(),
              ],
              const SizedBox(height: espace12),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Semantics(
                  container: true,
                  label: t.ficheVoirNom(titre: fiche.titre),
                  excludeSemantics: true,
                  button: true,
                  onTap: onEssayer,
                  child: FilledButton(
                    onPressed: onEssayer,
                    child: Text(t.ficheVoir),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// « Défi photo » : la fiche a une scène à photographier.
class _EtiquetteDefi extends StatelessWidget {
  const _EtiquetteDefi();

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: espace8,
        vertical: espace4,
      ),
      decoration: BoxDecoration(
        border: Border.all(color: c.accentTexte, width: epaisseurTrait),
        borderRadius: BorderRadius.circular(rayonCarte),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.photo_camera_outlined, size: 18, color: c.accentTexte),
          const SizedBox(width: espace8),
          Flexible(
            child: MotsEntiers(
              child: Text(
                context.textes.sceneDefiPhoto,
                style: context.styles.legende.copyWith(color: c.accentTexte),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
