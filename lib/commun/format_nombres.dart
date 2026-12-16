/// Espace insécable (entre un nombre et son unité, avant « : »).
const String espaceInsecable = ' ';

/// Espace fine insécable (séparateur des milliers).
const String espaceFine = ' ';

/// Signe moins typographique.
const String signeMoins = '−';

/// Entier avec une espace fine insécable entre les milliers : « 1 600 ».
String formaterEntier(int n) {
  final chiffres = n.abs().toString();
  final tampon = StringBuffer(n < 0 ? signeMoins : '');
  for (var i = 0; i < chiffres.length; i++) {
    if (i > 0 && (chiffres.length - i) % 3 == 0) tampon.write(espaceFine);
    tampon.write(chiffres[i]);
  }
  return tampon.toString();
}

/// Ouverture avec un point décimal, comme sur les objectifs : « f/1.8 »,
/// « f/8 ». Une décimale au plus.
String formaterOuverture(double n) {
  final texte = n.toStringAsFixed(1);
  return 'f/${texte.endsWith('.0') ? texte.substring(0, texte.length - 2) : texte}';
}
