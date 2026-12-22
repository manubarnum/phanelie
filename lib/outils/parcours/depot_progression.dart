import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../calcul/parcours.dart';
import '../../commun/cles_preferences.dart';
import '../../commun/lecture_memorisee.dart';

/// Progression du parcours, enregistrée sur le téléphone à chaque
/// changement. Une valeur illisible donne une progression vide.
class DepotProgression {
  DepotProgression._();

  static final DepotProgression instance = DepotProgression._();

  final ValueNotifier<ProgressionParcours> progression =
      ValueNotifier<ProgressionParcours>(const ProgressionParcours());

  bool _charge = false;
  late LectureMemorisee<void> _lecture = LectureMemorisee(_lire);

  bool get charge => _charge;

  /// Accès aux préférences, remplaçable dans les tests (échec simulé).
  @visibleForTesting
  Future<SharedPreferences> Function() lirePreferences =
      SharedPreferences.getInstance;

  /// Lit la progression enregistrée, une seule fois. Toute modification
  /// attend cette lecture : rien d'enregistré n'est écrasé. Une lecture en
  /// échec est oubliée : la suivante relit, sinon plus rien ne serait
  /// enregistré jusqu'au redémarrage.
  Future<void> charger() => _lecture();

  Future<void> _lire() async {
    final prefs = await lirePreferences();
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
    progression.value = lue;
    _charge = true;
  }

  /// Remplace la progression et l'enregistre.
  Future<void> enregistrer(ProgressionParcours p) async {
    await charger();
    if (p == progression.value) return;
    progression.value = p;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      ClesPreferences.parcoursProgression,
      jsonEncode(p.versJson()),
    );
  }

  /// Applique [changement] à la progression courante, une fois celle-ci
  /// lue, et l'enregistre.
  Future<void> modifier(
    ProgressionParcours Function(ProgressionParcours) changement,
  ) async {
    await charger();
    await enregistrer(changement(progression.value));
  }

  /// Pour les tests : oublie la lecture précédente.
  @visibleForTesting
  void reinitialiser() {
    _lecture = LectureMemorisee(_lire);
    _charge = false;
    lirePreferences = SharedPreferences.getInstance;
    progression.value = const ProgressionParcours();
  }
}
