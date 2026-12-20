import 'package:flutter/material.dart';

import '../theme/theme.dart';
import 'ecran_demarrage.dart';
import 'preferences_appli.dart';
import 'textes_accueil.dart';

class AppliPhanelie extends StatefulWidget {
  const AppliPhanelie({super.key});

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
        theme: themeJour,
        darkTheme: themeNuit,
        themeMode: modeTheme(choix),
        home: const EcranDemarrage(),
      ),
    );
  }
}
