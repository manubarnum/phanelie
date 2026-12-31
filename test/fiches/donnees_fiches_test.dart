import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/commun/lecture_donnees.dart';
import 'package:phanelie/fiches/donnees_fiches.dart';

import '../commun/aide_widgets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'fiches illisibles au premier essai : « Réessayer » les relit',
    () async {
      premiereLectureEnEchec(cheminTextes(donneesFiches, Langue.fr));
      await expectLater(chargerFiches(Langue.fr), throwsA(isA<FlutterError>()));
      expect(await chargerFiches(Langue.fr), hasLength(10));
    },
  );
}
