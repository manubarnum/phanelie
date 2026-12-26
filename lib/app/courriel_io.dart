// Ouverture de l'application d'e-mail, sous Android. Même API que
// `courriel_web.dart`.

import 'package:flutter/services.dart';

/// Nom du canal des e-mails (Courriel.kt).
const String nomCanalCourriel = 'fr.spiphoto.phanelie/courriel';

const MethodChannel canalCourriel = MethodChannel(nomCanalCourriel);

/// Ouvre l'application d'e-mail sur le message décrit par [adresse]
/// (`mailto:`) ; l'utilisateur l'envoie lui-même. Faux si aucune application
/// ne répond.
Future<bool> ouvrirCourriel(String adresse) async {
  try {
    await canalCourriel.invokeMethod<void>('ecrire', {'adresse': adresse});
    return true;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
