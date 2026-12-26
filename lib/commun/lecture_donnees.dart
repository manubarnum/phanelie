import 'package:flutter/services.dart';

import 'format_nombres.dart';

/// Chemin d'un fichier de données, commun à toutes les langues.
String cheminDonnees(String nom) => 'assets/donnees/$nom.json';

/// Chemin des textes de ces données dans une [langue].
String cheminTextes(String nom, Langue langue) =>
    'assets/donnees/${nom}_${langue.name}.json';

/// Lit les données [nom] et leurs textes, puis les confie à [lecteur].
///
/// `cache: false` : le cache de `rootBundle` garderait une lecture en échec,
/// et « Réessayer » échouerait toujours.
Future<T> lireDonnees<T>(
  String nom,
  Langue langue,
  T Function(String structure, String textes, {Langue langue}) lecteur,
) async {
  final [structure, textes] = await Future.wait([
    rootBundle.loadString(cheminDonnees(nom), cache: false),
    rootBundle.loadString(cheminTextes(nom, langue), cache: false),
  ]);
  return lecteur(structure, textes, langue: langue);
}
