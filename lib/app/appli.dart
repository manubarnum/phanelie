import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../commun/largeur_page.dart';
import '../commun/plateforme.dart';
import '../theme/theme.dart';
import 'ecran_demarrage.dart';
import 'preferences_appli.dart';
import 'textes_accueil.dart';

/// Langue de l'appli : les textes de Flutter (calendrier, « Annuler », menus
/// copier / coller, page « Licences », annonces de TalkBack) sont en
/// français, et les dates se saisissent en jj/mm/aaaa.
const Locale langueAppli = Locale('fr', 'FR');

/// Traductions des textes de Flutter, pour [langueAppli].
const List<LocalizationsDelegate<dynamic>> traductionsAppli =
    GlobalMaterialLocalizations.delegates;

class AppliPhanelie extends StatefulWidget {
  const AppliPhanelie({super.key, this.web = surLeWeb});

  /// Version web : appli centrée dans une grande fenêtre.
  final bool web;

  @override
  State<AppliPhanelie> createState() => _AppliPhanelieState();
}

class _AppliPhanelieState extends State<AppliPhanelie> {
  final PreferencesAppli _prefs = PreferencesAppli.instance;

  @override
  void initState() {
    super.initState();
    _prefs.charger();
  }

  @override
  Widget build(BuildContext context) {
    // Par défaut, le thème suit le réglage du téléphone.
    return ValueListenableBuilder<ChoixTheme>(
      valueListenable: _prefs.theme,
      builder: (context, choix, _) => MaterialApp(
        title: nomAppli,
        locale: langueAppli,
        supportedLocales: const [langueAppli],
        localizationsDelegates: traductionsAppli,
        theme: themeJour,
        darkTheme: themeNuit,
        themeMode: modeTheme(choix),
        builder: widget.web
            ? (_, enfant) => CadreGrandEcran(child: enfant!)
            : null,
        home: const EcranDemarrage(),
      ),
    );
  }
}
