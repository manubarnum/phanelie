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
import '../../commun/onglets_modes.dart';
import '../../commun/viseur_collimateurs.dart';
import '../../theme/theme.dart';
import 'bande_distances.dart';
import 'scenes_collimateurs.dart';
import 'textes_collimateurs.dart';
import 'vue_mouvement.dart';
import 'vue_trois_plans.dart';

/// Outil 11 : où l'autofocus fait le point. Deux modes : Découverte (choisir
/// le collimateur, voir quel plan devient net) et Mouvement (garder le point
/// ou le faire suivre).
class EcranCollimateurs extends StatefulWidget {
  const EcranCollimateurs({super.key, this.prereglage});

  /// Mode d'ouverture : `modeCollimateurs`.
  final Prereglage? prereglage;

  @override
  State<EcranCollimateurs> createState() => _EcranCollimateursState();
}

class _EcranCollimateursState extends State<EcranCollimateurs> {
  static const _modes = [
    ModeCollimateurs.decouverte,
    ModeCollimateurs.mouvement,
  ];

  late ModeCollimateurs _mode =
      widget.prereglage?.modeCollimateurs ?? ModeCollimateurs.decouverte;

  // ── Découverte ──

  static const _scene = sceneBranche;

  /// Bornes du curseur : aucun 400 mm n'ouvre à f/1.4.
  static const int _plusOuvert = 6, _plusFerme = 24; // f/2.8 et f/22

  ChoixCollimateur _choix = ChoixCollimateur.auto;

  /// Collimateur choisi, seul ou au centre de la zone ; en attente en Auto.
  int _collimateur = collimateurCentral;

  int _ouverture = _scene.ouverture;

  /// Vrai pendant l'appui long sur l'image.
  bool _toutNet = false;

  // ── Mouvement ──

  static const _cycliste = sceneCycliste;

  /// Délais en vingtièmes de seconde : au-delà de 0,4 s, le cycliste sort du
  /// cadre. Au départ, 0,2 s : il est déjà flou en AF ponctuel.
  static const int _delaiMax = 8, _delaiDepart = 4;

  ModeAf _modeAf = ModeAf.ponctuel;
  int _delai = _delaiDepart;

  double get _delaiS => _delai / 20;

  void _reinitialiser() => setState(() {
    switch (_mode) {
      case ModeCollimateurs.decouverte || ModeCollimateurs.defi:
        _choix = ChoixCollimateur.auto;
        _collimateur = collimateurCentral;
        _ouverture = _scene.ouverture;
      case ModeCollimateurs.mouvement:
        _modeAf = ModeAf.ponctuel;
        _delai = _delaiDepart;
    }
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

  void _changerDelai(int delai) =>
      setState(() => _delai = delai.clamp(0, _delaiMax));

  @override
  Widget build(BuildContext context) {
    final mouvement = _mode == ModeCollimateurs.mouvement;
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
          page: _mode,
          // L'image rétrécit si la hauteur manque. Les textes sont hors de
          // l'image fixe : très agrandis, ils l'écraseraient.
          fixe: Padding(
            padding: const EdgeInsets.symmetric(horizontal: espace16),
            child: Center(
              heightFactor: 1,
              child: mouvement ? _photoCycliste() : _viseur(),
            ),
          ),
          placeFixe: 1,
          gauche: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                espace16,
                0,
                espace16,
                espace8,
              ),
              child: OngletsModes(
                modes: _modes,
                nom: nomMode,
                choisi: _mode,
                onChoix: (mode) => setState(() => _mode = mode),
              ),
            ),
            if (mouvement) ...[
              _texte(introMouvement(_cycliste)),
              _legende(legendeMouvement(_cycliste)),
            ] else
              _legende(legendeVue(_scene)),
          ],
          // Le résultat vite atteint : visible à côté de l'image en paysage.
          droite: mouvement ? _reglagesMouvement() : _reglagesDecouverte(),
        ),
      ),
    );
  }

  // ── Découverte ──

  List<Widget> _reglagesDecouverte() => [
    _resultat(
      messageMiseAuPoint(_scene, _choix, _collimateur),
      reussi:
          faireLePoint(_scene, _choix, _collimateur).plan == _scene.planSujet,
    ),
    _texte(introDecouverte),
    _pastilles(
      titre: titreChoix,
      valeurs: ChoixCollimateur.values,
      nom: nomChoix,
      choisie: _choix,
      onChoix: (choix) => setState(() => _choix = choix),
    ),
    const SizedBox(height: espace8),
    _curseurOuverture(),
    _lienProfondeur(
      Prereglage(
        focaleEqMm: _scene.focaleMm,
        ouverture: _ouverture,
        distanceM: _scene.plans[_scene.planSujet].distanceM,
      ),
    ),
    ..._aSavoir(aSavoirDecouverte),
  ];

  Widget _viseur() {
    final (:plan, :allumes) = faireLePoint(_scene, _choix, _collimateur);
    final n = nombreOuvertureExact(_ouverture);
    final pointMm = _scene.plans[plan].distanceM * 1000;
    return GestureDetector(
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
    );
  }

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

  // ── Mouvement ──

  Widget _photoCycliste() {
    final photo = _cycliste.photo(_modeAf, _delaiS);
    return VueMouvement(
      scene: _cycliste,
      sujetMm: photo.sujetMm,
      pointMm: photo.pointMm,
      libelle: descriptionMouvement(net: photo.net),
    );
  }

  List<Widget> _reglagesMouvement() {
    final photo = _cycliste.photo(_modeAf, _delaiS);
    return [
      _pastilles(
        titre: titreModeAf,
        valeurs: ModeAf.values,
        nom: nomModeAf,
        choisie: _modeAf,
        onChoix: (mode) => setState(() => _modeAf = mode),
      ),
      const SizedBox(height: espace8),
      CurseurGradue(
        nom: nomDelai,
        valeur: libelleDelai(_delaiS),
        index: _delai,
        indexMax: _delaiMax,
        crans: 2,
        aideMoins: 'Réduire le délai',
        aidePlus: 'Allonger le délai',
        onMoins: _delai > 0 ? () => _changerDelai(_delai - 1) : null,
        onPlus: _delai < _delaiMax ? () => _changerDelai(_delai + 1) : null,
        onIndex: _changerDelai,
      ),
      _resultat(
        messageMouvement(_cycliste, _modeAf, _delaiS),
        reussi: photo.net,
        aide: _modeAf == ModeAf.continu ? aideSuivi : null,
      ),
      Padding(
        padding: _marges,
        child: BandeDistances(
          zone: photo.zone,
          pointMm: photo.pointMm,
          sujetMm: photo.sujetMm,
        ),
      ),
      _lienProfondeur(
        Prereglage(
          focaleEqMm: _cycliste.focaleMm,
          ouverture: _cycliste.ouverture,
          distanceM: _cycliste.departM,
        ),
      ),
      ..._aSavoir(aSavoirMouvement),
    ];
  }

  // ── Communs aux modes ──

  static const _marges = EdgeInsets.fromLTRB(espace16, espace8, espace16, 0);

  Widget _texte(String texte) => Padding(
    padding: _marges,
    child: Text(texte, style: context.styles.corps),
  );

  Widget _legende(String texte) => Padding(
    padding: _marges,
    child: Text(texte, style: context.styles.legende),
  );

  /// Ce que donne la mise au point : annoncé par TalkBack à chaque choix.
  Widget _resultat(String message, {required bool reussi, String? aide}) {
    final c = context.couleurs;
    final s = context.styles;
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(message, style: s.corps),
                  ),
                  if (aide != null) ...[
                    const SizedBox(height: espace4),
                    Text(aide, style: s.legende),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pastilles<T>({
    required String titre,
    required List<T> valeurs,
    required String Function(T) nom,
    required T choisie,
    required ValueChanged<T> onChoix,
  }) => Padding(
    padding: _marges,
    child: Semantics(
      label: titre,
      container: true,
      child: Wrap(
        spacing: espace8,
        children: [
          for (final v in valeurs)
            ChoiceChip(
              label: Text(nom(v)),
              selected: v == choisie,
              onSelected: (_) => onChoix(v),
            ),
        ],
      ),
    ),
  );

  Widget _lienProfondeur(Prereglage prereglage) => Padding(
    padding: _marges,
    child: TextButton.icon(
      onPressed: () =>
          ouvrirOutil(context, OutilId.profondeurChamp, prereglage: prereglage),
      icon: const Icon(Icons.center_focus_strong_outlined),
      label: const Text(lienProfondeur),
    ),
  );

  List<Widget> _aSavoir(List<PointASavoir> points) => [
    Padding(
      padding: _marges,
      child: Semantics(
        header: true,
        child: Text(titreASavoir, style: context.styles.sousTitre),
      ),
    ),
    for (final p in points)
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
          style: context.styles.corps,
        ),
      ),
  ];
}
