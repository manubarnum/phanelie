// Langue réservée aux tests : les textes français, mots allongés de 40 %, avec
// des accents et des repères « [ » et « ] ». Elle montre ce qui déborde quand
// les textes sont plus longs, et les textes oubliés dans le code, restés sans
// repère.

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/app/appli.dart';
import 'package:phanelie/langues/etat_langue.dart';
import 'package:phanelie/langues/genere/textes.dart';

import '../commun/aide_widgets.dart';
import 'chaines_dart.dart';

/// Part de lettres ajoutée à chaque mot.
const double allongement = 0.4;

const _doubles = {
  'a': 'ä', 'à': 'ä', 'â': 'ä', 'e': 'é', 'é': 'ë', 'è': 'é', 'ê': 'é', //
  'i': 'ï', 'î': 'ï', 'o': 'ö', 'ô': 'ö', 'œ': 'ö', 'u': 'ü', 'ù': 'ü',
  'û': 'ü', 'y': 'ÿ',
};

final _mot = RegExp(r'[A-Za-zÀ-ÖØ-öø-ÿŒœ]{2,}');
final _intact = RegExp(r'^(?:[A-Z]+|mm|cm|km|min|px|Phanélie)$');

/// Début d'un texte à traduire : un mot, une lettre seule (« À », « l’ ») ou
/// un guillemet ; pas le « f » de « f/8 ».
final _debut = RegExp(
  r"«|[A-Za-zÀ-ÖØ-öø-ÿŒœ](?:[A-Za-zÀ-ÖØ-öø-ÿŒœ]|(?=[\s’']))",
);

/// Allonge les mots de [texte] : « Ouverture » → « Oöuüveértuüre ». Les sigles
/// (« ISO », « RAW ») et les unités restent les mêmes dans toutes les langues.
String allonger(String texte) => texte.replaceAllMapped(_mot, (m) {
  final mot = m[0]!;
  if (_intact.hasMatch(mot)) return mot;
  var reste = (mot.length * allongement).round();
  final r = StringBuffer();
  for (final lettre in mot.split('')) {
    r.write(lettre);
    if (reste > 0 && _doubles.containsKey(lettre.toLowerCase())) {
      r.write(_doubles[lettre.toLowerCase()]);
      reste--;
    }
  }
  return '$r${'ß' * max(0, reste)}';
});

/// [texte] allongé, entre repères. Le premier est devant le premier mot : un
/// début « 85 mm » ou « : » garde son rôle dans la mise en page.
String fictif(String texte) => _assembler([(texte, true)]);

/// Morceaux d'un message : (texte, vrai s'il vient du fichier de textes).
String _assembler(List<(String, bool)> morceaux) {
  final r = StringBuffer();
  var ouvert = false;
  for (final (texte, traduit) in morceaux) {
    final m = ouvert || !traduit ? null : _debut.firstMatch(texte);
    if (m == null) {
      r.write(traduit ? allonger(texte) : texte);
    } else {
      r
        ..write(texte.substring(0, m.start))
        ..write('[')
        ..write(allonger(texte.substring(m.start)));
      ouvert = true;
    }
  }
  if (ouvert) r.write(']');
  return r.toString();
}

final Map<String, dynamic> _arb = jsonDecode(
  File('lib/langues/app_fr.arb').readAsStringSync(),
) as Map<String, dynamic>;

final _nomSymbole = RegExp(r'"(.*?)=?"');

/// Variables qui reçoivent un nom propre, jamais traduit : photographe, éditeur
/// et hébergeur de l'appli.
const _nomsPropres = {'auteur', 'editeur', 'hebergeur'};

/// Textes sans repère insérés dans un texte de l'appli : des oublis.
final Set<String> insertionsSansRepere = {};

/// Les textes de l'appli dans la langue fictive, lus dans `app_fr.arb`.
class TextesFictifs extends Textes {
  /// [code] : langue dont les textes fictifs prennent la place.
  TextesFictifs([super.code = 'fr']);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final nom = _nomSymbole.firstMatch('${invocation.memberName}')![1]!;
    // Une langue à relire : la mention et le signalement s'affichent.
    if (nom == 'langueEtat') return EtatLangue.aRelire.code;
    final message = _arb[nom] as String;
    final valeurs = {
      for (final MapEntry(:key, :value) in invocation.namedArguments.entries)
        _nomSymbole.firstMatch('$key')![1]!: '$value',
    };
    for (final MapEntry(key: variable, value: v) in valeurs.entries) {
      if (!_nomsPropres.contains(variable) && sembleAffiche(horsReperes(v))) {
        insertionsSansRepere.add('$nom : $v');
      }
    }
    return _assembler(_morceaux(message, valeurs));
  }

  /// Lit [message] : textes, `{variable}`, `{n, plural, …}` et
  /// `{x, select, …}`, imbriqués ou non.
  List<(String, bool)> _morceaux(String message, Map<String, String> valeurs) {
    final r = <(String, bool)>[];
    var i = 0;
    while (true) {
      final debut = message.indexOf('{', i);
      if (debut < 0) return r..add((message.substring(i), true));
      final fin = _fermante(message, debut);
      r.add((message.substring(i, debut), true));
      final [nom, ...suite] = message.substring(debut + 1, fin).split(',');
      final v = valeurs[nom]!;
      if (suite.isEmpty) {
        r.add((v, false));
      } else {
        final cas = _cas(suite.skip(1).join(','));
        final un = v == '1' ? cas['one'] : null;
        r.addAll(
          _morceaux(cas['=$v'] ?? un ?? cas[v] ?? cas['other']!, valeurs),
        );
      }
      i = fin + 1;
    }
  }

  /// `=0{…} other{…}` → les textes, par cas.
  Map<String, String> _cas(String s) {
    final r = <String, String>{};
    for (var i = 0; ;) {
      final debut = s.indexOf('{', i);
      if (debut < 0) return r;
      final fin = _fermante(s, debut);
      r[s.substring(i, debut).trim()] = s.substring(debut + 1, fin);
      i = fin + 1;
    }
  }
}

/// Rang de l'accolade qui ferme celle de [debut].
int _fermante(String s, int debut) {
  var i = debut + 1;
  for (var niveau = 1; ; i++) {
    if (s[i] == '{') niveau++;
    if (s[i] == '}' && --niveau == 0) return i;
  }
}

class _DelegueFictif extends LocalizationsDelegate<Textes> {
  const _DelegueFictif([this.code = 'fr']);

  /// Langue remplacée par la langue fictive.
  final String code;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<Textes> load(Locale locale) => SynchronousFuture(
    locale.languageCode == code ? TextesFictifs(code) : lookupTextes(locale),
  );

  @override
  bool shouldReload(_DelegueFictif ancien) => false;
}

/// Textes français, et allemand fictif : deux langues, pour essayer le passage
/// de l'une à l'autre.
const List<LocalizationsDelegate<dynamic>> traductionsFrancaisEtFictif = [
  _DelegueFictif('de'),
  ...traductionsAppli,
];

/// [MaterialApp] dans la langue fictive.
class AppliFictive extends MaterialApp {
  const AppliFictive({
    super.key,
    super.navigatorKey,
    super.navigatorObservers,
    super.debugShowCheckedModeBanner,
    super.theme,
    super.home,
  }) : super(
         locale: localeFrancaise,
         supportedLocales: const [localeFrancaise],
         localizationsDelegates: const [
           _DelegueFictif(),
           // Le premier délégué de [Textes] l'emporte.
           ...traductionsAppli,
         ],
       );
}

/// [json] d'un fichier de textes, passé dans la langue fictive.
String jsonFictif(String json) {
  Object? voir(Object? o) => switch (o) {
    String() => fictif(o),
    List() => [for (final e in o) voir(e)],
    Map() => {for (final e in o.entries) e.key as String: voir(e.value)},
    _ => o,
  };
  return jsonEncode(voir(jsonDecode(json)));
}

/// Sert les assets depuis le projet, les textes des fiches et du parcours
/// dans la langue fictive, à la place de ceux de la langue [code].
void servirDonneesFictives({String code = 'fr'}) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMessageHandler('flutter/assets', (message) async {
        final cle = Uri.decodeFull(
          utf8.decode(Uint8List.sublistView(message!)),
        );
        final fictive = cle.endsWith('_$code.json');
        final source = cle.replaceFirst('_$code.json', '_fr.json');
        final fichier = [
          File(source),
          File('build/unit_test_assets/$source'),
        ].where((f) => f.existsSync()).firstOrNull;
        if (fichier == null) return null;
        final octets = fictive
            ? utf8.encode(jsonFictif(fichier.readAsStringSync()))
            : fichier.readAsBytesSync();
        return ByteData.sublistView(octets);
      });
}

/// [texte] sans ce qui est entre les repères de la langue fictive.
String horsReperes(String texte) {
  final r = StringBuffer();
  var niveau = 0;
  for (final c in texte.split('')) {
    if (c == '[') niveau++;
    if (niveau == 0) r.write(c);
    if (c == ']') niveau--;
  }
  return r.toString();
}
