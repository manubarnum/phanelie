import 'package:flutter/material.dart';

import '../commun/barre_outil.dart';
import '../commun/largeur_page.dart';
import '../commun/mots_entiers.dart';
import '../commun/plateforme.dart';
import '../langues/langues.dart';
import '../theme/theme.dart';
import 'langue_appli.dart';
import 'textes_accueil.dart';

/// Politique de confidentialité, propre à chaque version (Android ou web).
class EcranConfidentialite extends StatelessWidget {
  const EcranConfidentialite({super.key, this.web = surLeWeb});

  final bool web;

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    final t = context.textes;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: hauteurBarre(context),
        title: TitreBarre(t.confidentialiteTitreCourt),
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
              child: MotsEntiers(
                child: Text(t.confidentialiteTitre, style: s.titreEcran),
              ),
            ),
            Text(dateConfidentialite(t, web: web), style: s.legende),
            if (!web)
              Padding(
                padding: const EdgeInsets.only(top: espace8),
                child: SelectableText(introConfidentialite(t), style: s.corps),
              ),
            for (final (titre, paragraphes) in sectionsConfidentialite(
              t,
              web: web,
              signalement: LangueAppli.instance.reglable,
            )) ...[
              Padding(
                padding: const EdgeInsets.only(top: espace16, bottom: espace4),
                child: Semantics(
                  header: true,
                  child: MotsEntiers(child: Text(titre, style: s.sousTitre)),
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
