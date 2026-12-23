/// Vrai dans un navigateur, faux dans l'appli Android : même définition que
/// `kIsWeb` de Flutter, en Dart pur.
///
/// Les widgets et les textes qui changent sur le web reçoivent un paramètre
/// `web`, qui vaut [surLeWeb] par défaut : les deux versions se testent ainsi
/// sans navigateur.
const bool surLeWeb = bool.fromEnvironment('dart.library.js_interop');
