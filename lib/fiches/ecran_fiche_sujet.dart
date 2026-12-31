import 'package:flutter/material.dart';

import '../app/navigation.dart';
import '../app/signalement.dart';
import '../calcul/fiches.dart';
import '../calcul/scenes_3d.dart';
import '../commun/barre_outil.dart';
import '../commun/format_nombres.dart';
import '../commun/largeur_page.dart';
import '../commun/mots_entiers.dart';
import '../commun/photo_illustration.dart';
import '../commun/plateforme.dart';
import '../langues/etat_langue.dart';
import '../langues/langues.dart';
import '../langues/textes_calcul.dart';
import '../outils/scenes_3d/ecran_scene.dart';
import '../outils/scenes_3d/textes_scenes_3d.dart';
import '../outils/scenes_3d/vue_scene.dart';
import '../theme/theme.dart';
import 'ecran_liste_fiches.dart';
import 'icone_mode_scene.dart';
import 'mise_en_valeur.dart';
import 'photos_fiches.dart';

/// Écran générique d'une fiche « Par sujet » : tout son contenu vient des
/// données, aucune fiche n'a de code propre.
class EcranFicheSujet extends StatelessWidget {
  const EcranFicheSujet({
    super.key,
    required this.fiche,
    required this.fiches,
    this.web = surLeWeb,
  });

  final FicheSujet fiche;

  /// Toutes les fiches, pour suivre les liens entre fiches.
  final List<FicheSujet> fiches;

  /// Version web : les essais d'un outil réservé à Android sont masqués.
  final bool web;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final mode = fiche.modeScene;
    final essais = fiche.essais.where(
      (e) => !outilReserveAndroid(e.outil, web: web),
    );
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: hauteurBarre(context),
        backgroundColor: c.fond,
        foregroundColor: c.textePrincipal,
        title: TitreBarre(fiche.titre),
      ),
      body: SafeArea(
        child: ListView(
          padding: margesLecture(context, const EdgeInsets.all(espace16)),
          children: [
            for (final photo in photosFiches[fiche.id] ?? const [])
              Padding(
                padding: const EdgeInsets.only(bottom: espace8),
                child: VuePhotoIllustration(photo),
              ),
            _Titre(context.textes.ficheObjectif),
            _Paragraphe(fiche.objectif),
            if (mode != null) ...[
              _Titre(context.textes.ficheBoitier),
              _SurVotreBoitier(mode),
            ],
            _Titre(context.textes.ficheReglages),
            for (final jeu in fiche.reglages) _TableauReglages(jeu),
            if (fiche.pourquoi.isNotEmpty) ...[
              _Titre(context.textes.fichePourquoi),
              for (final p in fiche.pourquoi) _Point(p, fiches: fiches),
            ],
            if (fiche.pieges.isNotEmpty) ...[
              _Titre(context.textes.fichePieges),
              for (final p in fiche.pieges) _Point(p, fiches: fiches),
            ],
            if (fiche.variantes.isNotEmpty) ...[
              _Titre(context.textes.ficheVariantes),
              for (final p in fiche.variantes) _Point(p, fiches: fiches),
            ],
            if (essais.isNotEmpty) ...[
              _Titre(context.textes.ficheEssayer),
              for (final e in essais)
                Padding(
                  padding: const EdgeInsets.only(bottom: espace12),
                  child: _CarteEssai(e),
                ),
            ],
            if (fiche.defi case final scene?) ...[
              _Titre(context.textes.sceneDefiPhoto),
              _CarteDefi(scene),
            ],
            if (context.textes.signalable) LienSignalement(ecran: fiche.titre),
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
    padding: const EdgeInsets.only(top: espace24, bottom: espace8),
    child: Semantics(
      header: true,
      child: MotsEntiers(child: Text(texte, style: context.styles.sousTitre)),
    ),
  );
}

class _Paragraphe extends StatelessWidget {
  const _Paragraphe(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) =>
      TexteMisEnValeur(texte, style: context.styles.corps);
}

class _SurVotreBoitier extends StatelessWidget {
  const _SurVotreBoitier(this.mode);

  final ModeScene mode;

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(espace16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconeModeSceneDessin(mode.icone),
                const SizedBox(width: espace12),
                Expanded(
                  child: MotsEntiers(
                    child: Text(
                      context.textes.ficheMode(nom: mode.nom),
                      style: s.sousTitre,
                    ),
                  ),
                ),
              ],
            ),
            if (mode.partiel) ...[
              const SizedBox(height: espace8),
              Text(context.textes.ficheModePartiel, style: s.legende),
            ],
            const SizedBox(height: espace12),
            Text(
              context.textes.ficheCeQueFaitMode,
              style: s.corps.copyWith(fontWeight: FontWeight.w600),
            ),
            TexteMisEnValeur(mode.ceQuilFait, style: s.corps),
            const SizedBox(height: espace8),
            Text(
              context.textes.fichePrenezLaMain,
              style: s.corps.copyWith(fontWeight: FontWeight.w600),
            ),
            TexteMisEnValeur(mode.prenezLaMain, style: s.corps),
          ],
        ),
      ),
    );
  }
}

/// Nom affiché d'un type de réglage.
String nomTypeReglage(Textes t, TypeReglage type) => switch (type) {
  TypeReglage.mode => t.ficheReglageMode,
  TypeReglage.ouverture => t.reglageOuverture,
  TypeReglage.vitesse => t.reglageVitesse,
  TypeReglage.iso => t.reglageIso,
  TypeReglage.focale => t.focale,
  TypeReglage.miseAuPoint => t.miseAuPoint,
  TypeReglage.mesure => t.ficheReglageMesure,
  TypeReglage.distance => t.ficheReglageDistance,
  TypeReglage.autre => t.ficheReglageAutre,
};

/// Tableau Réglage / Valeur / Plage utile d'un jeu de réglages. La plage
/// passe sous la valeur pour tenir sur un téléphone.
class _TableauReglages extends StatelessWidget {
  const _TableauReglages(this.jeu);

  final JeuReglages jeu;

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    final c = context.couleurs;
    final mono = s.corps.copyWith(
      fontFamily: s.valeurReglage.fontFamily,
      fontVariations: s.valeurReglage.fontVariations,
    );
    final titre = jeu.titre;
    return Padding(
      padding: const EdgeInsets.only(bottom: espace12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (titre != null)
            Padding(
              padding: const EdgeInsets.only(bottom: espace8),
              child: Semantics(
                header: true,
                child: Text(
                  titre,
                  style: s.corps.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          Table(
            columnWidths: const {0: FlexColumnWidth(2), 1: FlexColumnWidth(3)},
            border: TableBorder(horizontalInside: BorderSide(color: c.trait)),
            children: [
              TableRow(
                children: [
                  _Cellule(
                    MotsEntiers(
                      child: Text(
                        context.textes.ficheColonneReglage,
                        style: s.legende,
                      ),
                    ),
                  ),
                  _Cellule(
                    MotsEntiers(
                      child: Text(
                        context.textes.ficheColonneValeur,
                        style: s.legende,
                      ),
                    ),
                  ),
                ],
              ),
              for (final l in jeu.lignes)
                TableRow(
                  children: [
                    _Cellule(
                      MotsEntiers(
                        child: Text(
                          l.libelle ?? nomTypeReglage(context.textes, l.type),
                          style: s.corps,
                        ),
                      ),
                    ),
                    _Cellule(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TexteMisEnValeur(
                            l.valeur,
                            style: estValeurReglage(l.valeur) ? mono : s.corps,
                          ),
                          if (l.plage case final plage?)
                            TexteMisEnValeur(
                              context.textes.fichePlageUtile(plage: plage),
                              style: s.legende,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Vrai si [valeur] est une valeur (« 1/250 », « ≈ 2 m », « f/8 ») : la
/// police Mono, qui garde les chiffres alignés, lui est réservée ; une
/// phrase (« trépied, télécommande… ») reste dans la police du texte.
bool estValeurReglage(String valeur) => _debutValeur.hasMatch(valeur);

final _debutValeur = RegExp(r'^(?:\d|≈|f/)');

class _Cellule extends StatelessWidget {
  const _Cellule(this.enfant);

  final Widget enfant;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: espace8, horizontal: espace4),
    child: enfant,
  );
}

/// Espace entre le titre d'un point et son texte. « Titre : texte » : le
/// deux-points ne passe jamais seul à la ligne, et n'a d'espace avant lui
/// qu'en français.
String _apresTitre(PointFiche point, Textes t) => !point.texte.startsWith(':')
    ? ' '
    : t.langue.ponctuationEspacee
    ? espaceInsecable
    : '';

/// Un point de « Pourquoi », « Pièges » ou « Variantes » : titre, texte,
/// chiffre éventuel mis en avant et lien éventuel vers une autre fiche.
class _Point extends StatelessWidget {
  const _Point(this.point, {required this.fiches});

  final PointFiche point;
  final List<FicheSujet> fiches;

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    final c = context.couleurs;
    final liee = point.ficheLiee == null
        ? null
        : fiches.where((f) => f.id == point.ficheLiee).firstOrNull;
    return Padding(
      padding: const EdgeInsets.only(bottom: espace12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MotsEntiers(
            child: Text.rich(
              TextSpan(
                children: [
                  if (point.titre.isNotEmpty)
                    TextSpan(
                      text:
                          '${point.titre}${_apresTitre(point, context.textes)}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ...misEnValeur(point.texte),
                ],
              ),
              style: s.corps,
            ),
          ),
          if (point.chiffre case final chiffre?)
            Container(
              margin: const EdgeInsets.only(top: espace8),
              padding: const EdgeInsets.only(left: espace12),
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: c.accent, width: 3)),
              ),
              child: TexteMisEnValeur(
                chiffre,
                style: s.corps.copyWith(color: c.accentTexte),
              ),
            ),
          if (liee != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size(zoneTactileMin, zoneTactileMin),
                ),
                onPressed: () => ouvrirFiche(context, liee, fiches),
                icon: const Icon(Icons.arrow_forward),
                label: Text(context.textes.ficheVoirNom(titre: liee.titre)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Un essai : l'outil, ce qu'on y fait, et le bouton qui l'ouvre dans l'état
/// prévu (« Bientôt » si l'outil n'existe pas encore).
class _CarteEssai extends StatelessWidget {
  const _CarteEssai(this.essai);

  final Essai essai;

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    final nom = nomOutil(context.textes, essai.outil);
    final disponible = outilDisponible(essai.outil);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(espace16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MotsEntiers(child: Text(nom, style: s.sousTitre)),
            const SizedBox(height: espace4),
            TexteMisEnValeur(essai.libelle, style: s.corps),
            const SizedBox(height: espace12),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Semantics(
                container: true,
                button: true,
                enabled: disponible,
                label: disponible
                    ? context.textes.ficheEssayerOutil(outil: nom)
                    : context.textes.ficheOutilBientot(outil: nom),
                excludeSemantics: true,
                onTap: disponible ? () => _ouvrir(context) : null,
                child: FilledButton(
                  onPressed: disponible ? () => _ouvrir(context) : null,
                  child: Text(
                    disponible
                        ? context.textes.ficheEssayer
                        : context.textes.ficheBientot,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _ouvrir(BuildContext context) =>
      ouvrirOutil(context, essai.outil, prereglage: essai.prereglage);
}

/// Le défi photo : la scène, ce qu'elle donne à choisir, et le bouton qui
/// l'ouvre.
class _CarteDefi extends StatelessWidget {
  const _CarteDefi(this.scene);

  final SceneId scene;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(espace16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ApercuScene(scene),
          const SizedBox(height: espace12),
          MotsEntiers(
            child: Text(
              introductionScene(context.textes, scene),
              style: context.styles.corps,
            ),
          ),
          const SizedBox(height: espace12),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton(
              onPressed: () => ouvrirScene(context, scene),
              child: Text(context.textes.sceneFairePhoto),
            ),
          ),
        ],
      ),
    ),
  );
}
