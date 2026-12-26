import 'package:flutter/material.dart';

import '../../calcul/parcours.dart';
import '../../commun/mots_entiers.dart';
import '../../langues/langues.dart';
import '../../theme/theme.dart';
import 'depot_progression.dart';
import 'donnees_parcours.dart';
import 'ecran_parcours.dart';
import 'textes_parcours.dart';

/// Carte « Premiers pas » : étape en cours, niveau et barre de progression ;
/// ouvre le parcours.
class CarteReprendreParcours extends StatefulWidget {
  const CarteReprendreParcours({super.key, this.donnees, this.depot});

  /// Étapes et fiches ; lues dans les assets si absentes.
  final DonneesParcours? donnees;

  final DepotProgression? depot;

  @override
  State<CarteReprendreParcours> createState() => _CarteReprendreParcoursState();
}

class _CarteReprendreParcoursState extends State<CarteReprendreParcours> {
  late Future<List<EtapeParcours>> _etapes;

  DepotProgression get _depot => widget.depot ?? DepotProgression.instance;

  @override
  void initState() {
    super.initState();
    _depot.charger();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _etapes = widget.donnees != null
        ? Future.value(widget.donnees!.etapes)
        : chargerEtapes(context.textes.langue);
  }

  void _ouvrir() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          EcranParcours(donnees: widget.donnees, depot: widget.depot),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    final t = context.textes;
    return FutureBuilder<List<EtapeParcours>>(
      future: _etapes,
      initialData: widget.donnees?.etapes,
      builder: (context, instantane) {
        final etapes = instantane.data;
        return ValueListenableBuilder<ProgressionParcours>(
          valueListenable: _depot.progression,
          builder: (context, p, _) {
            final String titre, detail;
            double? valeur;
            if (etapes == null || p.profil == null) {
              titre = context.textes.parcTitre;
              detail = t.parcCarteIntro;
            } else {
              final faites = p.nombreFaites(etapes);
              valeur = faites / etapes.length;
              final suivante = p.etapeSuivante(etapes);
              titre = suivante == null ? t.parcCarteTermine : t.parcReprendre;
              detail = suivante == null
                  ? avancement(context.textes, faites, etapes.length)
                  : t.parcCarteEtape(
                      etape: repereEtape(context.textes, suivante),
                      titre: etapes.firstWhere((e) => e.id == suivante).titre,
                      niveau: titreNiveau(context.textes, niveauDe(suivante)),
                    );
            }
            return Card(
              clipBehavior: Clip.antiAlias,
              // Annoncée comme un bouton par TalkBack.
              child: Semantics(
                button: true,
                child: InkWell(
                  onTap: _ouvrir,
                  child: Padding(
                    padding: const EdgeInsets.all(espace16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        MotsEntiers(child: Text(titre, style: s.sousTitre)),
                        const SizedBox(height: espace4),
                        MotsEntiers(child: Text(detail, style: s.corps)),
                        if (valeur != null) ...[
                          const SizedBox(height: espace12),
                          LinearProgressIndicator(
                            value: valeur,
                            semanticsLabel: t.parcProgression,
                            semanticsValue: t.pourcentage(
                              valeur: '${(valeur * 100).round()}',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
