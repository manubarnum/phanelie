import 'package:flutter/material.dart';

import '../../app/navigation.dart';
import '../../calcul/exposition.dart' show Exposition;
import '../../calcul/fiches.dart';
import '../../calcul/parcours.dart';
import '../../calcul/prereglage.dart';
import '../../commun/message_reessayer.dart';
import '../../commun/mots_entiers.dart';
import '../../fiches/donnees_fiches.dart';
import '../../fiches/ecran_fiche_sujet.dart';
import '../../langues/langues.dart';
import '../../theme/theme.dart';
import 'depot_progression.dart';
import 'textes_parcours.dart';

/// Découvertes de [etape] qui partagent la cible de la découverte [index]
/// (consigne en deux temps : deux sous-objectifs sur le même outil).
List<int> sousObjectifs(EtapeParcours etape, int index) {
  final d = etape.decouvrir[index];
  return [
    for (var i = 0; i < etape.decouvrir.length; i++)
      if (etape.decouvrir[i].outil == d.outil &&
          etape.decouvrir[i].fiche == d.fiche)
        i,
  ];
}

/// Préréglage d'ouverture de la découverte [index] : le sien, sinon celui
/// du premier temps sur la même cible.
Prereglage? prereglageDecouverte(EtapeParcours etape, int index) {
  for (var i = index; i >= 0; i--) {
    final d = etape.decouvrir[i];
    if (d.outil != etape.decouvrir[index].outil ||
        d.fiche != etape.decouvrir[index].fiche) {
      continue;
    }
    if (d.prereglage != null) return d.prereglage;
  }
  return null;
}

/// Outil ou fiche d'une découverte, avec en bas un bandeau qui rappelle la
/// consigne et coche chaque sous-objectif dès qu'il est atteint (il reste
/// coché ensuite).
class EcranDecouverte extends StatelessWidget {
  const EcranDecouverte({
    super.key,
    required this.etape,
    required this.index,
    this.depot,
  });

  final EtapeParcours etape;
  final int index;

  /// Dépôt de la progression (remplacé dans les tests).
  final DepotProgression? depot;

  DepotProgression get _depot => depot ?? DepotProgression.instance;

  /// Référence du préréglage. Celle de l'outil change avec « Définir comme
  /// référence », qui ne doit pas valider une consigne sans rien régler.
  Exposition? get _reference {
    final p = prereglageDecouverte(etape, index);
    if (p == null) return null;
    if (p.reference case final r?) return r;
    final o = p.ouverture, v = p.vitesse, i = p.iso;
    if (o == null || v == null || i == null) return null;
    return Exposition(o, v, i, p.filtreNd ?? 0);
  }

  void _observer(EtatOutil recu) {
    final etat = EtatOutil(
      exposition: recu.exposition,
      reference: _reference ?? recu.reference,
      profondeurChampM: recu.profondeurChampM,
    );
    for (final i in sousObjectifs(etape, index)) {
      final c = etape.decouvrir[i].conditionDeReussite;
      if (c != null && conditionRemplie(c, etat)) {
        _depot.modifier((p) => p.avecDecouverte(etape.id, i));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = etape.decouvrir[index];
    final outil = d.outil;
    final Widget contenu;
    if (outil != null) {
      contenu =
          ecranOutil(
            outil,
            prereglage: prereglageDecouverte(etape, index),
            surEtat: _observer,
          ) ??
          const SizedBox.shrink();
    } else {
      // « Réessayer » reconstruit : `chargerFiches` relit après un échec.
      contenu = StatefulBuilder(
        builder: (context, reconstruire) => FutureBuilder<List<FicheSujet>>(
          future: chargerFiches(context.textes.langue),
          builder: (context, instantane) {
            final fiches = instantane.data;
            if (fiches == null) {
              return Scaffold(
                body: instantane.hasError
                    ? MessageReessayer(
                        message: context.textes.fichesIllisibles,
                        onReessayer: () => reconstruire(() {}),
                      )
                    : const Center(child: CircularProgressIndicator()),
              );
            }
            return EcranFicheSujet(
              fiche: fiches.firstWhere((f) => f.id == d.fiche),
              fiches: fiches,
            );
          },
        ),
      );
    }
    // Bandeau en `bottomNavigationBar` : la marge de la barre de gestes
    // n'est comptée qu'une fois, sous le bandeau.
    return Scaffold(
      body: contenu,
      bottomNavigationBar: BandeauConsigne(
        etape: etape,
        index: index,
        depot: _depot,
      ),
    );
  }
}

/// Rappel des sous-objectifs : consigne, état (icône et libellé) et, sans
/// détection possible, bouton « J'ai fait ».
class BandeauConsigne extends StatelessWidget {
  const BandeauConsigne({
    super.key,
    required this.etape,
    required this.index,
    required this.depot,
  });

  final EtapeParcours etape;
  final int index;
  final DepotProgression depot;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final hauteurMax = MediaQuery.sizeOf(context).height * 0.4;
    return Material(
      color: c.surface,
      elevation: 4,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: hauteurMax),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              espace16,
              espace8,
              espace16,
              espace8,
            ),
            child: ValueListenableBuilder<ProgressionParcours>(
              valueListenable: depot.progression,
              builder: (context, p, _) {
                final reussies =
                    p.decouvertesReussies[etape.id] ?? const <int>{};
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${context.textes.parcTitre} · ${repereEtape(context.textes, etape.id)}',
                      style: context.styles.legende,
                    ),
                    for (final i in sousObjectifs(etape, index))
                      LigneSousObjectif(
                        decouverte: etape.decouvrir[i],
                        reussie: reussies.contains(i),
                        onFait: () => depot.modifier(
                          (p) => p.avecDecouverte(etape.id, i),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Une consigne de « Découvrir » et son état.
class LigneSousObjectif extends StatelessWidget {
  const LigneSousObjectif({
    super.key,
    required this.decouverte,
    required this.reussie,
    required this.onFait,
  });

  final Decouverte decouverte;
  final bool reussie;
  final VoidCallback onFait;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final auto = decouverte.conditionDeReussite != null;
    return Padding(
      padding: const EdgeInsets.only(top: espace8),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                reussie ? Icons.check_circle : Icons.radio_button_unchecked,
                color: reussie ? c.accent : c.texteSecondaire,
              ),
            ),
            const SizedBox(width: espace8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MotsEntiers(child: Text(decouverte.consigne, style: s.corps)),
                  // Annoncé par TalkBack quand la consigne se coche.
                  Semantics(
                    container: true,
                    liveRegion: true,
                    child: Text(
                      reussie
                          ? context.textes.parcReussi
                          : auto
                          ? context.textes.parcAFaireAuto
                          : context.textes.parcAFaire,
                      style: s.legende.copyWith(
                        color: reussie ? c.accentTexte : c.texteSecondaire,
                        fontWeight: reussie ? FontWeight.w600 : null,
                      ),
                    ),
                  ),
                  if (!reussie && !auto)
                    Padding(
                      padding: const EdgeInsets.only(top: espace4),
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(
                            zoneTactileMin,
                            zoneTactileMin,
                          ),
                        ),
                        onPressed: onFait,
                        icon: const Icon(Icons.done),
                        label: Text(context.textes.parcJaiFait),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
