import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/outils/parcours/donnees_parcours.dart';

import '../../commun/aide_widgets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'parcours illisible au premier essai : « Réessayer » le relit',
    () async {
      premiereLectureEnEchec(cheminParcours);
      await expectLater(chargerDonneesParcours(), throwsA(isA<FlutterError>()));
      final donnees = await chargerDonneesParcours();
      expect(donnees.etapes, hasLength(12));
      expect(donnees.fiches, hasLength(9));
    },
  );
}
