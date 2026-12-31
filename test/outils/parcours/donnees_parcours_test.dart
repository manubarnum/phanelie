import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/identifiants.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/commun/lecture_donnees.dart';
import 'package:phanelie/outils/parcours/donnees_parcours.dart';
import 'package:phanelie/outils/parcours/textes_parcours.dart';

import '../../commun/aide_widgets.dart';
import '../../commun/donnees_reelles.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'parcours illisible au premier essai : « Réessayer » le relit',
    () async {
      premiereLectureEnEchec(cheminTextes(donneesParcours, Langue.fr));
      await expectLater(
        chargerDonneesParcours(Langue.fr),
        throwsA(isA<FlutterError>()),
      );
      final donnees = await chargerDonneesParcours(Langue.fr);
      expect(donnees.etapes, hasLength(12));
      expect(donnees.fiches, hasLength(10));
    },
  );

  test('bilan : toutes les fiches non vues pendant les étapes, et elles '
      'seules', () {
    final vues = {
      for (final e in etapesReelles())
        for (final d in e.decouvrir) ?d.fiche,
    };
    expect(fichesAExplorer, [
      for (final id in FicheSujetId.values)
        if (!vues.contains(id)) id,
    ]);
  });
}
