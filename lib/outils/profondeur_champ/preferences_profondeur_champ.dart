import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../calcul/capteurs.dart';
import '../../commun/cles_preferences.dart';

/// Formats proposés en pastilles par l'outil Profondeur de champ.
const List<CapteurId> formatsProfondeurChamp = [
  CapteurId.pleinFormat,
  CapteurId.apscNikon,
  CapteurId.micro43,
  CapteurId.smartphone,
];

/// Préférences de l'outil Profondeur de champ : seul le format est mémorisé.
class PreferencesProfondeurChamp {
  PreferencesProfondeurChamp._();

  static final PreferencesProfondeurChamp instance =
      PreferencesProfondeurChamp._();

  /// Format choisi : APS-C par défaut.
  final ValueNotifier<CapteurId> capteur = ValueNotifier<CapteurId>(
    CapteurId.apscNikon,
  );

  /// Vrai dès que le format est connu : lu, ou choisi par l'utilisateur.
  bool _charge = false;

  bool get charge => _charge;

  Future<void> charger() async {
    if (_charge) return;
    final prefs = await SharedPreferences.getInstance();
    // Un choix fait pendant la lecture l'emporte sur la valeur lue.
    if (_charge) return;
    final nom = prefs.getString(ClesPreferences.profondeurChampCapteur);
    capteur.value = formatsProfondeurChamp.firstWhere(
      (id) => id.name == nom,
      orElse: () => CapteurId.apscNikon,
    );
    _charge = true;
  }

  Future<void> choisirCapteur(CapteurId id) async {
    _charge = true;
    capteur.value = id;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(ClesPreferences.profondeurChampCapteur, id.name);
  }

  /// Pour les tests : oublie la lecture précédente.
  @visibleForTesting
  void reinitialiser() {
    _charge = false;
    capteur.value = CapteurId.apscNikon;
  }
}
