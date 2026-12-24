import 'dart:math' as math;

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
import '../../commun/message_reessayer.dart';
import '../../commun/onglets_modes.dart';
import '../../commun/viseur_collimateurs.dart';
import '../../theme/theme.dart';
import 'bande_distances.dart';
import 'photos_defi.dart';
import 'scenes_collimateurs.dart';
import 'textes_collimateurs.dart';
import 'vue_mouvement.dart';
import 'vue_trois_plans.dart';

/// Outil 11 : où l'autofocus fait le point. Trois modes : Découverte (choisir
/// le collimateur, voir quel plan devient net), Mouvement (garder le point ou
/// le faire suivre) et Défi (trouver le bon collimateur sur trois photos).
class EcranCollimateurs extends StatefulWidget {
  const EcranCollimateurs({super.key, this.prereglage});

  /// Mode d'ouverture : `modeCollimateurs`.
  final Prereglage? prereglage;

  @override
  State<EcranCollimateurs> createState() => _EcranCollimateursState();
}

class _EcranCollimateursState extends State<EcranCollimateurs> {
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

  // ── Défi ──

  /// Place dans [photosDefi].
  int _photo = 0;

  /// Dernier collimateur choisi ; `null` : la photo telle que l'Auto la donne.
  int? _essai;

  /// Vrai si [_essai] vient de « Voir la réponse ».
  bool _montre = false;

  /// Vrai une fois le sujet net : on peut encore essayer, ou continuer.
  bool _trouve = false;

  /// Photos dont les calques sont en mémoire.
  final _lues = <PhotoDefi>{};

  /// Vrai si la photo affichée n'a pas pu être lue.
  bool _illisible = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_mode == ModeCollimateurs.defi) _lirePhotos();
  }

  void _changerMode(ModeCollimateurs mode) {
    setState(() {
      _mode = mode;
      // L'image quittée emporte son geste : sa fin ne serait pas signalée.
      _toutNet = false;
    });
    if (mode == ModeCollimateurs.defi) _lirePhotos();
  }

  void _reinitialiser() {
    switch (_mode) {
      case ModeCollimateurs.decouverte:
        setState(() {
          _choix = ChoixCollimateur.auto;
          _collimateur = collimateurCentral;
          _ouverture = _scene.ouverture;
        });
      case ModeCollimateurs.mouvement:
        setState(() {
          _modeAf = ModeAf.ponctuel;
          _delai = _delaiDepart;
        });
      case ModeCollimateurs.defi:
        _montrerPhoto(0);
    }
  }

  /// Choix à la place de l'appareil : on quitte Auto.
  static ChoixCollimateur _manuel(ChoixCollimateur choix) =>
      choix == ChoixCollimateur.auto ? ChoixCollimateur.pointUnique : choix;

  void _choisirCollimateur(int i) => setState(() {
    _choix = _manuel(_choix);
    _collimateur = i;
  });

  void _changerOuverture(int index) =>
      setState(() => _ouverture = index.clamp(_plusOuvert, _plusFerme));

  void _montrerNet(bool net) {
    if (net != _toutNet) setState(() => _toutNet = net);
  }

  void _changerDelai(int delai) =>
      setState(() => _delai = delai.clamp(0, _delaiMax));

  void _essayer(int collimateur, {bool montre = false}) => setState(() {
    final s = photosDefi[_photo].scene;
    _essai = collimateur;
    _montre = montre;
    if (s.planVise[collimateur] == s.planSujet) _trouve = true;
  });

  void _montrerPhoto(int photo) {
    setState(() {
      _photo = photo;
      _essai = null;
      _montre = false;
      _trouve = false;
      _illisible = false;
      _toutNet = false;
    });
    _lirePhotos();
  }

  /// Lit les trois calques de la photo affichée, pour la montrer d'un coup,
  /// puis d'avance ceux de la suivante.
  Future<void> _lirePhotos() async {
    for (final photo in photosDefi.skip(_photo).take(2)) {
      if (_lues.contains(photo)) continue;
      var lue = true;
      await Future.wait([
        for (final calque in photo.calques)
          precacheImage(
            AssetImage(calque),
            context,
            onError: (_, _) => lue = false,
          ),
      ]);
      if (!mounted) return;
      setState(() {
        if (lue) {
          _lues.add(photo);
        } else if (photo == photosDefi[_photo]) {
          _illisible = true;
        }
      });
    }
  }

  /// En paysage, l'image suit les onglets : la hauteur qui reste dessous,
  /// jusqu'aux barres du système, pour qu'elle se voie entière. En portrait,
  /// [DispositionOutil] la limite davantage.
  double _hauteurImage() {
    const onglets = 76.0; // marges comprises
    // Plus basse, elle ne permettrait plus de viser : elle défile alors.
    const min = 160.0;
    return math.max(
      min,
      MediaQuery.sizeOf(context).height -
          MediaQuery.paddingOf(context).vertical -
          hauteurBarre(context) -
          onglets,
    );
  }

  @override
  Widget build(BuildContext context) {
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
          page: (_mode, _photo),
          // L'image rétrécit si la hauteur manque. Les textes sont hors de
          // l'image fixe : très agrandis, ils l'écraseraient.
          fixe: Padding(
            padding: const EdgeInsets.symmetric(horizontal: espace16),
            child: Center(
              heightFactor: 1,
              child: switch (_mode) {
                ModeCollimateurs.decouverte => _limiter(_viseurBranche()),
                ModeCollimateurs.mouvement => _limiter(_photoCycliste()),
                ModeCollimateurs.defi => _photoDefi(),
              },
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
                modes: ModeCollimateurs.values,
                nom: nomMode,
                choisi: _mode,
                onChoix: _changerMode,
              ),
            ),
            ...switch (_mode) {
              ModeCollimateurs.decouverte => [_legende(legendeVue(_scene))],
              ModeCollimateurs.mouvement => [
                _texte(introMouvement(_cycliste)),
                _legende(legendeMouvement(_cycliste)),
              ],
              ModeCollimateurs.defi => const [],
            },
          ],
          // Le résultat vite atteint : visible à côté de l'image en paysage.
          droite: switch (_mode) {
            ModeCollimateurs.decouverte => _reglagesDecouverte(),
            ModeCollimateurs.mouvement => _reglagesMouvement(),
            ModeCollimateurs.defi => _jeuDefi(),
          },
        ),
      ),
    );
  }

  Widget _limiter(Widget image) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: _hauteurImage()),
    child: image,
  );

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

  Widget _viseurBranche() => _viseur(
    _scene,
    calques: calquesBranche,
    description: descriptionBranche,
    ouverture: _ouverture,
    choix: _choix,
    collimateur: _collimateur,
    onCollimateur: _choisirCollimateur,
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

  // ── Défi ──

  /// La photo et son crédit, qui reste dessous.
  Widget _photoDefi() {
    final photo = photosDefi[_photo];
    final essai = _essai;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: _limiter(
            _lues.contains(photo)
                ? _viseur(
                    photo.scene,
                    calques: [
                      for (final calque in photo.calques)
                        Image.asset(calque, fit: BoxFit.fill),
                    ],
                    description: photo.description,
                    ouverture: photo.scene.ouverture,
                    choix: essai == null
                        ? ChoixCollimateur.auto
                        : ChoixCollimateur.pointUnique,
                    collimateur: essai ?? collimateurCentral,
                    onCollimateur: _essayer,
                  )
                : AspectRatio(
                    aspectRatio: photo.scene.rapport,
                    child: _illisible
                        ? MessageReessayer(
                            message: messagePhotoIllisible,
                            onReessayer: () => _montrerPhoto(_photo),
                          )
                        : const Center(child: CircularProgressIndicator()),
                  ),
          ),
        ),
        const SizedBox(height: espace4),
        Text(photo.credit, style: context.styles.legende),
      ],
    );
  }

  List<Widget> _jeuDefi() {
    final photo = photosDefi[_photo];
    final s = photo.scene;
    final essai = _essai;
    final derniere = _photo == photosDefi.length - 1;
    return [
      _legende(numeroPhoto(_photo, photosDefi.length)),
      _texte(consigneDefi(s), annonce: true),
      if (essai != null)
        _resultat(
          retourDefi(s, essai, montre: _montre),
          reussi: s.planVise[essai] == s.planSujet,
        ),
      if (_trouve) _texte(photo.explication),
      Padding(
        padding: _marges,
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: _trouve
              ? FilledButton(
                  onPressed: () => _montrerPhoto(derniere ? 0 : _photo + 1),
                  child: Text(derniere ? premierePhoto : photoSuivante),
                )
              : TextButton(
                  onPressed: () =>
                      _essayer(s.planVise.indexOf(s.planSujet), montre: true),
                  child: const Text(voirReponse),
                ),
        ),
      ),
      _legende(legendeDefi(s)),
    ];
  }

  // ── Communs aux modes ──

  /// La scène [s] sous les collimateurs, floutée selon le plan où est le
  /// point ; toute nette pendant un appui long.
  Widget _viseur(
    SceneMiseAuPoint s, {
    required List<Widget> calques,
    required String description,
    required int ouverture,
    required ChoixCollimateur choix,
    required int collimateur,
    required ValueChanged<int> onCollimateur,
  }) {
    final (:plan, :allumes) = faireLePoint(s, choix, collimateur);
    final n = nombreOuvertureExact(ouverture);
    final pointMm = s.plans[plan].distanceM * 1000;
    return GestureDetector(
      excludeFromSemantics: true,
      onLongPressStart: (_) => _montrerNet(true),
      onLongPressEnd: (_) => _montrerNet(false),
      onLongPressCancel: () => _montrerNet(false),
      child: ViseurCollimateurs(
        rapport: s.rapport,
        allumes: allumes,
        collimateur: collimateur,
        libelle: description,
        valeur: valeurViseur(s, choix, collimateur),
        valeurPour: (i) => valeurViseur(s, _manuel(choix), i),
        onCollimateur: onCollimateur,
        child: VueTroisPlans(
          calques: calques,
          taches: [
            for (final p in s.plans)
              _toutNet
                  ? 0
                  : tacheRelative(
                      s.focaleMm,
                      n,
                      pointMm,
                      p.distanceM * 1000,
                      largeurCapteurMm: s.largeurCapteurMm,
                    ),
          ],
        ),
      ),
    );
  }

  static const _marges = EdgeInsets.fromLTRB(espace16, espace8, espace16, 0);

  /// [annonce] : TalkBack lit le texte quand il change.
  Widget _texte(String texte, {bool annonce = false}) => Padding(
    padding: _marges,
    child: Semantics(
      liveRegion: annonce,
      child: Text(texte, style: context.styles.corps),
    ),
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
