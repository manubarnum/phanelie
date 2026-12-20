import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../calcul/exposition.dart';
import '../../commun/cles_preferences.dart';

/// Préférences de l'outil Exposition : seul le pas est mémorisé. Lues à la
/// première ouverture de l'outil, pas au démarrage de l'appli.
class PreferencesExposition {
  PreferencesExposition._();

  static final PreferencesExposition instance = PreferencesExposition._();

  /// Pas des réglages : 1 IL par défaut.
  final ValueNotifier<Pas> pas = ValueNotifier<Pas>(Pas.unIL);

  /// Vrai dès que le pas est connu : lu, ou choisi par l'utilisateur.
  bool _charge = false;

  Future<void> charger() async {
    if (_charge) return;
    final prefs = await SharedPreferences.getInstance();
    // Un choix fait pendant la lecture l'emporte sur la valeur lue.
    if (_charge) return;
    final nom = prefs.getString(ClesPreferences.expositionPas);
    pas.value = Pas.values.firstWhere(
      (p) => p.name == nom,
      orElse: () => Pas.unIL,
    );
    _charge = true;
  }

  Future<void> choisirPas(Pas nouveau) async {
    _charge = true;
    pas.value = nouveau;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(ClesPreferences.expositionPas, nouveau.name);
  }

  /// Pour les tests : oublie la lecture précédente.
  @visibleForTesting
  void reinitialiser() {
    _charge = false;
    pas.value = Pas.unIL;
  }
}
