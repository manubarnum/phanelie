import 'package:flutter/material.dart';

import '../theme/theme.dart';
import 'ecran_provisoire.dart';

class AppliPhanelie extends StatelessWidget {
  const AppliPhanelie({super.key});

  @override
  Widget build(BuildContext context) {
    // Sans `themeMode`, le thème suit le réglage du téléphone.
    return MaterialApp(
      title: 'Phanélie',
      theme: themeJour,
      darkTheme: themeNuit,
      home: const EcranProvisoire(),
    );
  }
}
