import 'package:flutter/material.dart';

import '../commun/barre_outil.dart';
import '../commun/format_nombres.dart';
import '../commun/largeur_page.dart';
import '../commun/logo_phanelie.dart';
import '../commun/mots_entiers.dart';
import '../commun/plateforme.dart';
import '../langues/langues.dart';
import '../langues/langues_proposees.dart';
import '../theme/theme.dart';
import 'ecran_confidentialite.dart';
import 'langue_appli.dart';
import 'mention_a_relire.dart';
import 'preferences_appli.dart';
import 'textes_accueil.dart';

String libelleTheme(Textes t, ChoixTheme c, {bool web = surLeWeb}) =>
    switch (c) {
      ChoixTheme.systeme when web => t.themeSysteme,
      ChoixTheme.systeme => t.themeTelephone,
      ChoixTheme.jour => t.themeJour,
      ChoixTheme.nuit => t.themeNuit,
    };

List<String> paragraphesAPropos(Textes t, {bool web = surLeWeb}) => [
  t.aProposPresentation,
  web ? t.aProposAssociationWeb : t.aProposAssociation,
  t.aProposCodeLibre,
];

/// À propos : présentation, thème, langue, contact, code source, politique de
/// confidentialité et licences.
class EcranAPropos extends StatelessWidget {
  const EcranAPropos({super.key, this.web = surLeWeb});

  final bool web;

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    final t = context.textes;
    final prefs = PreferencesAppli.instance;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: hauteurBarre(context),
        title: TitreBarre(t.aProposTitre),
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
            Text(t.accroche, style: s.annotation),
            Text(
              t.aProposVersion(version: versionAffichee(web: web)),
              style: s.legende,
            ),
            const SizedBox(height: espace16),
            for (final p in paragraphesAPropos(t, web: web))
              Padding(
                padding: const EdgeInsets.only(bottom: espace8),
                child: Text(p, style: s.corps),
              ),
            _Titre(t.aProposContact),
            SelectableText(adresseContact, style: s.corps),
            _Titre(t.aProposCodeSource),
            SelectableText(adresseDepot, style: s.corps),
            _Titre(t.aProposTheme),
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
                        title: MotsEntiers(
                          child: Text(
                            libelleTheme(t, c, web: web),
                            style: s.corps,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (LangueAppli.instance.reglable) ...[
              _Titre(t.aProposLangue),
              _ChoixLangue(web: web),
              MentionARelire(ecran: t.aProposTitre),
            ],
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
                label: Text(t.confidentialiteTitre),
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
                  applicationLegalese: t.licencesMention,
                ),
                icon: const Icon(Icons.description_outlined),
                label: Text(t.licencesTitre),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// « Comme le téléphone », puis chaque langue, écrite dans sa langue.
class _ChoixLangue extends StatelessWidget {
  const _ChoixLangue({required this.web});

  final bool web;

  @override
  Widget build(BuildContext context) {
    final t = context.textes;
    final langue = LangueAppli.instance;
    return ListenableBuilder(
      listenable: langue,
      builder: (context, _) => RadioGroup<Langue?>(
        groupValue: langue.choix,
        onChanged: langue.choisir,
        child: Column(
          children: [
            for (final l in <Langue?>[null, ...langue.disponibles])
              RadioListTile<Langue?>(
                contentPadding: EdgeInsets.zero,
                value: l,
                title: MotsEntiers(
                  child: Text.rich(
                    l == null
                        ? TextSpan(
                            text: web ? t.langueNavigateur : t.langueTelephone,
                          )
                        : TextSpan(
                            text: langue.textesDe(l).langueNom,
                            // Lu par TalkBack avec l'accent de la langue.
                            locale: localeDe(l),
                          ),
                    style: context.styles.corps,
                  ),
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
      child: MotsEntiers(child: Text(texte, style: context.styles.sousTitre)),
    ),
  );
}
