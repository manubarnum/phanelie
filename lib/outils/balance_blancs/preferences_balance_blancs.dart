import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../calcul/balance_blancs.dart';
import '../../commun/cles_preferences.dart';

/// Préférences de l'outil Balance des blancs : le meilleur score du Défi
/// (écart moyen en mireds, arrondi ; le plus bas est le meilleur).
class PreferencesBalanceBlancs {
  PreferencesBalanceBlancs._();

  static final PreferencesBalanceBlancs instance = PreferencesBalanceBlancs._();

  /// Meilleur score, `null` avant la première partie complète.
  final ValueNotifier<int?> meilleurScore = ValueNotifier<int?>(null);

  bool _charge = false;

  Future<void> charger() async {
    if (_charge) return;
    final prefs = await SharedPreferences.getInstance();
    meilleurScore.value = prefs.getInt(
      ClesPreferences.balanceBlancsMeilleurScoreDefi,
    );
    _charge = true;
  }

  /// Enregistre [score] (arrondi) s'il bat strictement le meilleur ; vrai
  /// si c'est un record.
  Future<bool> proposerScore(double score) async {
    await charger();
    final arrondi = scoreMemorise(score);
    final actuel = meilleurScore.value;
    if (actuel != null && arrondi >= actuel) return false;
    meilleurScore.value = arrondi;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(ClesPreferences.balanceBlancsMeilleurScoreDefi, arrondi);
    return true;
  }

  /// Pour les tests : oublie la lecture précédente.
  @visibleForTesting
  void reinitialiser() {
    _charge = false;
    meilleurScore.value = null;
  }
}
