import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../calcul/prise_de_vue.dart';

/// Nom du canal du partage vers WhatsApp (Partage.kt).
const String nomCanalPartage = 'fr.spiphoto.phanelie/partage';

/// Canal du partage vers WhatsApp.
const MethodChannel canalPartage = MethodChannel(nomCanalPartage);

/// Vrai si WhatsApp est installé ; faux aussi sans code natif.
Future<bool> whatsappInstalle() async {
  try {
    return await canalPartage.invokeMethod<bool>('whatsappInstalle') ?? false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}

/// Ouvre WhatsApp avec l'image [chemin] (dans le dossier « partage » du
/// cache) et la [legende].
Future<ResultatWhatsapp> partagerSurWhatsapp(
  String chemin, {
  String? legende,
}) async {
  try {
    await canalPartage.invokeMethod<void>('partagerWhatsapp', {
      'chemin': chemin,
      'legende': legende,
    });
    return ResultatWhatsapp.partage;
  } on PlatformException catch (e) {
    if (e.code == 'NON_INSTALLE') return ResultatWhatsapp.nonInstalle;
    debugPrint('WhatsApp : ${e.code} ${e.message}');
    return ResultatWhatsapp.echec;
  } on MissingPluginException {
    return ResultatWhatsapp.nonInstalle;
  }
}
