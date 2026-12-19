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

/// Nombre décimal à la française : virgule décimale, au plus [decimales]
/// décimales, sans zéros inutiles, espace fine insécable entre les milliers
/// dès 1 000 et signe moins typographique : « 2,5 », « 3 », « 1 250,5 »,
/// « −0,7 ». Un résultat arrondi à zéro s'écrit « 0 », sans signe.
String formaterDecimal(double v, {int decimales = 1}) {
  if (!v.isFinite) throw ArgumentError.value(v, 'v', 'doit être fini');
  if (decimales < 0) {
    throw ArgumentError.value(decimales, 'decimales', 'doit être ≥ 0');
  }
  var texte = v.abs().toStringAsFixed(decimales);
  if (texte.contains('.')) {
    texte = texte.replaceFirst(RegExp(r'0+$'), '');
    if (texte.endsWith('.')) texte = texte.substring(0, texte.length - 1);
  }
  final parties = texte.split('.');
  final entier = formaterEntier(int.parse(parties[0]));
  final resultat = parties.length > 1 ? '$entier,${parties[1]}' : entier;
  return v < 0 && resultat != '0' ? '$signeMoins$resultat' : resultat;
}
