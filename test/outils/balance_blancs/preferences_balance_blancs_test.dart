import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/cles_preferences.dart';
import 'package:phanelie/outils/balance_blancs/preferences_balance_blancs.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final prefs = PreferencesBalanceBlancs.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    prefs.reinitialiser();
  });

  test('premier score : record, arrondi et mémorisé', () async {
    expect(await prefs.proposerScore(12.6), isTrue);
    expect(prefs.meilleurScore.value, 13);
    final stocke = (await SharedPreferences.getInstance()).getInt(
      ClesPreferences.balanceBlancsMeilleurScoreDefi,
    );
    expect(stocke, 13);
  });

  test('D14 : record seulement s’il est strictement inférieur', () async {
    await prefs.proposerScore(13);
    expect(await prefs.proposerScore(12.9), isFalse); // arrondi : 13
    expect(await prefs.proposerScore(20), isFalse);
    expect(prefs.meilleurScore.value, 13);
    expect(await prefs.proposerScore(8), isTrue);
    expect(prefs.meilleurScore.value, 8);
  });

  test('préférence illisible : aucun meilleur score, aucune exception '
      '(E10)', () async {
    SharedPreferences.setMockInitialValues({
      ClesPreferences.balanceBlancsMeilleurScoreDefi: 'abîmée',
    });
    await prefs.charger();
    expect(prefs.meilleurScore.value, isNull);
    // Le score suivant s'enregistre par-dessus.
    expect(await prefs.proposerScore(10), isTrue);
    expect(prefs.meilleurScore.value, 10);
  });

  test('relu au redémarrage', () async {
    SharedPreferences.setMockInitialValues({
      ClesPreferences.balanceBlancsMeilleurScoreDefi: 9,
    });
    await prefs.charger();
    expect(prefs.meilleurScore.value, 9);
  });
}
