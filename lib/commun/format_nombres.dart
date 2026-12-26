/// Espace insécable (entre un nombre et son unité, avant « : »).
const String espaceInsecable = ' ';

/// Espace fine insécable (séparateur des milliers).
const String espaceFine = ' ';

/// Signe moins typographique.
const String signeMoins = '−';

/// Règles d'écriture d'une langue : nombres ici, ponctuation dans
/// `typographie.dart`. Le nom est le code de la langue (« fr »).
enum Langue {
  fr(milliers: espaceFine, reglagesGroupes: true, ponctuationEspacee: true),
  en(decimale: '.', milliers: ','),
  de(milliers: espaceFine, groupesDes: 5),
  nl(milliers: '.'),
  es(milliers: espaceFine, groupesDes: 5),
  it(milliers: '.');

  const Langue({
    this.decimale = ',',
    required this.milliers,
    this.groupesDes = 4,
    this.reglagesGroupes = false,
    this.ponctuationEspacee = false,
  });

  /// Séparateur décimal.
  final String decimale;

  /// Séparateur des milliers.
  final String milliers;

  /// Nombre de chiffres à partir duquel les milliers sont séparés : en
  /// allemand et en espagnol, « 1600 » mais « 51 200 ».
  final int groupesDes;

  /// Milliers séparés dans les réglages de l'appareil (« ISO 1 600 ») ;
  /// sinon « ISO 1600 », comme sur le boîtier.
  final bool reglagesGroupes;

  /// Espace avant « : ; ? ! » et à l'intérieur des guillemets.
  final bool ponctuationEspacee;
}

/// Entier, milliers séparés selon la [langue] : « 1 600 » en français,
/// « 1,600 » en anglais.
String formaterEntier(int n, {Langue langue = Langue.fr}) {
  final chiffres = n.abs().toString();
  final separes = chiffres.length >= langue.groupesDes;
  final tampon = StringBuffer(n < 0 ? signeMoins : '');
  for (var i = 0; i < chiffres.length; i++) {
    if (separes && i > 0 && (chiffres.length - i) % 3 == 0) {
      tampon.write(langue.milliers);
    }
    tampon.write(chiffres[i]);
  }
  return tampon.toString();
}

/// Valeur ISO : « 1 600 » en français, « 1600 » ailleurs. Les vitesses
/// n'ont jamais de séparateur : « 1/1600 s », comme sur les boîtiers.
String formaterReglage(int n, {Langue langue = Langue.fr}) =>
    langue.reglagesGroupes ? formaterEntier(n, langue: langue) : '$n';

/// Ouverture avec un point décimal, comme sur les objectifs, dans toutes les
/// langues : « f/1.8 », « f/8 ». Une décimale au plus.
String formaterOuverture(double n) {
  final texte = n.toStringAsFixed(1);
  return 'f/${texte.endsWith('.0') ? texte.substring(0, texte.length - 2) : texte}';
}

/// Nombre décimal, au plus [decimales] décimales, sans zéros inutiles sauf
/// si [fixe], milliers séparés et signe moins typographique. En français :
/// « 2,5 », « 3 », « 1 250,5 », « −0,7 ». Un résultat arrondi à zéro
/// s'écrit sans signe.
String formaterDecimal(
  double v, {
  int decimales = 1,
  bool fixe = false,
  Langue langue = Langue.fr,
}) {
  if (!v.isFinite) throw ArgumentError.value(v, 'v', 'doit être fini');
  if (decimales < 0) {
    throw ArgumentError.value(decimales, 'decimales', 'doit être ≥ 0');
  }
  var texte = v.abs().toStringAsFixed(decimales);
  final nul = double.parse(texte) == 0;
  if (!fixe && texte.contains('.')) {
    texte = texte.replaceFirst(RegExp(r'0+$'), '');
    if (texte.endsWith('.')) texte = texte.substring(0, texte.length - 1);
  }
  final parties = texte.split('.');
  final entier = formaterEntier(int.parse(parties[0]), langue: langue);
  final resultat = parties.length > 1
      ? '$entier${langue.decimale}${parties[1]}'
      : entier;
  return v < 0 && !nul ? '$signeMoins$resultat' : resultat;
}
