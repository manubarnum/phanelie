import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../calcul/lieux.dart';
import '../../calcul/soleil.dart';
import '../../commun/cles_preferences.dart';

/// Version de l'appli, à tenir égale à celle de `pubspec.yaml` (un test le
/// vérifie).
const String versionAppli = '1.0.0';

/// `User-Agent` des requêtes de l'appli.
const String userAgentPhanelie =
    'Phanelie/$versionAppli (phanelie.spiphoto.fr)';

/// Service de géocodage de la Géoplateforme (IGN), gratuit et sans clé.
final Uri adresseGeoplateforme = Uri.parse(
  'https://data.geopf.fr/geocodage/search',
);

/// Nombre de caractères minimal d'une recherche (exigé par le service).
const int longueurRechercheMin = 3;

/// Délai d'attente d'une requête réseau.
const Duration delaiReseau = Duration(seconds: 15);

typedef ChercheurCommunes = Future<ResultatRecherche> Function(String texte);
typedef LocalisateurTelephone = Future<ResultatPosition> Function();

/// Lieux de l'outil Heure dorée : lieu courant (le dernier utilisé), lieux
/// enregistrés, recherche de commune et position du téléphone.
///
/// Seul le texte cherché quitte le téléphone ; la position, approximative,
/// n'est envoyée nulle part.
class ServiceLieu {
  /// [chercher] et [localiser] remplacent le réseau et le GPS dans les
  /// tests.
  ServiceLieu({this._chercher, this._localiser});

  static final ServiceLieu instance = ServiceLieu();

  final ChercheurCommunes? _chercher;
  final LocalisateurTelephone? _localiser;

  final ValueNotifier<Lieu> _courant = ValueNotifier<Lieu>(lieuParDefaut);
  final ValueNotifier<List<Lieu>> _enregistres = ValueNotifier<List<Lieu>>(
    const [],
  );

  ValueListenable<Lieu> get courant => _courant;
  ValueListenable<List<Lieu>> get enregistres => _enregistres;

  bool _charge = false;
  HttpClient? _client;

  /// Lit le dernier lieu et les lieux enregistrés ; un JSON illisible
  /// laisse le lieu par défaut.
  Future<void> charger() async {
    if (_charge) return;
    final prefs = await SharedPreferences.getInstance();
    // Une autre lecture a fini pendant l'attente : ne pas écraser ce qui a
    // été choisi ou enregistré depuis.
    if (_charge) return;
    _enregistres.value = List.unmodifiable(
      lieuxDepuisJson(prefs.getString(ClesPreferences.heureDoreeLieux)),
    );
    final dernier = prefs.getString(ClesPreferences.heureDoreeDernierLieu);
    if (dernier != null) {
      try {
        final json = jsonDecode(dernier);
        if (json is Map<String, dynamic>) {
          _courant.value = Lieu.depuisJson(json);
        }
      } on FormatException {
        // Lieu par défaut.
      }
    }
    _charge = true;
  }

  /// [lieu] devient le lieu courant, gardé pour la prochaine ouverture. Les
  /// modifications attendent la fin de la lecture, qui les écraserait.
  Future<void> choisir(Lieu lieu) async {
    await charger();
    _courant.value = lieu;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      ClesPreferences.heureDoreeDernierLieu,
      jsonEncode(lieu.versJson()),
    );
  }

  bool estEnregistre(Lieu lieu) => _enregistres.value.contains(lieu);

  /// La liste est lue avant d'être modifiée : partir d'une liste pas encore
  /// lue effacerait les lieux déjà enregistrés.
  Future<void> enregistrer(Lieu lieu) async {
    await charger();
    if (estEnregistre(lieu)) return;
    await _sauver([..._enregistres.value, lieu]);
  }

  Future<void> retirer(Lieu lieu) async {
    await charger();
    await _sauver(_enregistres.value.where((l) => l != lieu).toList());
  }

  Future<void> _sauver(List<Lieu> lieux) async {
    _enregistres.value = List.unmodifiable(lieux);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      ClesPreferences.heureDoreeLieux,
      lieuxVersJson(lieux),
    );
  }

  /// Communes dont le nom ressemble à [texte] ; liste vide sous
  /// [longueurRechercheMin] caractères. Une recherche en cours est annulée.
  Future<ResultatRecherche> rechercher(String texte) {
    final q = texte.trim();
    if (q.length < longueurRechercheMin) {
      return Future.value((etat: EtatRecherche.trouve, lieux: <Lieu>[]));
    }
    final chercher = _chercher;
    if (chercher != null) return chercher(q);
    annulerRecherche();
    final client = HttpClient()..connectionTimeout = delaiReseau;
    _client = client;
    return rechercherCommunes(q, client: client).whenComplete(() {
      if (identical(_client, client)) _client = null;
      client.close();
    });
  }

  /// Coupe la requête en cours (écran quitté, nouvelle saisie).
  void annulerRecherche() {
    _client?.close(force: true);
    _client = null;
  }

  /// Position approximative du téléphone ; demande la permission au besoin.
  Future<ResultatPosition> positionTelephone() =>
      (_localiser ?? _positionGeolocator)();

  /// Ouvre les réglages de l'appli (permission refusée définitivement).
  Future<bool> ouvrirReglagesAppli() => Geolocator.openAppSettings();

  /// Ouvre les réglages de localisation du téléphone.
  Future<bool> ouvrirReglagesLocalisation() =>
      Geolocator.openLocationSettings();

  /// Pour les tests : oublie la lecture précédente.
  @visibleForTesting
  void reinitialiser() {
    _charge = false;
    _courant.value = lieuParDefaut;
    _enregistres.value = const [];
  }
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

Future<ResultatPosition> _positionGeolocator() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return (etat: EtatPosition.desactivee, lieu: null);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      return (etat: EtatPosition.refuseeDefinitivement, lieu: null);
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      return (etat: EtatPosition.refusee, lieu: null);
    }

    Position? position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: delaiReseau,
        ),
      );
    } on TimeoutException {
      position = await Geolocator.getLastKnownPosition();
    }
    if (position == null) return (etat: EtatPosition.indisponible, lieu: null);
    return (
      etat: EtatPosition.obtenue,
      lieu: Lieu.position(position.latitude, position.longitude),
    );
  } on PermissionDeniedException {
    return (etat: EtatPosition.refusee, lieu: null);
  } on LocationServiceDisabledException {
    // Localisation active, mais « précision de la localisation » des
    // services Google refusée : pas de position approximative.
    return (etat: EtatPosition.indisponible, lieu: null);
  } catch (_) {
    return (etat: EtatPosition.indisponible, lieu: null);
  }
}
