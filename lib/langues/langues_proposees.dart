import 'package:flutter/widgets.dart';

import '../commun/format_nombres.dart';
import 'genere/textes.dart';

/// Langues dont les textes existent : une par fichier `app_<code>.arb`, dans
/// l'ordre de [Langue].
final List<Langue> languesTraduites = [
  for (final l in Langue.values)
    if (Textes.supportedLocales.any((s) => s.languageCode == l.name)) l,
];

/// [langue] et son pays, pour les textes de Flutter : le calendrier écrit les
/// dates en jj/mm/aaaa et commence la semaine le lundi, en anglais aussi.
Locale localeDe(Langue langue) => Locale(langue.name, switch (langue) {
  Langue.fr => 'FR',
  Langue.en => 'GB',
  Langue.de => 'DE',
  Langue.nl => 'NL',
  Langue.es => 'ES',
  Langue.it => 'IT',
});

/// Langue de code [code] parmi [disponibles], ou `null`.
Langue? langueDeCode(String? code, List<Langue> disponibles) {
  for (final l in disponibles) {
    if (l.name == code) return l;
  }
  return null;
}

/// Langue à afficher : celle de l'[adresse] de la page web, sinon celle
/// choisie dans l'appli, sinon la première langue de l'[appareil] qui est
/// disponible, sinon l'anglais, sinon le français.
///
/// `web/index.html` suit la même règle avant le démarrage de l'appli.
Langue langueAAfficher({
  String? adresse,
  Langue? choix,
  required Iterable<Locale> appareil,
  required List<Langue> disponibles,
}) {
  final codes = [
    adresse?.toLowerCase().split('-').first,
    choix?.name,
    for (final l in appareil) l.languageCode,
    Langue.en.name,
  ];
  for (final code in codes) {
    if (langueDeCode(code, disponibles) case final langue?) return langue;
  }
  return Langue.fr;
}
