import 'package:flutter/services.dart';

import '../../calcul/fiches.dart';
import '../../calcul/identifiants.dart';
import '../../calcul/parcours.dart';
import '../../fiches/donnees_fiches.dart';

/// Emplacement des données du parcours dans les assets.
const String cheminParcours = 'assets/donnees/parcours.json';

Future<List<EtapeParcours>>? _cache;

/// Les 12 étapes du parcours, lues une seule fois.
Future<List<EtapeParcours>> chargerEtapes() =>
    _cache ??= rootBundle.loadString(cheminParcours).then(etapesDepuisJson);

/// Ce dont les écrans du parcours ont besoin : les étapes et les fiches
/// (pour leurs titres et pour les ouvrir).
class DonneesParcours {
  const DonneesParcours({required this.etapes, required this.fiches});

  final List<EtapeParcours> etapes;
  final List<FicheSujet> fiches;

  FicheSujet fiche(FicheSujetId id) => fiches.firstWhere((f) => f.id == id);
}

Future<DonneesParcours> chargerDonneesParcours() async => DonneesParcours(
  etapes: await chargerEtapes(),
  fiches: await chargerFiches(),
);
