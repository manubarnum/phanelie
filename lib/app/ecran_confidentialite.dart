import 'package:flutter/material.dart';

import '../commun/barre_outil.dart';
import '../commun/largeur_page.dart';
import '../commun/plateforme.dart';
import '../langues/genere/textes.dart';
import '../theme/theme.dart';
import 'textes_accueil.dart';

/// Politique de confidentialité, propre à chaque version (Android ou web).
class EcranConfidentialite extends StatelessWidget {
  const EcranConfidentialite({super.key, this.web = surLeWeb});

  final bool web;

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
          padding: margesLecture(
            context,
            const EdgeInsets.fromLTRB(espace16, espace16, espace16, espace32),
          ),
          children: [
            Semantics(
              header: true,
              child: Text(
                Textes.of(context).confidentialiteTitre,
                style: s.titreEcran,
              ),
            ),
            Text(dateConfidentialite(web: web), style: s.legende),
            for (final (titre, paragraphes) in sectionsConfidentialite(
              web: web,
            )) ...[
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
