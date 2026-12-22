import 'package:flutter/services.dart';

import '../calcul/fiches.dart';
import '../commun/lecture_memorisee.dart';

/// Message quand les fiches n'ont pas pu être lues.
const String fichesIllisibles = 'Les fiches n’ont pas pu être lues.';

/// Chemin des données des fiches « Par sujet ».
const String cheminFichesSujets = 'assets/donnees/fiches_sujets.json';

final _fiches = LectureMemorisee(
  () => rootBundle.loadString(cheminFichesSujets).then(fichesDepuisJson),
);

/// Les 9 fiches, lues une seule fois dans les assets (aucun réseau ; de
/// nouveau après un échec).
Future<List<FicheSujet>> chargerFiches() => _fiches();
