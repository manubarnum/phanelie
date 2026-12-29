// Recherche de commune sous Android, avec `HttpClient`. La version web, de
// même API, est dans `recherche_communes_web.dart`.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../app/editeur.dart' show domaineWeb;
import '../../app/textes_accueil.dart' show versionAppli;
import '../../calcul/lieux.dart';
import '../../calcul/soleil.dart';
import 'geoplateforme.dart';

/// `User-Agent` des requêtes de l'appli.
const String userAgentPhanelie = 'Phanelie/$versionAppli ($domaineWeb)';

/// Une recherche en cours, lancée à la création.
class RechercheCommunes {
  RechercheCommunes(String texte) {
    resultat = rechercherCommunes(
      texte,
      client: _client,
    ).whenComplete(_client.close);
  }

  final HttpClient _client = HttpClient()..connectionTimeout = delaiReseau;

  /// N'échoue jamais : les erreurs sont des états du résultat.
  late final Future<ResultatRecherche> resultat;

  /// Coupe la requête.
  void annuler() => _client.close(force: true);
}

/// Recherche [texte] parmi les communes de la Géoplateforme, par [client]
/// (fermé par l'appelant). [adresse] remplace le service dans les tests.
Future<ResultatRecherche> rechercherCommunes(
  String texte, {
  required HttpClient client,
  Uri? adresse,
}) async {
  const rien = <Lieu>[];
  final uri = (adresse ?? adresseGeoplateforme).replace(
    queryParameters: {'q': texte, 'type': 'municipality', 'limit': '10'},
  );
  try {
    final requete = await client.getUrl(uri).timeout(delaiReseau);
    requete.headers
      ..set(HttpHeaders.userAgentHeader, userAgentPhanelie)
      ..set(HttpHeaders.acceptHeader, 'application/json');
    final reponse = await requete.close().timeout(delaiReseau);
    final corps = await reponse
        .transform(utf8.decoder)
        .join()
        .timeout(delaiReseau);
    if (reponse.statusCode != HttpStatus.ok) {
      return (etat: EtatRecherche.erreur, lieux: rien);
    }
    return (etat: EtatRecherche.trouve, lieux: lieuxDepuisGeoplateforme(corps));
  } on SocketException {
    return (etat: EtatRecherche.horsLigne, lieux: rien);
  } on TimeoutException {
    return (etat: EtatRecherche.horsLigne, lieux: rien);
  } on HttpException {
    return (etat: EtatRecherche.horsLigne, lieux: rien);
  } on FormatException {
    return (etat: EtatRecherche.erreur, lieux: rien);
  } catch (_) {
    // E7 : aucune erreur imprévue ne remonte jusqu'à l'écran.
    return (etat: EtatRecherche.erreur, lieux: rien);
  }
}
