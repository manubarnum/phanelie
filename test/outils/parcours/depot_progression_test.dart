import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/parcours.dart';
import 'package:phanelie/commun/cles_preferences.dart';
import 'package:phanelie/outils/parcours/depot_progression.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    DepotProgression.instance.reinitialiser();
  });

  test('première lecture des préférences en échec : la modification '
      'suivante relit, puis enregistre', () async {
    final depot = DepotProgression.instance;
    var essais = 0;
    depot.lirePreferences = () => essais++ == 0
        ? Future.error(Exception('stockage illisible'))
        : SharedPreferences.getInstance();
    await expectLater(depot.charger(), throwsException);
    expect(depot.charge, isFalse);

    await depot.modifier((p) => p.avecProfil(ProfilAppareil.telephone));
    expect(depot.charge, isTrue);
    expect(depot.progression.value.profil, ProfilAppareil.telephone);
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getString(ClesPreferences.parcoursProgression),
      contains('telephone'),
    );
  });
}
