import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../calcul/prise_de_vue.dart';

/// Nom du canal de la galerie (Galerie.kt).
const String nomCanalGalerie = 'fr.spiphoto.phanelie/galerie';

/// Canal de la galerie.
const MethodChannel canalGalerie = MethodChannel(nomCanalGalerie);

/// Enregistre le JPEG [octets] sous [nom] dans Images/Phanelie, sans
/// permission de stockage (Android 10 et plus).
Future<ResultatEnregistrement> enregistrerDansGalerie(
  Uint8List octets,
  String nom,
) async {
  try {
    await canalGalerie.invokeMethod<void>('enregistrer', {
      'octets': octets,
      'nom': nom,
    });
    return ResultatEnregistrement.enregistre;
  } on PlatformException catch (e) {
    if (e.code == 'ANCIEN_ANDROID') return ResultatEnregistrement.ancienAndroid;
    debugPrint('Galerie : ${e.code} ${e.message}');
    return ResultatEnregistrement.echec;
  } on MissingPluginException {
    return ResultatEnregistrement.echec;
  }
}

/// Nom de fichier daté : « Phanelie_simulation_20261219_154530.jpg ».
String nomFichierSimulation(DateTime date) => _nomDate('simulation', date);

/// Nom de fichier daté de la photo du téléphone, gardée telle quelle :
/// « Phanelie_photo_20261219_154530.jpg ».
String nomFichierPhoto(DateTime date) => _nomDate('photo', date);

String _nomDate(String sorte, DateTime date) {
  String d(int n) => n.toString().padLeft(2, '0');
  return 'Phanelie_${sorte}_${date.year}${d(date.month)}${d(date.day)}_'
      '${d(date.hour)}${d(date.minute)}${d(date.second)}.jpg';
}
