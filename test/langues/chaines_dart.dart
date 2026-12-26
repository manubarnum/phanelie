/// Une chaîne d'un code Dart : son texte (`…` à la place des expressions
/// insérées), sa ligne et les appels ou arguments nommés qui l'entourent, du
/// plus large au plus proche.
typedef ChaineDart = ({String texte, int ligne, List<String> autour});

final _nomAvant = RegExp(r'(?:([\w.]+)(?:<[\w<>?, ]*>)?|\b(\w+):\s*)$');
final _argument = RegExp(r'\b(\w+):\s*(?:const\s+)?$');

/// Les chaînes de [source], commentaires, imports et chaînes brutes exclus.
/// Lecture simplifiée, suffisante pour du code mis en forme par `dart format`.
List<ChaineDart> chainesDart(String source) {
  final chaines = <ChaineDart>[];
  final ouverts = <String>[];
  var i = 0;

  /// Lit la chaîne ouverte en `i`, et celles de ses expressions.
  void lireChaine() {
    final debut = i;
    final guillemet = source[i++];
    final texte = StringBuffer();
    final autour = [
      ...ouverts,
      ?_argument.firstMatch(source.substring(0, debut))?[1],
    ];
    while (source[i] != guillemet) {
      if (source[i] == r'\') {
        texte.write(source.startsWith(r'\u00', i) ? '\u00A0' : source[i + 1]);
        i += source[i + 1] == 'u' ? 6 : 2;
      } else if (source.startsWith(r'${', i)) {
        texte.write('…');
        i += 2;
        for (var niveau = 1; niveau > 0;) {
          final c = source[i];
          if (c == "'" || c == '"') {
            lireChaine();
            continue;
          }
          if (c == '{') niveau++;
          if (c == '}') niveau--;
          i++;
        }
      } else if (source[i] == r'$') {
        texte.write('…');
        i++;
        while (RegExp(r'\w').hasMatch(source[i])) {
          i++;
        }
      } else {
        texte.write(source[i++]);
      }
    }
    i++;
    chaines.add((
      texte: texte.toString(),
      ligne: '\n'.allMatches(source.substring(0, debut)).length + 1,
      autour: autour,
    ));
  }

  while (i < source.length) {
    final c = source[i];
    if (source.startsWith('//', i)) {
      i = source.indexOf('\n', i);
      if (i < 0) break;
    } else if (RegExp(r'(?:import|export|part) ').matchAsPrefix(source, i) !=
            null &&
        (i == 0 || source[i - 1] == '\n')) {
      i = source.indexOf(';', i);
    } else if (c == 'r' &&
        (source[i + 1] == "'" || source[i + 1] == '"') &&
        !RegExp(r'\w').hasMatch(source[i - 1])) {
      i = source.indexOf(source[i + 1], i + 2) + 1;
    } else if (c == "'" || c == '"') {
      lireChaine();
    } else {
      if ('([{'.contains(c)) {
        final m = c == '('
            ? _nomAvant.firstMatch(source.substring(i > 80 ? i - 80 : 0, i))
            : null;
        ouverts.add(m?[1] ?? m?[2] ?? '');
      } else if (')]}'.contains(c)) {
        ouverts.removeLast();
      }
      i++;
    }
  }
  return chaines;
}

/// Unités, écrites de la même façon dans toutes les langues.
final _unites = RegExp(
  r'(?<=^|[…\d\s])(?:mm|cm|km|s|K|px|ISO|ND)(?=$|[\s…,.])',
);

final _accent = RegExp('[À-ÖØ-öø-ÿŒœ’«»]');
final _motAvecEspace = RegExp(r'[A-Za-z]{2,}\s|\s[A-Za-z]{2,}');
final _motSeul = RegExp(r'^[A-Z][a-z]+[\s.:!?…]*$');

/// Vrai si [texte] ressemble à un texte affiché : un accent, un mot et une
/// espace, ou un seul mot avec une capitale (« Annuler »).
bool sembleAffiche(String texte) {
  final t = texte.replaceAll(_unites, '');
  return _accent.hasMatch(t) ||
      _motAvecEspace.hasMatch(t) ||
      _motSeul.hasMatch(t);
}
