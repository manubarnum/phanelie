import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../calcul/objectifs.dart';

/// Nom du canal des objectifs du téléphone (Objectifs.kt).
const String nomCanalObjectifs = 'fr.spiphoto.phanelie/objectifs';

/// Canal des objectifs du téléphone.
const MethodChannel canalObjectifs = MethodChannel(nomCanalObjectifs);

/// Objectifs du téléphone, lus sans ouvrir la caméra (aucune permission) ;
/// liste vide si l'information manque.
Future<List<ObjectifTelephone>> lireObjectifs() async {
  try {
    final brut = await canalObjectifs.invokeListMethod<Object?>('lister');
    return objectifsDepuisCanal(brut ?? const []);
  } on PlatformException catch (e) {
    debugPrint('Objectifs : ${e.code} ${e.message}');
    return const [];
  } on MissingPluginException {
    return const [];
  }
}
