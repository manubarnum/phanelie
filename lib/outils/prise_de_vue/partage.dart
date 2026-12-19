import 'dart:io';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

import '../../calcul/prise_de_vue.dart';
import '../../natif/canal_partage.dart';

/// Dossier du cache où l'image à partager est déposée, vidé à chaque
/// partage (déclaré au FileProvider de l'appli pour WhatsApp).
Directory dossierPartage() => Directory('${Directory.systemTemp.path}/partage');

/// Écrit [octets] sous [nom] dans un [dossierPartage] vidé au préalable.
Future<File> deposerPourPartage(Uint8List octets, String nom) async {
  final dossier = dossierPartage();
  if (dossier.existsSync()) await dossier.delete(recursive: true);
  await dossier.create(recursive: true);
  return File('${dossier.path}/$nom').writeAsBytes(octets);
}

/// Feuille de partage du système avec l'image et sa [legende]. Lève une
/// exception en cas d'échec.
Future<void> partagerImage(
  Uint8List octets,
  String nom, {
  String? legende,
}) async {
  final fichier = await deposerPourPartage(octets, nom);
  await SharePlus.instance.share(
    ShareParams(files: [XFile(fichier.path)], text: legende),
  );
}

/// WhatsApp avec l'image et sa [legende] ; sans WhatsApp, repli sur la
/// feuille de partage (résultat [ResultatWhatsapp.nonInstalle]).
Future<ResultatWhatsapp> partagerImageWhatsapp(
  Uint8List octets,
  String nom, {
  String? legende,
}) async {
  final fichier = await deposerPourPartage(octets, nom);
  final r = await partagerSurWhatsapp(fichier.path, legende: legende);
  if (r == ResultatWhatsapp.nonInstalle) {
    await SharePlus.instance.share(
      ShareParams(files: [XFile(fichier.path)], text: legende),
    );
  }
  return r;
}
