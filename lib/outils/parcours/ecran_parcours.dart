import 'dart:math';

import 'package:flutter/material.dart';

import '../../calcul/parcours.dart';
import '../../commun/barre_outil.dart';
import '../../commun/largeur_page.dart';
import '../../commun/message_reessayer.dart';
import '../../commun/mots_entiers.dart';
import '../../langues/donnees_traduites.dart';
import '../../langues/langues.dart';
import '../../theme/theme.dart';
import 'choix_profil.dart';
import 'depot_progression.dart';
import 'donnees_parcours.dart';
import 'ecran_bilan_parcours.dart';
import 'ecran_etape_parcours.dart';
import 'fil_parcours.dart';
import 'textes_parcours.dart';

/// Parcours « Premiers pas » : choix de l'appareil, puis le fil des 12
/// étapes. Toute étape s'ouvre à tout moment ; la suivante n'est qu'une
/// suggestion.
class EcranParcours extends StatefulWidget {
  const EcranParcours({
    super.key,
    this.donnees,
    this.depot,
    this.alea,
    this.lire,
  });

  /// Étapes et fiches ; lues dans les assets si absentes.
  final DonneesParcours? donnees;

  /// Lecture des étapes et des fiches (remplacée dans les tests) ;
  /// `chargerDonneesParcours` par défaut.
  final Future<DonneesParcours> Function()? lire;

  final DepotProgression? depot;

  /// Hasard du mélange du quiz (fixé dans les tests).
  final Random? alea;

  @override
  State<EcranParcours> createState() => _EcranParcoursState();
}

class _EcranParcoursState extends State<EcranParcours> {
  late Future<DonneesParcours> _donnees;

  Future<DonneesParcours> _lire() => widget.donnees != null
      ? Future.value(widget.donnees)
      : widget.lire?.call() ?? chargerDonneesParcours(context.textes.langue);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _donnees = _lire();
  }

  DepotProgression get _depot => widget.depot ?? DepotProgression.instance;

  @override
  void initState() {
    super.initState();
    _depot.charger();
  }

  void _ouvrir(DonneesParcours d, EtapeParcours e) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DonneesTraduites(
            initiales: d,
            lire: chargerDonneesParcours,
            builder: (_, d) => EcranEtapeParcours(
              donnees: d,
              etape: d.etape(e.id),
              depot: widget.depot,
              alea: widget.alea,
            ),
          ),
        ),
      );

  void _bilan(DonneesParcours d) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => DonneesTraduites(
        initiales: d,
        lire: chargerDonneesParcours,
        builder: (_, d) => EcranBilanParcours(donnees: d, depot: widget.depot),
      ),
    ),
  );

  Future<void> _recommencer() async {
    final ok = await confirmerRecommencer(context);
    if (ok) await _depot.modifier((p) => p.recommencer());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: hauteurBarre(context),
        title: TitreBarre(context.textes.parcTitre),
        actions: [
          IconButton(
            icon: const Icon(Icons.restart_alt),
            tooltip: context.textes.parcRecommencer,
            onPressed: _recommencer,
          ),
        ],
      ),
      body: FutureBuilder<DonneesParcours>(
        future: _donnees,
        initialData: widget.donnees,
        builder: (context, instantane) {
          final d = instantane.data;
          if (d == null && instantane.hasError) {
            return MessageReessayer(
              message: context.textes.parcIllisible,
              onReessayer: () => setState(() {
                _donnees = _lire();
              }),
            );
          }
          if (d == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return ValueListenableBuilder<ProgressionParcours>(
            valueListenable: _depot.progression,
            builder: (context, p, _) => _contenu(d, p),
          );
        },
      ),
    );
  }

  Widget _contenu(DonneesParcours d, ProgressionParcours p) {
    final s = context.styles;
    final profil = p.profil;
    if (profil == null) {
      return ListView(
        padding: margesLecture(context, const EdgeInsets.all(espace16)),
        children: [
          Text(context.textes.parcIntro, style: s.corps),
          const SizedBox(height: espace24),
          ChoixProfil(
            onChoix: (choix) => _depot.modifier((p) => p.avecProfil(choix)),
          ),
        ],
      );
    }
    final etapes = d.etapes;
    final faites = p.nombreFaites(etapes);
    final suivante = p.etapeSuivante(etapes);
    return ListView(
      padding: margesLecture(
        context,
        const EdgeInsets.only(top: espace16, bottom: espace32),
        interieur: espace16,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: espace16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.textes.parcIntro, style: s.corps),
              const SizedBox(height: espace12),
              Semantics(
                liveRegion: true,
                child: Text(
                  avancement(context.textes, faites, etapes.length),
                  style: s.corps.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: espace8),
              ExcludeSemantics(
                child: LinearProgressIndicator(value: faites / etapes.length),
              ),
              const SizedBox(height: espace12),
              Wrap(
                spacing: espace8,
                runSpacing: espace8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    context.textes.parcMonAppareil(
                      appareil: nomProfil(context.textes, profil),
                    ),
                    style: s.corps,
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(zoneTactileMin, zoneTactileMin),
                    ),
                    onPressed: () async {
                      final choix = await demanderProfil(context, profil);
                      if (choix != null) {
                        await _depot.modifier((p) => p.avecProfil(choix));
                      }
                    },
                    child: Text(context.textes.parcChangerAppareil),
                  ),
                ],
              ),
              const SizedBox(height: espace8),
              if (suivante != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(zoneTactileMin, zoneTactileMin),
                    ),
                    onPressed: () =>
                        _ouvrir(d, etapes.firstWhere((e) => e.id == suivante)),
                    icon: const Icon(Icons.arrow_forward),
                    label: Text(
                      faites == 0
                          ? context.textes.parcCommencer
                          : context.textes.parcContinuer(
                              numero: '${suivante.index + 1}',
                            ),
                    ),
                  ),
                )
              else
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(zoneTactileMin, zoneTactileMin),
                    ),
                    onPressed: () => _bilan(d),
                    icon: const Icon(Icons.flag_outlined),
                    label: Text(context.textes.parcVoirBilan),
                  ),
                ),
            ],
          ),
        ),
        FilParcours(
          etapes: etapes,
          progression: p,
          onOuvrir: (e) => _ouvrir(d, e),
        ),
      ],
    );
  }
}

/// Demande confirmation avant de remettre la progression à zéro.
Future<bool> confirmerRecommencer(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: MotsEntiers(child: Text(context.textes.parcRecommencerTitre)),
        content: Text(context.textes.parcRecommencerTexte),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.textes.parcRecommencerNon),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: MotsEntiers(child: Text(context.textes.recommencer)),
          ),
        ],
      ),
    ) ??
    false;
