import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/lien_outil.dart';
import '../../app/signalement.dart';
import '../../calcul/parcours.dart';
import '../../commun/barre_outil.dart';
import '../../commun/disposition_outil.dart';
import '../../commun/format_nombres.dart';
import '../../commun/mots_entiers.dart';
import '../../commun/plateforme.dart';
import '../../langues/donnees_traduites.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
import '../../theme/theme.dart';
import 'choix_profil.dart';
import 'depot_progression.dart';
import 'donnees_parcours.dart';
import 'ecran_bilan_parcours.dart';
import 'ecran_decouverte.dart';
import 'textes_parcours.dart';
import 'vue_quiz.dart';

/// Une étape du parcours : Découvrir, Comprendre, Vérifier, Pratiquer.
class EcranEtapeParcours extends StatefulWidget {
  const EcranEtapeParcours({
    super.key,
    required this.donnees,
    required this.etape,
    this.depot,
    this.alea,
    this.web = surLeWeb,
  });

  final DonneesParcours donnees;
  final EtapeParcours etape;
  final DepotProgression? depot;

  /// Hasard du mélange du quiz (fixé dans les tests).
  final Random? alea;

  /// Version web : consignes sans ce qui n'existe que sous Android.
  final bool web;

  @override
  State<EcranEtapeParcours> createState() => _EcranEtapeParcoursState();
}

class _EcranEtapeParcoursState extends State<EcranEtapeParcours> {
  bool _revoirQuiz = false;

  DepotProgression get _depot => widget.depot ?? DepotProgression.instance;
  EtapeParcours get _etape => widget.etape;

  String _nomCible(Decouverte d) {
    final outil = d.outil;
    if (outil != null) return nomOutil(context.textes, outil);
    return widget.donnees.fiche(d.fiche!).titre;
  }

  Future<void> _ouvrir(int index) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => DonneesTraduites(
        initiales: widget.donnees,
        lire: chargerDonneesParcours,
        builder: (_, d) => EcranDecouverte(
          etape: d.etape(_etape.id),
          index: index,
          depot: _depot,
        ),
      ),
    ),
  );

  void _suivante() {
    final etapes = widget.donnees.etapes;
    final i = etapes.indexWhere((e) => e.id == _etape.id);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => DonneesTraduites(
          initiales: widget.donnees,
          lire: chargerDonneesParcours,
          builder: (_, d) => EcranEtapeParcours(
            donnees: d,
            etape: d.etape(etapes[i + 1].id),
            depot: widget.depot,
            alea: widget.alea,
            web: widget.web,
          ),
        ),
      ),
    );
  }

  void _bilan() => Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(
      builder: (_) => DonneesTraduites(
        initiales: widget.donnees,
        lire: chargerDonneesParcours,
        builder: (_, d) => EcranBilanParcours(donnees: d, depot: widget.depot),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ProgressionParcours>(
      valueListenable: _depot.progression,
      builder: (context, p, _) {
        final profil = p.profil ?? ProfilAppareil.reflexOuHybride;
        final etapes = widget.donnees.etapes;
        final derniere = _etape.id == etapes.last.id;
        // Tout est fait : « Voir le bilan » à la place de « Étape suivante ».
        final toutFait = p.nombreFaites(etapes) == etapes.length;
        return Scaffold(
          appBar: AppBar(
            toolbarHeight: hauteurBarre(context),
            title: TitreBarre(repereEtape(context.textes, _etape.id)),
            actions: [
              IconButton(
                icon: Icon(
                  profil == ProfilAppareil.telephone
                      ? Icons.smartphone
                      : Icons.photo_camera_outlined,
                ),
                tooltip: context.textes.parcMonAppareil(
                  appareil: nomProfil(context.textes, profil),
                ),
                onPressed: () async {
                  final choix = await demanderProfil(context, p.profil);
                  if (choix != null) {
                    await _depot.modifier((p) => p.avecProfil(choix));
                  }
                },
              ),
            ],
          ),
          body: EcranSignalable(
            nom: (t) => '${repereEtape(t, _etape.id)} · ${_etape.titre}',
            child: DispositionOutil(
              gauche: [
                _entete(p),
                _blocDecouvrir(p, profil),
                if (_etape.comprendre.isNotEmpty || _etape.liens.isNotEmpty)
                  _blocComprendre(),
              ],
              droite: [
                _blocVerifier(p, profil),
                _blocPratiquer(p, profil),
                if (!derniere || toutFait)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      espace16,
                      espace24,
                      espace16,
                      0,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(
                            zoneTactileMin,
                            zoneTactileMin,
                          ),
                        ),
                        onPressed: toutFait ? _bilan : _suivante,
                        icon: const Icon(Icons.arrow_forward),
                        label: Text(
                          toutFait
                              ? context.textes.parcVoirBilan
                              : context.textes.parcEtapeSuivante,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _entete(ProgressionParcours p) {
    final s = context.styles;
    final c = context.couleurs;
    final duree = _etape.dureeMinutes;
    final faite = p.estFaite(_etape);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: espace16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [
              titreNiveau(context.textes, _etape.niveau),
              if (duree != null) libelleDuree(context.textes, duree),
            ].join(' · '),
            style: s.legende,
          ),
          const SizedBox(height: espace4),
          Semantics(
            header: true,
            child: MotsEntiers(child: Text(_etape.titre, style: s.titreEcran)),
          ),
          if (_etape.objectif.isNotEmpty) ...[
            const SizedBox(height: espace8),
            MotsEntiers(child: Text(_etape.objectif, style: s.corps)),
          ],
          if (faite)
            Padding(
              padding: const EdgeInsets.only(top: espace8),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: c.accent),
                  const SizedBox(width: espace8),
                  Flexible(
                    child: Text(
                      context.textes.parcEtapeFaite,
                      style: s.corps.copyWith(
                        color: c.accentTexte,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _blocDecouvrir(ProgressionParcours p, ProfilAppareil profil) {
    final reussies = p.decouvertesReussies[_etape.id] ?? const <int>{};
    final tel = _etape.consigneTelephonePour(web: widget.web);
    return _Bloc(
      titre: context.textes.parcDecouvrir,
      icone: Icons.explore_outlined,
      enfants: [
        for (var i = 0; i < _etape.decouvrir.length; i++) ...[
          // Une seule ouverture par cible : le second temps se fait dans
          // le même outil.
          if (sousObjectifs(_etape, i).first == i)
            Padding(
              padding: const EdgeInsets.only(top: espace12),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(zoneTactileMin, zoneTactileMin),
                  ),
                  onPressed: () => _ouvrir(i),
                  icon: Icon(
                    _etape.decouvrir[i].fiche != null
                        ? Icons.menu_book_outlined
                        : Icons.tune,
                  ),
                  label: Text(
                    ouvrirCible(
                      context.textes,
                      _nomCible(_etape.decouvrir[i]),
                      fiche: _etape.decouvrir[i].fiche != null,
                    ),
                  ),
                ),
              ),
            ),
          LigneSousObjectif(
            decouverte: _etape.decouvrir[i],
            reussie: reussies.contains(i),
            onFait: () =>
                _depot.modifier((p) => p.avecDecouverte(_etape.id, i)),
          ),
        ],
        if (profil == ProfilAppareil.telephone && tel != null)
          _NoteTelephone(tel),
      ],
    );
  }

  Widget _blocComprendre() => _Bloc(
    titre: context.textes.parcComprendre,
    icone: Icons.lightbulb_outline,
    enfants: [
      for (final phrase in _etape.comprendre)
        Padding(
          padding: const EdgeInsets.only(top: espace8),
          child: MotsEntiers(child: Text(phrase, style: context.styles.corps)),
        ),
      if (_etape.liens.isNotEmpty) const SizedBox(height: espace8),
      for (final lien in _etape.liens)
        LienOutil(
          lien.outil,
          texte: lien.libelle,
          prereglage: lien.prereglage,
          web: widget.web,
        ),
    ],
  );

  Widget _blocVerifier(ProgressionParcours p, ProfilAppareil profil) {
    final reussi = p.quizReussis.contains(_etape.id);
    final c = context.couleurs;
    final s = context.styles;
    return _Bloc(
      titre: context.textes.parcVerifier,
      icone: Icons.quiz_outlined,
      enfants: [
        if (reussi)
          Padding(
            padding: const EdgeInsets.only(top: espace8),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: espace8,
              children: [
                Icon(Icons.check_circle, color: c.accent),
                Text(
                  context.textes.parcQuizReussi,
                  style: s.corps.copyWith(
                    color: c.accentTexte,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (!_revoirQuiz)
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(zoneTactileMin, zoneTactileMin),
                    ),
                    onPressed: () => setState(() => _revoirQuiz = true),
                    child: Text(context.textes.parcRefaireQuiz),
                  ),
              ],
            ),
          ),
        if (!reussi || _revoirQuiz)
          VueQuiz(
            questions: _etape.quiz,
            profil: profil,
            alea: widget.alea,
            onReussi: () {
              // Le quiz reste affiché : « Juste » et la dernière explication.
              setState(() => _revoirQuiz = true);
              _depot.modifier((p) => p.avecQuiz(_etape.id));
            },
          ),
      ],
    );
  }

  Widget _blocPratiquer(ProgressionParcours p, ProfilAppareil profil) {
    final faite = p.missionsDeclarees.contains(_etape.id);
    final c = context.couleurs;
    final s = context.styles;
    final mission = profil == ProfilAppareil.telephone
        ? _etape.missionTelephone ?? _etape.mission
        : _etape.mission;
    return _Bloc(
      titre: context.textes.parcPratiquer,
      icone: Icons.photo_camera_outlined,
      enfants: [
        const SizedBox(height: espace8),
        MotsEntiers(
          child: Text(
            mission,
            style: s.corps.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: espace4),
        Text(context.textes.parcMissionFacultative, style: s.legende),
        const SizedBox(height: espace8),
        if (faite)
          Row(
            children: [
              Icon(Icons.check_circle, color: c.accent),
              const SizedBox(width: espace8),
              Flexible(
                child: Text(
                  context.textes.parcMissionFaite,
                  style: s.corps.copyWith(
                    color: c.accentTexte,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          )
        else
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(zoneTactileMin, zoneTactileMin),
              ),
              onPressed: () => _depot.modifier((p) => p.avecMission(_etape.id)),
              icon: const Icon(Icons.done),
              label: Text(context.textes.parcJaiFait),
            ),
          ),
      ],
    );
  }
}

/// Bloc titré d'une étape.
class _Bloc extends StatelessWidget {
  const _Bloc({
    required this.titre,
    required this.icone,
    required this.enfants,
  });

  final String titre;
  final IconData icone;
  final List<Widget> enfants;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    return Padding(
      padding: const EdgeInsets.fromLTRB(espace16, espace24, espace16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ExcludeSemantics(child: Icon(icone, color: c.accent)),
              const SizedBox(width: espace8),
              Expanded(
                child: Semantics(
                  header: true,
                  child: MotsEntiers(
                    child: Text(titre, style: context.styles.sousTitre),
                  ),
                ),
              ),
            ],
          ),
          Divider(color: c.trait, height: espace12),
          ...enfants,
        ],
      ),
    );
  }
}

/// Consigne propre au téléphone.
class _NoteTelephone extends StatelessWidget {
  const _NoteTelephone(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    return Padding(
      padding: const EdgeInsets.only(top: espace12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ExcludeSemantics(child: Icon(Icons.smartphone)),
          const SizedBox(width: espace8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text:
                        '${context.textes.parcAvecTelephone}$espaceInsecable: ',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: texte),
                ],
              ),
              style: s.corps,
            ),
          ),
        ],
      ),
    );
  }
}
