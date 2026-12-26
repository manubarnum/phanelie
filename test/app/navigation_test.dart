import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/app/navigation.dart';
import 'package:phanelie/calcul/balance_blancs.dart';
import 'package:phanelie/calcul/developpement.dart';
import 'package:phanelie/calcul/identifiants.dart';
import 'package:phanelie/calcul/mesure_lumiere.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/calcul/prereglage.dart';
import 'package:phanelie/calcul/prise_de_vue.dart';
import 'package:phanelie/outils/balance_blancs/ecran_balance_blancs.dart';
import 'package:phanelie/outils/collimateurs/ecran_collimateurs.dart';
import 'package:phanelie/outils/developpement/ecran_developpement.dart';
import 'package:phanelie/outils/mesure_lumiere/ecran_mesure_lumiere.dart';
import 'package:phanelie/outils/prise_de_vue/ecran_prise_de_vue.dart';

import '../commun/aide_widgets.dart';

void main() {
  test('Défi : nombre de manches du préréglage, 5 sinon', () {
    final parcours = outilSeul(
      OutilId.balanceBlancs,
      prereglage: const Prereglage(
        modeBalanceBlancs: ModeBalanceBlancs.defi,
        manches: 3,
      ),
    );
    expect((parcours! as EcranBalanceBlancs).manches, 3);
    final seul = outilSeul(OutilId.balanceBlancs);
    expect((seul! as EcranBalanceBlancs).manches, manchesDefi);
  });

  test('Développement : étape d’ouverture du préréglage', () {
    final ecran = outilSeul(
      OutilId.developpement,
      prereglage: const Prereglage(
        etapeDeveloppement: EtapeDeveloppement.exposition,
      ),
    );
    expect((ecran! as EcranDeveloppement).etape, EtapeDeveloppement.exposition);
    expect(
      (outilSeul(OutilId.developpement)! as EcranDeveloppement).etape,
      isNull,
    );
  });

  test('Collimateurs : mode d’ouverture du préréglage', () {
    final ecran = outilSeul(
      OutilId.collimateurs,
      prereglage: const Prereglage(
        modeCollimateurs: ModeCollimateurs.mouvement,
      ),
    );
    expect(
      (ecran! as EcranCollimateurs).prereglage!.modeCollimateurs,
      ModeCollimateurs.mouvement,
    );
    expect(
      (outilSeul(OutilId.collimateurs)! as EcranCollimateurs).prereglage,
      isNull,
    );
  });

  test('Mesure de la lumière : mode et photo du préréglage', () {
    final ecran = outilSeul(
      OutilId.mesureLumiere,
      prereglage: const Prereglage(
        modeMesureLumiere: ModeMesureLumiere.defi,
        sceneMesure: SceneMesureId.animalNoir,
      ),
    );
    final prereglage = (ecran! as EcranMesureLumiere).prereglage!;
    expect(prereglage.modeMesureLumiere, ModeMesureLumiere.defi);
    expect(prereglage.sceneMesure, SceneMesureId.animalNoir);
    expect(
      (outilSeul(OutilId.mesureLumiere)! as EcranMesureLumiere).prereglage,
      isNull,
    );
  });

  test('Prise de vue : origine « fiche » quand des réglages sont imposés', () {
    final fiche = outilSeul(
      OutilId.priseDeVue,
      prereglage: const Prereglage(vitesse: 6),
    );
    expect((fiche! as EcranPriseDeVue).origine, OrigineReglages.fiche);
    final seule = outilSeul(OutilId.priseDeVue);
    expect((seule! as EcranPriseDeVue).origine, isNull);
  });

  test('version web : seule la Prise de vue est réservée à Android', () {
    for (final o in OutilId.values) {
      final reserve = o == OutilId.priseDeVue;
      expect(outilReserveAndroid(o, web: true), reserve, reason: '$o');
      expect(outilDisponible(o, web: true), !reserve, reason: '$o');
      expect(outilReserveAndroid(o, web: false), isFalse, reason: '$o');
      expect(outilDisponible(o, web: false), isTrue, reason: '$o');
    }
  });
}
