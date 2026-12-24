import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/balance_blancs.dart';
import 'package:phanelie/calcul/capteurs.dart';
import 'package:phanelie/calcul/developpement.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/mesure_lumiere.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/calcul/prereglage.dart';
import 'package:phanelie/calcul/raw.dart';

void main() {
  test('lit tous les champs', () {
    final p = Prereglage.depuisJson({
      'ouverture': 15,
      'vitesse': 9,
      'iso': 0,
      'filtreNd': 30,
      'mode': 'libre',
      'verrouille': 'iso',
      'reference': {'ouverture': 15, 'vitesse': 15, 'iso': 0},
      'capteur': 'apscNikon',
      'focaleEqMm': 85,
      'distanceM': 2.5,
      'grossissement': 1,
      'faireLePointHyperfocale': true,
      'sceneK': 3200,
      'reglageK': 5500,
      'modeBalanceBlancs': 'defi',
      'manches': 3,
      'etapeRaw': 'matriceBayer',
      'etapeDeveloppement': 'exposition',
      'modeCollimateurs': 'mouvement',
      'modeMesureLumiere': 'defi',
      'sceneMesure': 'animalNoir',
    });
    expect((p.ouverture, p.vitesse, p.iso, p.filtreNd), (15, 9, 0, 30));
    expect(p.mode, ModeExposition.libre);
    expect(p.verrouille, Reglage.iso);
    expect(p.reference, const Exposition(15, 15, 0));
    expect(p.capteur, CapteurId.apscNikon);
    // Un entier JSON est accepté pour un réel.
    expect((p.focaleEqMm, p.distanceM, p.grossissement), (85.0, 2.5, 1.0));
    expect(p.faireLePointHyperfocale, isTrue);
    expect((p.sceneK, p.reglageK), (3200, 5500));
    expect(p.modeBalanceBlancs, ModeBalanceBlancs.defi);
    expect(p.manches, 3);
    expect(p.etapeRaw, EtapeRaw.matriceBayer);
    expect(p.etapeDeveloppement, EtapeDeveloppement.exposition);
    expect(p.modeCollimateurs, ModeCollimateurs.mouvement);
    expect(p.modeMesureLumiere, ModeMesureLumiere.defi);
    expect(p.sceneMesure, SceneMesureId.animalNoir);
  });

  test('champs absents → null', () {
    final p = Prereglage.depuisJson(const {});
    expect(p.ouverture, isNull);
    expect(p.mode, isNull);
    expect(p.reference, isNull);
    expect(p.focaleEqMm, isNull);
    expect(p.manches, isNull);
    expect(p.etapeDeveloppement, isNull);
    expect(p.modeCollimateurs, isNull);
    expect(p.modeMesureLumiere, isNull);
    expect(p.sceneMesure, isNull);
  });

  test('type faux, enum inconnu ou référence incomplète → FormatException', () {
    for (final j in <Map<String, dynamic>>[
      {'ouverture': 6.5},
      {'vitesse': '1/250'},
      {'distanceM': '2'},
      {'mode': 'automatique'},
      {'mode': 1},
      {'capteur': 'apsc'},
      {'manches': '3'},
      {'etapeDeveloppement': 'contraste'},
      {'modeCollimateurs': 'auto'},
      {'modeMesureLumiere': 'spot'},
      {'sceneMesure': 'plage'},
      {'reference': 15},
      {
        'reference': {'ouverture': 15},
      },
    ]) {
      expect(
        () => Prereglage.depuisJson(j),
        throwsFormatException,
        reason: '$j',
      );
    }
  });
}
