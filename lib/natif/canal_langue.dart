import 'package:flutter/services.dart';

/// Nom du canal de la langue de l'appli (LangueAppli.kt).
const String nomCanalLangue = 'fr.spiphoto.phanelie/langue';

const MethodChannel canalLangue = MethodChannel(nomCanalLangue);

/// Langue choisie pour l'appli dans Android 13 et plus, où elle se règle
/// aussi dans les réglages du téléphone : Android la garde, l'appli non.
/// `null` si le téléphone ne sait pas le faire ; code vide : pas de choix,
/// l'appli suit la langue du téléphone.
Future<String?> lireLangueAndroid() async {
  try {
    return await canalLangue.invokeMethod<String>('lire');
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
}

/// Confie à Android la langue de code [code] (vide : comme le téléphone).
/// Faux si le téléphone ne sait pas le faire.
Future<bool> choisirLangueAndroid(String code) async {
  try {
    await canalLangue.invokeMethod<void>('choisir', {'code': code});
    return true;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
