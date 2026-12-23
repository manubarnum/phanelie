import 'package:flutter/material.dart';

import '../commun/barre_outil.dart';
import '../commun/format_nombres.dart';
import '../commun/largeur_page.dart';
import '../commun/logo_phanelie.dart';
import '../commun/plateforme.dart';
import '../theme/theme.dart';
import 'ecran_confidentialite.dart';
import 'preferences_appli.dart';
import 'textes_accueil.dart';

String libelleTheme(ChoixTheme c, {bool web = surLeWeb}) => switch (c) {
  ChoixTheme.systeme when web => 'Comme le système',
  ChoixTheme.systeme => 'Comme le téléphone',
  ChoixTheme.jour => 'Jour (carnet)',
  ChoixTheme.nuit => 'Nuit (chambre noire)',
};

/// À propos : présentation, thème, contact, code source, politique de
/// confidentialité et licences.
class EcranAPropos extends StatelessWidget {
  const EcranAPropos({super.key, this.web = surLeWeb});

  final bool web;

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    final prefs = PreferencesAppli.instance;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: hauteurBarre(context),
        title: const Text('À propos'),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: margesLecture(
            context,
            const EdgeInsets.fromLTRB(espace16, espace16, espace16, espace32),
          ),
          children: [
            Semantics(header: true, child: const LogoPhanelie()),
            const SizedBox(height: espace8),
            Text(accroche, style: s.annotation),
            Text('Version ${versionAffichee(web: web)}', style: s.legende),
            const SizedBox(height: espace16),
            for (final p in paragraphesAPropos(web: web))
              Padding(
                padding: const EdgeInsets.only(bottom: espace8),
                child: Text(p, style: s.corps),
              ),
            _Titre('Contact'),
            SelectableText(adresseContact, style: s.corps),
            _Titre('Code source'),
            SelectableText(adresseDepot, style: s.corps),
            _Titre('Thème'),
            ValueListenableBuilder<ChoixTheme>(
              valueListenable: prefs.theme,
              builder: (context, choix, _) => RadioGroup<ChoixTheme>(
                groupValue: choix,
                onChanged: (c) {
                  if (c != null) prefs.choisirTheme(c);
                },
                child: Column(
                  children: [
                    for (final c in ChoixTheme.values)
                      RadioListTile<ChoixTheme>(
                        contentPadding: EdgeInsets.zero,
                        value: c,
                        title: Text(libelleTheme(c, web: web), style: s.corps),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: espace16),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(zoneTactileMin, zoneTactileMin),
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => EcranConfidentialite(web: web),
                  ),
                ),
                icon: const Icon(Icons.privacy_tip_outlined),
                label: const Text(titreConfidentialite),
              ),
            ),
            const SizedBox(height: espace12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(zoneTactileMin, zoneTactileMin),
                ),
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: nomAppli,
                  applicationVersion: versionAffichee(web: web),
                  applicationIcon: const Padding(
                    padding: EdgeInsets.all(espace8),
                    child: LogoPhanelie(hauteur: 48, iconeSeule: true),
                  ),
                  applicationLegalese:
                      'Licence MIT$espaceInsecable— Association Spiphoto',
                ),
                icon: const Icon(Icons.description_outlined),
                label: const Text('Licences'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Titre extends StatelessWidget {
  const _Titre(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: espace16, bottom: espace4),
    child: Semantics(
      header: true,
      child: Text(texte, style: context.styles.sousTitre),
    ),
  );
}
