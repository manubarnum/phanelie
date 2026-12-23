// Service de géocodage de la Géoplateforme (IGN) : ce que partagent les deux
// versions de la recherche de commune (Android et web).

/// Service de géocodage de la Géoplateforme (IGN), gratuit et sans clé.
final Uri adresseGeoplateforme = Uri.parse(
  'https://data.geopf.fr/geocodage/search',
);

/// Délai d'attente d'une requête réseau.
const Duration delaiReseau = Duration(seconds: 15);
