import 'package:flutter/material.dart';

import '../../app/navigation.dart';
import '../../calcul/collimateurs.dart';
import '../../calcul/exposition.dart';
import '../../calcul/identifiants.dart';
import '../../calcul/mise_au_point.dart';
import '../../calcul/prereglage.dart';
import '../../commun/barre_outil.dart';
import '../../commun/curseur_gradue.dart';
import '../../commun/disposition_outil.dart';
import '../../commun/viseur_collimateurs.dart';
import '../../theme/theme.dart';
import 'scenes_collimateurs.dart';
import 'textes_collimateurs.dart';
import 'vue_trois_plans.dart';

/// Outil 11 : choisir le collimateur qui fait le point, et voir quel plan
/// devient net.
class EcranCollimateurs extends StatefulWidget {
  const EcranCollimateurs({super.key});

  @override
  State<EcranCollimateurs> createState() => _EcranCollimateursState();
}

class _EcranCollimateursState extends State<EcranCollimateurs> {
  static const _scene = sceneBranche;

  /// Bornes du curseur : aucun 400 mm n'ouvre à f/1.4.
  static const int _plusOuvert = 6, _plusFerme = 24; // f/2.8 et f/22

  ChoixCollimateur _choix = ChoixCollimateur.auto;

  /// Collimateur choisi, seul ou au centre de la zone ; en attente en Auto.
  int _collimateur = collimateurCentral;

  int _ouverture = _scene.ouverture;

  /// Vrai pendant l'appui long sur l'image.
  bool _toutNet = false;

  void _reinitialiser() => setState(() {
    _choix = ChoixCollimateur.auto;
    _collimateur = collimateurCentral;
    _ouverture = _scene.ouverture;
  });

  /// Choix à la place de l'appareil : on quitte Auto.
  ChoixCollimateur get _choixManuel =>
      _choix == ChoixCollimateur.auto ? ChoixCollimateur.pointUnique : _choix;

  void _choisirCollimateur(int i) => setState(() {
    _choix = _choixManuel;
    _collimateur = i;
  });

  void _changerOuverture(int index) =>
      setState(() => _ouverture = index.clamp(_plusOuvert, _plusFerme));

  void _montrerNet(bool net) {
    if (net != _toutNet) setState(() => _toutNet = net);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    return Scaffold(
      backgroundColor: context.couleurs.fond,
      appBar: barreOutil(
        context,
        titre: outils.firstWhere((o) => o.id == OutilId.collimateurs).nom,
        aideReinitialiser: 'Revenir aux réglages de départ',
        onReinitialiser: _reinitialiser,
      ),
      body: SafeArea(
        top: false,
        child: DispositionOutil(
          fixe: _vue(),
          // Hors de l'image fixe : très agrandie, la légende l'écraserait.
          gauche: [
            Padding(
              padding: _marges,
              child: Text(legendeVue(_scene), style: s.legende),
            ),
          ],
          // Le résultat en tête : visible à côté de l'image en paysage.
          droite: [
            _resultat(),
            Padding(
              padding: _marges,
              child: Text(introDecouverte, style: s.corps),
            ),
            Padding(padding: _marges, child: _pastilles()),
            const SizedBox(height: espace8),
            _curseurOuverture(),
            Padding(
              padding: _marges,
              child: TextButton.icon(
                onPressed: () => ouvrirOutil(
                  context,
                  OutilId.profondeurChamp,
                  prereglage: Prereglage(
                    focaleEqMm: _scene.focaleMm,
                    ouverture: _ouverture,
                    distanceM: _scene.plans[_scene.planSujet].distanceM,
                  ),
                ),
                icon: const Icon(Icons.center_focus_strong_outlined),
                label: const Text(lienProfondeur),
              ),
            ),
            Padding(
              padding: _marges,
              child: Semantics(
                header: true,
                child: Text(titreASavoir, style: s.sousTitre),
              ),
            ),
            for (final p in aSavoirDecouverte)
              Padding(
                padding: _marges,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: p.titre,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      TextSpan(text: p.texte),
                    ],
                  ),
                  style: s.corps,
                ),
              ),
          ],
        ),
      ),
    );
  }

  static const _marges = EdgeInsets.fromLTRB(espace16, espace8, espace16, 0);

  /// L'image rétrécit si la hauteur manque.
  Widget _vue() {
    final (:plan, :allumes) = faireLePoint(_scene, _choix, _collimateur);
    final n = nombreOuvertureExact(_ouverture);
    final pointMm = _scene.plans[plan].distanceM * 1000;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: espace16),
      child: Center(
        heightFactor: 1,
        child: GestureDetector(
          excludeFromSemantics: true,
          onLongPressStart: (_) => _montrerNet(true),
          onLongPressEnd: (_) => _montrerNet(false),
          onLongPressCancel: () => _montrerNet(false),
          child: ViseurCollimateurs(
            rapport: 3 / 2,
            allumes: allumes,
            collimateur: _collimateur,
            libelle: descriptionBranche,
            valeur: valeurViseur(_scene, _choix, _collimateur),
            valeurPour: (i) => valeurViseur(_scene, _choixManuel, i),
            onCollimateur: _choisirCollimateur,
            child: VueTroisPlans(
              calques: calquesBranche,
              taches: [
                for (final p in _scene.plans)
                  _toutNet
                      ? 0
                      : tacheRelative(
                          _scene.focaleMm,
                          n,
                          pointMm,
                          p.distanceM * 1000,
                          largeurCapteurMm: _scene.largeurCapteurMm,
                        ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Plan net, plan flou : annoncé par TalkBack à chaque choix.
  Widget _resultat() {
    final c = context.couleurs;
    final reussi =
        faireLePoint(_scene, _choix, _collimateur).plan == _scene.planSujet;
    return Card(
      margin: _marges,
      child: Padding(
        padding: const EdgeInsets.all(espace12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(
                reussi ? Icons.check_circle : Icons.info_outline,
                color: reussi ? c.etatCorrecte : c.texteSecondaire,
              ),
            ),
            const SizedBox(width: espace8),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  messageMiseAuPoint(_scene, _choix, _collimateur),
                  style: context.styles.corps,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pastilles() => Semantics(
    label: titreChoix,
    container: true,
    child: Wrap(
      spacing: espace8,
      children: [
        for (final choix in ChoixCollimateur.values)
          ChoiceChip(
            label: Text(nomChoix(choix)),
            selected: choix == _choix,
            onSelected: (_) => setState(() => _choix = choix),
          ),
      ],
    ),
  );

  /// Orienté comme dans les autres outils : vers la droite, plus ouvert.
  Widget _curseurOuverture() => CurseurGradue(
    nom: 'Ouverture',
    valeur: libelleOuverture(_ouverture),
    index: _plusFerme - _ouverture,
    indexMax: _plusFerme - _plusOuvert,
    aideMoins: 'Fermer le diaphragme',
    aidePlus: 'Ouvrir le diaphragme',
    onMoins: _ouverture < _plusFerme
        ? () => _changerOuverture(_ouverture + 1)
        : null,
    onPlus: _ouverture > _plusOuvert
        ? () => _changerOuverture(_ouverture - 1)
        : null,
    onIndex: (p) => _changerOuverture(_plusFerme - p),
  );
}
