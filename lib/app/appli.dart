import 'package:flutter/material.dart';

import '../commun/largeur_page.dart';
import '../commun/plateforme.dart';
import '../langues/genere/textes.dart';
import '../langues/langues_proposees.dart';
import '../theme/theme.dart';
import 'ecran_demarrage.dart';
import 'langue_appli.dart';
import 'preferences_appli.dart';
import 'textes_accueil.dart';

/// Textes de l'appli ([Textes]) et de Flutter (calendrier, « Annuler »,
/// menus copier / coller, page « Licences », annonces de TalkBack).
const List<LocalizationsDelegate<dynamic>> traductionsAppli =
    Textes.localizationsDelegates;

class AppliPhanelie extends StatefulWidget {
  const AppliPhanelie({
    super.key,
    this.web = surLeWeb,
    this.traductions = traductionsAppli,
  });

  /// Version web : appli centrée dans une grande fenêtre.
  final bool web;

  /// Remplacées dans les tests.
  final List<LocalizationsDelegate<dynamic>> traductions;

  @override
  State<AppliPhanelie> createState() => _AppliPhanelieState();
}

class _AppliPhanelieState extends State<AppliPhanelie> {
  final PreferencesAppli _prefs = PreferencesAppli.instance;
  final LangueAppli _langue = LangueAppli.instance;

  @override
  void initState() {
    super.initState();
    _prefs.charger();
  }

  @override
  Widget build(BuildContext context) {
    // Par défaut, le thème et la langue suivent les réglages du téléphone.
    return ListenableBuilder(
      listenable: Listenable.merge([_prefs.theme, _langue]),
      builder: (context, _) => MaterialApp(
        title: nomAppli,
        locale: localeDe(_langue.actuelle),
        supportedLocales: [for (final l in _langue.disponibles) localeDe(l)],
        localizationsDelegates: widget.traductions,
        theme: themeJour,
        darkTheme: themeNuit,
        themeMode: modeTheme(_prefs.theme.value),
        builder: widget.web
            ? (_, enfant) => CadreGrandEcran(child: enfant!)
            : null,
        home: const EcranDemarrage(),
      ),
    );
  }
}
