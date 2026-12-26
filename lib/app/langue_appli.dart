import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../commun/cles_preferences.dart';
import '../commun/format_nombres.dart';
import '../langues/genere/textes.dart';
import '../langues/langues_proposees.dart';
import '../natif/canal_langue.dart';
import 'page_io.dart' if (dart.library.js_interop) 'page_web.dart';

/// Langue de l'appli : par défaut celle du téléphone ou du navigateur, sinon
/// celle choisie dans « À propos ». Prévient quand elle change.
///
/// Le choix est gardé par Android 13 et plus, pour rester le même que dans
/// les réglages du téléphone ; ailleurs, dans les préférences de l'appli.
class LangueAppli extends ChangeNotifier with WidgetsBindingObserver {
  LangueAppli._();

  static final LangueAppli instance = LangueAppli._();

  /// Langues proposées ; remplacées dans les tests.
  @visibleForTesting
  List<Langue> langues = languesTraduites;

  /// Textes d'une langue, hors de l'écran ; remplacés dans les tests.
  @visibleForTesting
  Textes Function(Langue langue) lireTextes = _textes;

  static Textes _textes(Langue l) => lookupTextes(localeDe(l));

  bool _charge = false;
  bool _parAndroid = false;
  String? _adresse;
  Langue? _choix;

  List<Langue> get disponibles => langues;

  /// Faux tant qu'il n'y a qu'une langue : le réglage est masqué.
  bool get reglable => langues.length > 1;

  /// Langue choisie ; `null` : comme le téléphone.
  Langue? get choix => _choix;

  Langue get actuelle => langueAAfficher(
    adresse: _adresse,
    choix: _choix,
    appareil: WidgetsBinding.instance.platformDispatcher.locales,
    disponibles: langues,
  );

  Textes textesDe(Langue langue) => lireTextes(langue);

  Future<void> charger() async {
    if (_charge || !reglable) return;
    _charge = true;
    WidgetsBinding.instance.addObserver(this);
    _adresse = langueDeLAdresse();
    final parAndroid = await lireLangueAndroid();
    if (parAndroid != null) {
      _parAndroid = true;
      _retenir(parAndroid);
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      _retenir(prefs.getString(ClesPreferences.langueChoix));
    } catch (_) {
      // Préférences illisibles : langue du téléphone.
      _retenir(null);
    }
  }

  void _retenir(String? code) {
    _choix = langueDeCode(code, langues);
    notifyListeners();
  }

  /// Affiche l'appli en [langue] (`null` : comme le téléphone), et s'en
  /// souvient.
  Future<void> choisir(Langue? langue) async {
    _adresse = null;
    retirerLangueDeLAdresse();
    _choix = langue;
    notifyListeners();
    if (await choisirLangueAndroid(langue?.name ?? '')) return;
    final prefs = await SharedPreferences.getInstance();
    if (langue == null) {
      await prefs.remove(ClesPreferences.langueChoix);
    } else {
      await prefs.setString(ClesPreferences.langueChoix, langue.name);
    }
  }

  /// La langue a changé dans les réglages du téléphone ou du navigateur :
  /// celle du système, ou celle de l'appli (Android 13 et plus).
  @override
  Future<void> didChangeLocales(List<Locale>? locales) async {
    if (_parAndroid) {
      if (await lireLangueAndroid() case final code?) return _retenir(code);
    }
    notifyListeners();
  }

  /// Pour les tests : oublie la lecture précédente.
  @visibleForTesting
  void reinitialiser() {
    if (_charge) WidgetsBinding.instance.removeObserver(this);
    _charge = _parAndroid = false;
    _adresse = _choix = null;
    langues = languesTraduites;
    lireTextes = _textes;
  }
}
