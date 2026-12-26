import 'package:flutter/services.dart';

import '../../calcul/fiches.dart';
import '../../calcul/identifiants.dart';
import '../../calcul/parcours.dart';
import '../../commun/format_nombres.dart';
import '../../commun/lecture_memorisee.dart';
import '../../fiches/donnees_fiches.dart';

/// Emplacement des données du parcours dans les assets.
const String cheminParcours = 'assets/donnees/parcours.json';

// `cache: false` : le cache de `rootBundle` garderait une lecture en échec,
// et « Réessayer » échouerait toujours. `LectureMemorisee` garde la bonne.
final _etapes = LectureMemorisee(
  () => rootBundle
      .loadString(cheminParcours, cache: false)
      .then(etapesDepuisJson),
);

/// Les 12 étapes du parcours, lues une seule fois (de nouveau après un
/// échec).
Future<List<EtapeParcours>> chargerEtapes() => _etapes();

/// Ce dont les écrans du parcours ont besoin : les étapes et les fiches
/// (pour leurs titres et pour les ouvrir).
class DonneesParcours {
  const DonneesParcours({required this.etapes, required this.fiches});

  final List<EtapeParcours> etapes;
  final List<FicheSujet> fiches;

  FicheSujet fiche(FicheSujetId id) => fiches.firstWhere((f) => f.id == id);
}

Future<DonneesParcours> chargerDonneesParcours(Langue langue) async =>
    DonneesParcours(
      etapes: await chargerEtapes(),
      fiches: await chargerFiches(langue),
    );
