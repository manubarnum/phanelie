import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/commun/cles_preferences.dart';
import 'package:phanelie/outils/exposition/preferences_exposition.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final prefs = PreferencesExposition.instance;
  setUp(prefs.reinitialiser);

  test('1 IL par défaut', () async {
    SharedPreferences.setMockInitialValues({});
    await prefs.charger();
    expect(prefs.pas.value, Pas.unIL);
  });

  test('lit et écrit le nom du pas', () async {
    SharedPreferences.setMockInitialValues({
      ClesPreferences.expositionPas: 'tiersIL',
    });
    await prefs.charger();
    expect(prefs.pas.value, Pas.tiersIL);
    await prefs.choisirPas(Pas.unIL);
    final lu = await SharedPreferences.getInstance();
    expect(lu.getString(ClesPreferences.expositionPas), 'unIL');
  });

  test('valeur inconnue : 1 IL', () async {
    SharedPreferences.setMockInitialValues({
      ClesPreferences.expositionPas: 'autre',
    });
    await prefs.charger();
    expect(prefs.pas.value, Pas.unIL);
  });
}
