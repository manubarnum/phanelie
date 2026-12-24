import 'package:flutter/widgets.dart';

/// Met en mémoire les images [chemins], pour les montrer d'un coup. Renvoie
/// faux si l'une n'a pas pu être lue.
Future<bool> prechargerImages(
  BuildContext context,
  Iterable<String> chemins,
) async {
  var lues = true;
  await Future.wait([
    for (final chemin in chemins)
      precacheImage(
        AssetImage(chemin),
        context,
        onError: (_, _) => lues = false,
      ),
  ]);
  return lues;
}
