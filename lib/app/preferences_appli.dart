import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../commun/cles_preferences.dart';
import 'langue_appli.dart';

/// Thème choisi dans « À propos ».
enum ChoixTheme { systeme, jour, nuit }

ThemeMode modeTheme(ChoixTheme c) => switch (c) {
  ChoixTheme.systeme => ThemeMode.system,
  ChoixTheme.jour => ThemeMode.light,
  ChoixTheme.nuit => ThemeMode.dark,
};

/// Préférences générales : thème et premier lancement.
class PreferencesAppli {
  PreferencesAppli._();

  static final PreferencesAppli instance = PreferencesAppli._();

  /// Par défaut, le thème suit le réglage du téléphone.
  final ValueNotifier<ChoixTheme> theme = ValueNotifier(ChoixTheme.systeme);

  /// Les deux portes ont déjà été montrées ; null tant que rien n'est lu.
  final ValueNotifier<bool?> premierLancementFait = ValueNotifier(null);

  bool _charge = false;

  /// Accès aux préférences, remplaçable dans les tests (échec simulé).
  @visibleForTesting
  Future<SharedPreferences> Function() lirePreferences =
      SharedPreferences.getInstance;

  Future<void> charger() async {
    if (_charge) return;
    _charge = true;
    // Avant de quitter l'écran d'attente : pas d'accueil dans une langue,
    // puis dans une autre.
    await LangueAppli.instance.charger();
    try {
      final prefs = await lirePreferences();
      final nom = prefs.getString(ClesPreferences.themeChoix);
      theme.value = ChoixTheme.values.firstWhere(
        (c) => c.name == nom,
        orElse: () => ChoixTheme.systeme,
      );
      premierLancementFait.value ??=
          prefs.getBool(ClesPreferences.accueilPremierLancementFait) ?? false;
    } catch (_) {
      // Préférences illisibles : thème du téléphone, et les deux portes
      // plutôt qu'un chargement sans fin.
      premierLancementFait.value ??= false;
    }
  }

  Future<void> choisirTheme(ChoixTheme c) async {
    theme.value = c;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(ClesPreferences.themeChoix, c.name);
  }

  Future<void> marquerPremierLancement() async {
    premierLancementFait.value = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(ClesPreferences.accueilPremierLancementFait, true);
  }

  /// Pour les tests : oublie la lecture précédente.
  @visibleForTesting
  void reinitialiser() {
    _charge = false;
    lirePreferences = SharedPreferences.getInstance;
    theme.value = ChoixTheme.systeme;
    premierLancementFait.value = null;
  }
}
