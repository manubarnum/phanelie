// Recherche de commune dans un navigateur, avec `fetch`. Même API que la
// version Android (`recherche_communes_io.dart`).

import 'dart:async';
import 'dart:js_interop';

import '../../calcul/lieux.dart';
import '../../calcul/soleil.dart';
import 'geoplateforme.dart';

/// Une recherche en cours, lancée à la création.
class RechercheCommunes {
  /// [adresse] et [delai] ne changent que dans les tests.
  RechercheCommunes(
    String texte, {
    Uri? adresse,
    Duration delai = delaiReseau,
  }) {
    resultat = _chercher(texte, adresse ?? adresseGeoplateforme, delai);
  }

  final _ControleurAbandon _controleur = _ControleurAbandon();

  /// N'échoue jamais : les erreurs sont des états du résultat.
  late final Future<ResultatRecherche> resultat;

  /// Coupe la requête.
  void annuler() => _controleur.abort();

  Future<ResultatRecherche> _chercher(
    String texte,
    Uri adresse,
    Duration delai,
  ) async {
    const rien = <Lieu>[];
    final uri = adresse.replace(
      queryParameters: {'q': texte, 'type': 'municipality', 'limit': '10'},
    );
    final minuterie = Timer(delai, annuler);
    final int statut;
    final String corps;
    try {
      // Pas de `User-Agent` : c'est le navigateur qui le fixe.
      final reponse = await _fetch(
        '$uri',
        _Options(
          headers: _EnTetes(accept: 'application/json'),
          signal: _controleur.signal,
        ),
      ).toDart;
      statut = reponse.status;
      corps = (await reponse.text().toDart).toDart;
    } catch (_) {
      // Réseau coupé, serveur injoignable, délai dépassé ou recherche
      // annulée : `fetch` ne permet pas de les distinguer sûrement.
      return (etat: EtatRecherche.horsLigne, lieux: rien);
    } finally {
      minuterie.cancel();
    }
    if (statut != 200) return (etat: EtatRecherche.erreur, lieux: rien);
    try {
      return (
        etat: EtatRecherche.trouve,
        lieux: lieuxDepuisGeoplateforme(corps),
      );
    } catch (_) {
      // E7 : aucune erreur imprévue ne remonte jusqu'à l'écran.
      return (etat: EtatRecherche.erreur, lieux: rien);
    }
  }
}

// ── Fonctions du navigateur ──────────────────────────────────────────────────

@JS('fetch')
external JSPromise<_Reponse> _fetch(String adresse, _Options options);

extension type _Options._(JSObject _) implements JSObject {
  external factory _Options({_EnTetes headers, JSObject signal});
}

extension type _EnTetes._(JSObject _) implements JSObject {
  external factory _EnTetes({String accept});
}

extension type _Reponse._(JSObject _) implements JSObject {
  external int get status;
  external JSPromise<JSString> text();
}

@JS('AbortController')
extension type _ControleurAbandon._(JSObject _) implements JSObject {
  external factory _ControleurAbandon();
  external JSObject get signal;
  external void abort();
}
