import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/cles_preferences.dart';
import 'package:phanelie/langues/genere/textes.dart';
import 'package:phanelie/langues/langues_proposees.dart';

void main() {
  final page = File('web/index.html').readAsStringSync();
  final fr = lookupTextes(localeDe(languesTraduites.first));

  test('page web : les textes de chaque langue sont ceux de l’appli', () {
    final json = RegExp(
      r'<script type="application/json" id="textes">(.*?)</script>',
      dotAll: true,
    ).firstMatch(page)![1]!;
    expect(jsonDecode(json), {
      for (final l in languesTraduites)
        if (lookupTextes(localeDe(l)) case final t)
          l.name: {
            'titre': t.pageWebTitre,
            'description': t.pageWebDescription,
            'attente': t.pageWebAttente,
          },
    });
  });

  test('page web : en français avant tout script', () {
    expect(page, contains('<html lang="fr">'));
    expect(page, contains('<title>${fr.pageWebTitre}</title>'));
    expect(page, contains('content="${fr.pageWebDescription}"'));
    expect(page, contains('>${fr.pageWebAttente}</span>'));
  });

  test('page web : même clé que l’appli pour la langue choisie', () {
    // `shared_preferences` ajoute « flutter. » devant les clés.
    expect(page, contains("'flutter.${ClesPreferences.langueChoix}'"));
  });
}
