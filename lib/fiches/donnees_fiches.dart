import 'package:flutter/services.dart';

import '../calcul/fiches.dart';
import '../commun/lecture_memorisee.dart';

/// Message quand les fiches n'ont pas pu être lues.
const String fichesIllisibles = 'Les fiches n’ont pas pu être lues.';

/// Chemin des données des fiches « Par sujet ».
const String cheminFichesSujets = 'assets/donnees/fiches_sujets.json';

// `cache: false` : le cache de `rootBundle` garderait une lecture en échec,
// et « Réessayer » échouerait toujours. `LectureMemorisee` garde la bonne.
final _fiches = LectureMemorisee(
  () => rootBundle
      .loadString(cheminFichesSujets, cache: false)
      .then(fichesDepuisJson),
);

/// Les 9 fiches, lues une seule fois dans les assets (aucun réseau ; de
/// nouveau après un échec).
Future<List<FicheSujet>> chargerFiches() => _fiches();
