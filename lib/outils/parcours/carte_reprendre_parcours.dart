import 'package:flutter/material.dart';

import '../../calcul/parcours.dart';
import '../../commun/format_nombres.dart';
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
  late final Future<List<EtapeParcours>> _etapes = widget.donnees != null
      ? Future.value(widget.donnees!.etapes)
      : chargerEtapes();

  DepotProgression get _depot => widget.depot ?? DepotProgression.instance;

  @override
  void initState() {
    super.initState();
    _depot.charger();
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
              titre = titreParcours;
              detail = 'Apprendre pas à pas, en douze étapes.';
            } else {
              final faites = p.nombreFaites(etapes);
              valeur = faites / etapes.length;
              final suivante = p.etapeSuivante(etapes);
              titre = suivante == null
                  ? '$titreParcours$espaceInsecable: $titreBilan'
                  : 'Reprendre le parcours';
              detail = suivante == null
                  ? avancement(faites, etapes.length)
                  : '${repereEtape(suivante)}$espaceInsecable: '
                        '${etapes.firstWhere((e) => e.id == suivante).titre}'
                        ' · ${titreNiveau(niveauDe(suivante))}';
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
                        Text(titre, style: s.sousTitre),
                        const SizedBox(height: espace4),
                        Text(detail, style: s.corps),
                        if (valeur != null) ...[
                          const SizedBox(height: espace12),
                          LinearProgressIndicator(
                            value: valeur,
                            semanticsLabel: 'Progression du parcours',
                            semanticsValue:
                                '${(valeur * 100).round()}$espaceInsecable%',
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
