// Ne s'exécute que dans un navigateur :
//   flutter test --platform chrome <ce fichier>
@TestOn('browser')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/lieux.dart';
import 'package:phanelie/outils/heure_doree/recherche_communes_web.dart';
import 'package:phanelie/outils/heure_doree/service_lieu.dart';

final String gournay = jsonEncode({
  'type': 'FeatureCollection',
  'features': [
    {
      'type': 'Feature',
      'geometry': {
        'type': 'Point',
        'coordinates': [1.714086, 49.482734],
      },
      'properties': {
        'name': 'Gournay-en-Bray',
        'postcode': '76220',
        'context': '76, Seine-Maritime, Normandie',
      },
    },
  ],
});

/// Requêtes reçues par le `fetch` simulé.
final List<(Uri, Options)> requetes = [];

/// Remplace `fetch` jusqu'à la fin du test.
void simulerFetch(FutureOr<Reponse> Function(Options options) repondre) {
  final original = _fetch;
  addTearDown(() => _fetch = original);
  requetes.clear();
  _fetch = ((JSString adresse, Options options) {
    requetes.add((Uri.parse(adresse.toDart), options));
    return Future<Reponse>.sync(() => repondre(options)).toJS;
  }).toJS;
}

/// Requête sans réponse, qui échoue quand on la coupe (comme `fetch`).
Future<Reponse> sansReponse(Options options) {
  final attente = Completer<Reponse>();
  options.signal.onabort = (() {
    attente.completeError(StateError('AbortError'));
  }).toJS;
  return attente.future;
}

void main() {
  test('même adresse et mêmes paramètres que la version Android, sans '
      'User-Agent', () async {
    simulerFetch((_) => Reponse(gournay, Statut(status: 200)));
    final r = await RechercheCommunes('Gournay').resultat;
    expect(r.etat, EtatRecherche.trouve);
    expect(r.lieux.single.nom, 'Gournay-en-Bray');
    expect(r.lieux.single.departement, 'Seine-Maritime');

    final (adresse, options) = requetes.single;
    expect(
      '${adresse.replace(query: '')}',
      'https://data.geopf.fr/geocodage/search?',
    );
    expect(adresse.queryParameters, {
      'q': 'Gournay',
      'type': 'municipality',
      'limit': '10',
    });
    expect(options.headers.dartify(), {'accept': 'application/json'});
  });

  test('accents et espaces du nom cherché', () async {
    simulerFetch((_) => Reponse(gournay, Statut(status: 200)));
    await RechercheCommunes('Forges-les-Eaux & Évreux').resultat;
    expect(requetes.single.$1.queryParameters['q'], 'Forges-les-Eaux & Évreux');
  });

  test('statut d\'erreur ou corps illisible : erreur', () async {
    simulerFetch((_) => Reponse('', Statut(status: 500)));
    expect(
      (await RechercheCommunes('Gournay').resultat).etat,
      EtatRecherche.erreur,
    );
    simulerFetch((_) => Reponse('pas du JSON', Statut(status: 200)));
    expect(
      (await RechercheCommunes('Gournay').resultat).etat,
      EtatRecherche.erreur,
    );
  });

  test('serveur injoignable (vrai fetch) : hors ligne', () async {
    final r = await RechercheCommunes(
      'Gournay',
      adresse: Uri.parse('http://127.0.0.1:9/search'),
    ).resultat;
    expect(r.etat, EtatRecherche.horsLigne);
    expect(r.lieux, isEmpty);
  });

  test('délai dépassé : requête coupée, hors ligne', () async {
    simulerFetch(sansReponse);
    final r = await RechercheCommunes(
      'Gournay',
      delai: const Duration(milliseconds: 50),
    ).resultat;
    expect(r.etat, EtatRecherche.horsLigne);
    expect(requetes.single.$2.signal.aborted, isTrue);
  });

  test('ServiceLieu : une nouvelle recherche coupe la précédente', () async {
    simulerFetch(
      (o) => requetes.length == 1
          ? sansReponse(o)
          : Reponse(gournay, Statut(status: 200)),
    );
    final service = ServiceLieu();
    final premiere = service.rechercher('Gourn');
    final seconde = service.rechercher('Gournay');
    expect((await premiere).etat, EtatRecherche.horsLigne);
    expect((await seconde).lieux.single.nom, 'Gournay-en-Bray');
    expect(requetes[0].$2.signal.aborted, isTrue);
    expect(requetes[1].$2.signal.aborted, isFalse);
  });

  test('ServiceLieu : quitter l\'écran coupe la recherche', () async {
    simulerFetch(sansReponse);
    final service = ServiceLieu();
    final recherche = service.rechercher('Gournay');
    service.annulerRecherche();
    expect((await recherche).etat, EtatRecherche.horsLigne);
    expect(requetes.single.$2.signal.aborted, isTrue);
  });
}

// ── Fonctions du navigateur ──────────────────────────────────────────────────

@JS('fetch')
external JSFunction get _fetch;

@JS('fetch')
external set _fetch(JSFunction f);

@JS('Response')
extension type Reponse._(JSObject _) implements JSObject {
  external factory Reponse(String corps, Statut options);
}

extension type Statut._(JSObject _) implements JSObject {
  external factory Statut({int status});
}

extension type Options._(JSObject _) implements JSObject {
  external JSObject get headers;
  external Signal get signal;
}

extension type Signal._(JSObject _) implements JSObject {
  external bool get aborted;
  external set onabort(JSFunction f);
}
