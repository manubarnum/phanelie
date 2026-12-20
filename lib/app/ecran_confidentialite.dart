import 'package:flutter/material.dart';

import '../commun/barre_outil.dart';
import '../theme/theme.dart';
import 'textes_accueil.dart';

/// Politique de confidentialité, lisible hors ligne.
class EcranConfidentialite extends StatelessWidget {
  const EcranConfidentialite({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: hauteurBarre(context),
        title: const Text('Confidentialité'),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            espace16,
            espace16,
            espace16,
            espace32,
          ),
          children: [
            Semantics(
              header: true,
              child: Text(titreConfidentialite, style: s.titreEcran),
            ),
            Text(dateConfidentialite, style: s.legende),
            for (final (titre, paragraphes) in sectionsConfidentialite) ...[
              Padding(
                padding: const EdgeInsets.only(top: espace16, bottom: espace4),
                child: Semantics(
                  header: true,
                  child: Text(titre, style: s.sousTitre),
                ),
              ),
              for (final p in paragraphes)
                Padding(
                  padding: const EdgeInsets.only(bottom: espace8),
                  child: SelectableText(p, style: s.corps),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
