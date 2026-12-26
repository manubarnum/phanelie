import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../calcul/lieux.dart';
import '../../calcul/soleil.dart';
import '../../calcul/villes.dart';
import '../../commun/calcul_lourd.dart';
import '../../commun/cles_preferences.dart';
import '../../commun/format_nombres.dart';
import '../../commun/lecture_donnees.dart';
import '../../commun/lecture_memorisee.dart';
import '../../commun/plateforme.dart';
import 'geoplateforme.dart';
import 'recherche_communes_io.dart'
    if (dart.library.js_interop) 'recherche_communes_web.dart';

/// Nombre de caractères minimal d'une recherche (exigé par le service).
const int longueurRechercheMin = 3;

typedef ChercheurCommunes = Future<ResultatRecherche> Function(String texte);
typedef LecteurVilles = Future<List<Ville>> Function();
typedef LocalisateurTelephone = Future<ResultatPosition> Function();

/// Villes d'Europe livrées avec l'appli, lues à la première recherche et
/// gardées en mémoire.
Future<List<Ville>> lireVilles() => _lectureVilles();

final _lectureVilles = LectureMemorisee(
  () async => calculerSansFiger(
    villesDepuisJson,
    await rootBundle.loadString(cheminDonnees('villes'), cache: false),
  ),
);

/// Lieux de l'outil Heure dorée : lieu courant (le dernier utilisé), lieux
/// enregistrés, recherche d'une commune ou d'une ville et position du téléphone.
///
/// Seul le texte cherché quitte le téléphone ; la position, approximative,
/// n'est envoyée nulle part.
class ServiceLieu {
  /// [chercher], [localiser] et [villes] remplacent le réseau, le GPS et la
  /// liste des villes dans les tests.
  ServiceLieu({this._chercher, this._localiser, this._villes = lireVilles});

  static final ServiceLieu instance = ServiceLieu();

  final ChercheurCommunes? _chercher;
  final LocalisateurTelephone? _localiser;
  final LecteurVilles _villes;

  final ValueNotifier<Lieu> _courant = ValueNotifier<Lieu>(lieuParDefaut);
  final ValueNotifier<List<Lieu>> _enregistres = ValueNotifier<List<Lieu>>(
    const [],
  );

  ValueListenable<Lieu> get courant => _courant;
  ValueListenable<List<Lieu>> get enregistres => _enregistres;

  bool _charge = false;
  RechercheCommunes? _recherche;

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
    final recherche = RechercheCommunes(q);
    _recherche = recherche;
    return recherche.resultat.whenComplete(() {
      if (identical(_recherche, recherche)) _recherche = null;
    });
  }

  /// Villes d'Europe dont le nom, dans une langue de l'appli, ressemble à
  /// [texte]. Sans réseau. Avec [france] : les villes françaises aussi, quand
  /// la recherche de communes n'a pas répondu.
  Future<List<Lieu>> rechercherVilles(
    String texte,
    Langue langue, {
    bool france = false,
  }) async {
    try {
      return chercherVilles(
        await _villes(),
        texte,
        langue: langue,
        france: france,
      );
    } catch (e) {
      // Liste illisible : il reste les communes.
      debugPrint('Villes : $e');
      return const [];
    }
  }

  /// Coupe la requête en cours (écran quitté, nouvelle saisie).
  void annulerRecherche() {
    _recherche?.annuler();
    _recherche = null;
  }

  /// Position approximative du téléphone ; demande la permission au besoin.
  Future<ResultatPosition> positionTelephone() =>
      (_localiser ?? (surLeWeb ? positionNavigateur : _positionGeolocator))();

  /// Ouvre les réglages de l'appli (permission refusée définitivement).
  /// Comme [ouvrirReglagesLocalisation], lève une erreur dans un navigateur.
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

/// Délai d'une demande de position dans un navigateur : long, car le visiteur
/// doit d'abord répondre à la question du navigateur.
const Duration delaiPositionNavigateur = Duration(seconds: 60);

/// Position donnée par le navigateur, qui demande lui-même l'autorisation.
/// [demander] et [delai] ne changent que dans les tests.
///
/// Particularités de `geolocator_web` 4.2.0 :
/// - pas de `requestPermission`, qui déclare refusée toute demande sans
///   résultat, même une position introuvable ;
/// - pas de `timeLimit`, mal converti : le délai est tenu ici ;
/// - pas de `getLastKnownPosition`, qui n'existe pas sur le web.
Future<ResultatPosition> positionNavigateur({
  Future<Position> Function() demander = _demanderAuNavigateur,
  Duration delai = delaiPositionNavigateur,
}) async {
  try {
    final p = await demander().timeout(delai);
    return (
      etat: EtatPosition.obtenue,
      lieu: Lieu.position(p.latitude, p.longitude),
    );
  } on PermissionDeniedException {
    return (etat: EtatPosition.refuseeDefinitivement, lieu: null);
  } catch (_) {
    // Délai dépassé ou position introuvable.
    return (etat: EtatPosition.indisponible, lieu: null);
  }
}

Future<Position> _demanderAuNavigateur() => Geolocator.getCurrentPosition(
  locationSettings: const LocationSettings(accuracy: LocationAccuracy.low),
);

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
