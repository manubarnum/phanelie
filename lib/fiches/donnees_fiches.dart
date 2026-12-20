import 'package:flutter/services.dart';

import '../calcul/fiches.dart';

/// Chemin des données des fiches « Par sujet ».
const String cheminFichesSujets = 'assets/donnees/fiches_sujets.json';

Future<List<FicheSujet>>? _cache;

/// Les 9 fiches, lues une seule fois dans les assets (aucun réseau).
Future<List<FicheSujet>> chargerFiches() =>
    _cache ??= rootBundle.loadString(cheminFichesSujets).then(fichesDepuisJson);
