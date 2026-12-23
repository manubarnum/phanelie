import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:phanelie/calcul/lieux.dart';
import 'package:phanelie/outils/heure_doree/service_lieu.dart';

final _position = Position(
  latitude: 49.4827,
  longitude: 1.7141,
  timestamp: DateTime(2026, 12, 23),
  accuracy: 0,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

void main() {
  Future<ResultatPosition> echec(Object erreur) =>
      positionNavigateur(demander: () => Future.error(erreur));

  test('position obtenue', () async {
    final r = await positionNavigateur(demander: () async => _position);
    expect(r.etat, EtatPosition.obtenue);
    expect(r.lieu!.estPosition, isTrue);
    expect(r.lieu!.latitude, closeTo(49.48, 0.005));
  });

  test(
    'refus : réglages du navigateur ; tout autre échec : introuvable',
    () async {
      expect(
        (await echec(const PermissionDeniedException('non'))).etat,
        EtatPosition.refuseeDefinitivement,
      );
      for (final e in [
        const PositionUpdateException('introuvable'),
        TimeoutException('trop long'),
        UnsupportedError('absent'),
      ]) {
        final r = await echec(e);
        expect(r.etat, EtatPosition.indisponible, reason: '$e');
        expect(r.lieu, isNull);
      }
    },
  );

  testWidgets('visiteur qui ne répond pas : introuvable après 60 s, réponse '
      'tardive ignorée', (tester) async {
    final reponse = Completer<Position>();
    ResultatPosition? r;
    unawaited(
      positionNavigateur(demander: () => reponse.future).then((v) => r = v),
    );
    await tester.pump(const Duration(seconds: 59));
    expect(r, isNull);
    await tester.pump(const Duration(seconds: 1));
    expect(r?.etat, EtatPosition.indisponible);
    reponse.completeError(const PermissionDeniedException('trop tard'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
