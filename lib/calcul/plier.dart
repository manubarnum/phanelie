// Noms de lieux pour la recherche. Dart pur.

/// [nom] pour la recherche : minuscules sans accents, traits d'union et
/// apostrophes en espaces.
String plier(String nom) {
  final r = StringBuffer();
  var espace = false;
  for (final signe in nom.toLowerCase().runes) {
    final s = _plis[signe] ?? String.fromCharCode(signe);
    if (s == ' ') {
      espace = r.isNotEmpty;
      continue;
    }
    if (espace) r.write(' ');
    espace = false;
    r.write(s);
  }
  return r.toString();
}

final Map<int, String> _plis = {
  for (final MapEntry(:key, :value) in const {
    'a': 'àáâãäåāăą',
    'ae': 'æ',
    'c': 'çćĉċč',
    'd': 'ďđð',
    'e': 'èéêëēĕėęě',
    'g': 'ĝğġģ',
    'h': 'ĥħ',
    'i': 'ìíîïĩīĭįı',
    'ij': 'ĳ',
    'j': 'ĵ',
    'k': 'ķ',
    'l': 'ĺļľŀł',
    'n': 'ñńņňŉ',
    'o': 'òóôõöøōŏő',
    'oe': 'œ',
    'r': 'ŕŗř',
    's': 'śŝşšș',
    'ss': 'ß',
    't': 'ţťŧț',
    'th': 'þ',
    'u': 'ùúûüũūŭůűų',
    'w': 'ŵ',
    'y': 'ýÿŷ',
    'z': 'źżž',
    // Accents séparés de leur lettre (« İ » en minuscule) : retirés.
    '': '\u0300\u0301\u0302\u0303\u0307\u0308\u030a\u030c\u0327\u0328',
    ' ': ' \u00a0\u202f-‐‑–\'’`.,()/',
  }.entries)
    for (final signe in value.runes) signe: key,
};
