import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/capteurs.dart';
import 'package:phanelie/commun/cles_preferences.dart';
import 'package:phanelie/outils/profondeur_champ/preferences_profondeur_champ.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final prefs = PreferencesProfondeurChamp.instance;
  setUp(prefs.reinitialiser);

  test('APS-C par défaut', () async {
    SharedPreferences.setMockInitialValues({});
    await prefs.charger();
    expect(prefs.capteur.value, CapteurId.apscNikon);
  });

  test('lit et écrit le nom du format', () async {
    SharedPreferences.setMockInitialValues({
      ClesPreferences.profondeurChampCapteur: 'micro43',
    });
    await prefs.charger();
    expect(prefs.capteur.value, CapteurId.micro43);
    await prefs.choisirCapteur(CapteurId.smartphone);
    final lu = await SharedPreferences.getInstance();
    expect(lu.getString(ClesPreferences.profondeurChampCapteur), 'smartphone');
  });

  test('format hors des pastilles : APS-C', () async {
    SharedPreferences.setMockInitialValues({
      ClesPreferences.profondeurChampCapteur: 'unPouce',
    });
    await prefs.charger();
    expect(prefs.capteur.value, CapteurId.apscNikon);
  });
}
