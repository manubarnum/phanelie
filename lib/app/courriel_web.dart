// Ouverture de l'application d'e-mail, depuis le navigateur. Même API que
// `courriel_io.dart`.

import 'dart:js_interop';

/// Ouvre l'application d'e-mail sur le message décrit par [adresse]
/// (`mailto:`). Le navigateur ne dit pas si une application a répondu : vrai
/// dans tous les cas.
Future<bool> ouvrirCourriel(String adresse) async {
  _ouvrir(adresse, '_self');
  return true;
}

@JS('open')
external void _ouvrir(String adresse, String cible);
