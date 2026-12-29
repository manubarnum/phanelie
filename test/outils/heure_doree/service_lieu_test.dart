import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/app/editeur.dart' show domaineWeb;
import 'package:phanelie/app/textes_accueil.dart' show versionAppli;
import 'package:phanelie/calcul/lieux.dart';
import 'package:phanelie/calcul/soleil.dart';
import 'package:phanelie/commun/cles_preferences.dart';
import 'package:phanelie/outils/heure_doree/recherche_communes_io.dart';
import 'package:phanelie/outils/heure_doree/service_lieu.dart';
import 'package:shared_preferences/shared_preferences.dart';

const forges = Lieu('Forges-les-Eaux', 49.614, 1.544, codePostal: '76440');

String reponseGeoplateforme() => jsonEncode({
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

/// Serveur local qui répond [statut] et [corps], et garde la dernière
/// requête.
Future<(HttpServer, List<HttpRequest>)> serveur(
  int statut,
  String corps,
) async {
  final s = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final requetes = <HttpRequest>[];
  s.listen((r) {
    requetes.add(r);
    r.response
      ..statusCode = statut
      ..headers.contentType = ContentType.json
      ..write(corps);
    r.response.close();
  });
  return (s, requetes);
}

Future<ResultatRecherche> chercherSur(HttpServer s) async {
  final client = HttpClient();
  try {
    return await rechercherCommunes(
      'Gournay',
      client: client,
      adresse: Uri.parse('http://${s.address.host}:${s.port}/search'),
    );
  } finally {
    client.close();
  }
}

void main() {
  group('recherche de commune', () {
    test('réponse lue, paramètres et User-Agent envoyés', () async {
      final (s, requetes) = await serveur(200, reponseGeoplateforme());
      addTearDown(s.close);
      final r = await chercherSur(s);
      expect(r.etat, EtatRecherche.trouve);
      expect(r.lieux.single.nom, 'Gournay-en-Bray');
      final q = requetes.single;
      expect(q.uri.queryParameters, {
        'q': 'Gournay',
        'type': 'municipality',
        'limit': '10',
      });
      expect(q.headers.value(HttpHeaders.userAgentHeader), userAgentPhanelie);
    });

    test('statut d\'erreur ou corps illisible : erreur', () async {
      final (s1, _) = await serveur(500, '');
      addTearDown(s1.close);
      expect((await chercherSur(s1)).etat, EtatRecherche.erreur);
      final (s2, _) = await serveur(200, 'pas du JSON');
      addTearDown(s2.close);
      expect((await chercherSur(s2)).etat, EtatRecherche.erreur);
    });

    test('serveur injoignable : hors ligne', () async {
      final s = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final port = s.port;
      await s.close();
      final client = HttpClient();
      addTearDown(client.close);
      final r = await rechercherCommunes(
        'Gournay',
        client: client,
        adresse: Uri.parse('http://127.0.0.1:$port/search'),
      );
      expect(r.etat, EtatRecherche.horsLigne);
    });

    test('moins de 3 caractères : aucune requête', () async {
      var appels = 0;
      final service = ServiceLieu(
        chercher: (_) async {
          appels++;
          return (etat: EtatRecherche.trouve, lieux: <Lieu>[]);
        },
      );
      expect((await service.rechercher(' ab ')).lieux, isEmpty);
      expect(appels, 0);
      await service.rechercher('Forges');
      expect(appels, 1);
    });
  });

  group('lieux enregistrés', () {
    test('premier lancement : Gournay-en-Bray, aucun lieu', () async {
      SharedPreferences.setMockInitialValues({});
      final service = ServiceLieu();
      await service.charger();
      expect(service.courant.value, lieuParDefaut);
      expect(service.enregistres.value, isEmpty);
    });

    test('JSON illisible : lieu par défaut, sans exception', () async {
      SharedPreferences.setMockInitialValues({
        ClesPreferences.heureDoreeDernierLieu: '{pas du json',
        ClesPreferences.heureDoreeLieux: '[42]',
      });
      final service = ServiceLieu();
      await service.charger();
      expect(service.courant.value, lieuParDefaut);
      expect(service.enregistres.value, isEmpty);
    });

    test(
      'choisir, enregistrer et retirer, relu au lancement suivant',
      () async {
        SharedPreferences.setMockInitialValues({});
        final service = ServiceLieu();
        await service.charger();
        await service.choisir(forges);
        await service.enregistrer(forges);
        await service.enregistrer(forges);
        expect(service.enregistres.value, [forges]);

        final relu = ServiceLieu();
        await relu.charger();
        expect(relu.courant.value, forges);
        expect(relu.enregistres.value, [forges]);

        await relu.retirer(forges);
        expect(relu.enregistres.value, isEmpty);
      },
    );

    // Choix ou ajout pendant la lecture. L'ordre des opérations dépend de
    // l'instance de SharedPreferences : déjà chargée (comme dans l'appli),
    // la lecture reprend avant l'écriture ; à charger, c'est l'inverse.
    const dieppe = Lieu('Dieppe', 49.922, 1.078, codePostal: '76200');
    for (final dejaChargee in [true, false]) {
      final cas = dejaChargee ? 'instance chargée' : 'instance à charger';

      test(
        'un lieu choisi pendant la lecture n\'est pas écrasé ($cas)',
        () async {
          SharedPreferences.setMockInitialValues({
            ClesPreferences.heureDoreeDernierLieu: jsonEncode(
              forges.versJson(),
            ),
          });
          if (dejaChargee) await SharedPreferences.getInstance();
          final service = ServiceLieu();
          final lecture = service.charger();
          await service.choisir(dieppe);
          await lecture;
          expect(service.courant.value, dieppe);
          final lu = await SharedPreferences.getInstance();
          expect(
            lu.getString(ClesPreferences.heureDoreeDernierLieu),
            jsonEncode(dieppe.versJson()),
          );
        },
      );

      test('un lieu enregistré pendant la lecture s\'ajoute aux autres '
          '($cas)', () async {
        SharedPreferences.setMockInitialValues({
          ClesPreferences.heureDoreeLieux: lieuxVersJson([forges]),
        });
        if (dejaChargee) await SharedPreferences.getInstance();
        final service = ServiceLieu();
        final lecture = service.charger();
        await service.enregistrer(dieppe);
        await lecture;
        expect(service.enregistres.value, [forges, dieppe]);
        final lu = await SharedPreferences.getInstance();
        expect(
          lu.getString(ClesPreferences.heureDoreeLieux),
          lieuxVersJson([forges, dieppe]),
        );
      });
    }
  });

  test('version de l\'appli égale à celle de pubspec.yaml, dans le '
      'User-Agent', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    // Tout ce qui précède le numéro de compilation : « 1.2.0 ».
    final version = RegExp(
      r'^version:\s*([^+\s]+)',
      multiLine: true,
    ).firstMatch(pubspec)!.group(1);
    expect(versionAppli, version);
    expect(userAgentPhanelie, 'Phanelie/$version ($domaineWeb)');
  });
}
