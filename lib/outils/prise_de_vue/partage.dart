import 'dart:io';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Dossier temporaire où l'image à partager est déposée, vidé à chaque
/// partage.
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
