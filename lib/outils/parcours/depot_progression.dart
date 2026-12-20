import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../calcul/parcours.dart';
import '../../commun/cles_preferences.dart';

/// Progression du parcours, enregistrée sur le téléphone à chaque
/// changement. Une valeur illisible donne une progression vide.
class DepotProgression {
  DepotProgression._();

  static final DepotProgression instance = DepotProgression._();

  final ValueNotifier<ProgressionParcours> progression =
      ValueNotifier<ProgressionParcours>(const ProgressionParcours());

  bool _charge = false;

  bool get charge => _charge;

  Future<void> charger() async {
    if (_charge) return;
    final prefs = await SharedPreferences.getInstance();
    final texte = prefs.getString(ClesPreferences.parcoursProgression);
    var lue = const ProgressionParcours();
    if (texte != null) {
      try {
        final j = jsonDecode(texte);
        if (j is Map<String, dynamic>) lue = ProgressionParcours.depuisJson(j);
      } on FormatException {
        // JSON illisible : progression vide.
      }
    }
    // Une modification faite pendant la lecture l'emporte.
    if (!_charge) progression.value = lue;
    _charge = true;
  }

  /// Remplace la progression et l'enregistre.
  Future<void> enregistrer(ProgressionParcours p) async {
    _charge = true;
    if (p == progression.value) return;
    progression.value = p;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      ClesPreferences.parcoursProgression,
      jsonEncode(p.versJson()),
    );
  }

  /// Applique [changement] à la progression courante et l'enregistre.
  Future<void> modifier(
    ProgressionParcours Function(ProgressionParcours) changement,
  ) => enregistrer(changement(progression.value));

  /// Pour les tests : oublie la lecture précédente.
  @visibleForTesting
  void reinitialiser() {
    _charge = false;
    progression.value = const ProgressionParcours();
  }
}
