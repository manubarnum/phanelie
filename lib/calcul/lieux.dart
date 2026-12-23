// Lieux de l'outil Heure dorée : lecture des réponses du service de
// géocodage de la Géoplateforme (IGN) et des lieux enregistrés. Dart pur ;
// les requêtes réseau sont faites par l'outil.

import 'dart:convert';

import 'soleil.dart';

/// Communes d'une réponse de `geocodage/search` (`type=municipality`).
/// Le département vient du contexte « 76, Seine-Maritime, Normandie ».
/// Une entrée incomplète ou de type inattendu est ignorée ; lève une
/// [FormatException] si [corps] n'est pas du JSON.
List<Lieu> lieuxDepuisGeoplateforme(String corps) {
  final json = jsonDecode(corps);
  if (json is! Map || json['features'] is! List) return const [];
  final lieux = <Lieu>[];
  for (final f in json['features'] as List) {
    if (f is! Map) continue;
    final proprietes = f['properties'];
    final geometrie = f['geometry'];
    if (proprietes is! Map || geometrie is! Map) continue;
    final coordonnees = geometrie['coordinates'];
    final nom = proprietes['name'] ?? proprietes['label'];
    if (coordonnees is! List ||
        coordonnees.length < 2 ||
        coordonnees[0] is! num ||
        coordonnees[1] is! num ||
        nom is! String) {
      continue;
    }
    // GeoJSON : longitude puis latitude.
    final longitude = (coordonnees[0] as num).toDouble();
    final latitude = (coordonnees[1] as num).toDouble();
    if (latitude.abs() > 90 || longitude.abs() > 180) continue;
    final contexte = proprietes['context'];
    final parties = contexte is String
        ? contexte.split(',').map((p) => p.trim()).toList()
        : const <String>[];
    final codePostal = proprietes['postcode'];
    lieux.add(
      Lieu(
        nom,
        latitude,
        longitude,
        codePostal: codePostal is String ? codePostal : null,
        departement: parties.length >= 2 && parties[1].isNotEmpty
            ? parties[1]
            : null,
      ),
    );
  }
  return lieux;
}

/// Liste de lieux enregistrée dans les préférences ; vide si elle est
/// absente ou illisible. Les entrées illisibles sont ignorées.
List<Lieu> lieuxDepuisJson(String? texte) {
  if (texte == null) return const [];
  final Object? json;
  try {
    json = jsonDecode(texte);
  } on FormatException {
    return const [];
  }
  if (json is! List) return const [];
  final lieux = <Lieu>[];
  for (final element in json) {
    if (element is! Map<String, dynamic>) continue;
    try {
      lieux.add(Lieu.depuisJson(element));
    } on FormatException {
      continue;
    }
  }
  return lieux;
}

/// Texte JSON d'une liste de lieux, relu par [lieuxDepuisJson].
String lieuxVersJson(List<Lieu> lieux) =>
    jsonEncode([for (final lieu in lieux) lieu.versJson()]);

/// Issue d'une recherche de commune.
enum EtatRecherche { trouve, horsLigne, erreur }

/// Résultat d'une recherche de commune : [lieux] vide hors de [trouve].
typedef ResultatRecherche = ({EtatRecherche etat, List<Lieu> lieux});

/// Issue d'une demande de position du téléphone.
enum EtatPosition {
  obtenue,

  /// Permission refusée : elle peut être redemandée.
  refusee,

  /// Permission refusée définitivement : seuls les réglages d'Android
  /// (ou du navigateur) peuvent la rendre.
  refuseeDefinitivement,

  /// Localisation désactivée sur le téléphone.
  desactivee,

  /// Aucune position obtenue à temps.
  indisponible,
}

/// Résultat d'une demande de position : [lieu] seulement si [obtenue].
typedef ResultatPosition = ({EtatPosition etat, Lieu? lieu});
