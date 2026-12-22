import 'dart:async';

import 'package:flutter/services.dart';

import '../calcul/boussole.dart';

/// Nom du canal du cap du téléphone (voir `Boussole.kt`).
const String nomCanalBoussole = 'fr.spiphoto.phanelie/boussole';

/// Canal d'événements du cap (protocole d'un [EventChannel]).
const EventChannel canalBoussole = EventChannel(nomCanalBoussole);

/// Source des lectures de la boussole au lieu choisi : [lecturesBoussole],
/// remplacée dans les tests.
typedef SourceBoussole = Stream<LectureBoussole> Function({
  required double latitude,
  required double longitude,
});

/// Lectures de la boussole : les capteurs ne tournent que pendant l'écoute.
///
/// [latitude] et [longitude] (le lieu choisi) sont transmises à l'écoute :
/// le code natif corrige le cap de la déclinaison magnétique du lieu
/// (`GeomagneticField`), qui va de 9 à 19° outre-mer. Sans lieu, le cap
/// reste magnétique.
///
/// Même protocole qu'[EventChannel.receiveBroadcastStream], mais une erreur
/// au démarrage (pas de code natif, autre plateforme) ou dans un événement
/// donne une lecture [LectureBoussole.indisponible] : l'écran se replie au
/// lieu d'attendre (E15). [EventChannel] se contenterait de signaler
/// l'erreur au framework.
Stream<LectureBoussole> lecturesBoussole({
  double? latitude,
  double? longitude,
}) {
  const codec = StandardMethodCodec();
  final messager = ServicesBinding.instance.defaultBinaryMessenger;
  const methodes = MethodChannel(nomCanalBoussole, codec);
  late final StreamController<LectureBoussole> sortie;
  sortie = StreamController<LectureBoussole>(
    onListen: () async {
      messager.setMessageHandler(nomCanalBoussole, (message) async {
        // Un événement peut suivre la fin du flux (déjà en file).
        if (sortie.isClosed) return null;
        if (message == null) {
          await sortie.close();
          return null;
        }
        try {
          sortie.add(
            LectureBoussole.depuisEvenement(codec.decodeEnvelope(message)),
          );
        } on PlatformException {
          sortie.add(LectureBoussole.indisponible);
        }
        return null;
      });
      try {
        await methodes.invokeMethod<void>(
          'listen',
          latitude == null || longitude == null
              ? null
              : {'latitude': latitude, 'longitude': longitude},
        );
      } catch (_) {
        if (!sortie.isClosed) sortie.add(LectureBoussole.indisponible);
      }
    },
    onCancel: () async {
      messager.setMessageHandler(nomCanalBoussole, null);
      try {
        await methodes.invokeMethod<void>('cancel');
      } catch (_) {
        // Rien à arrêter.
      }
    },
  );
  return sortie.stream;
}
