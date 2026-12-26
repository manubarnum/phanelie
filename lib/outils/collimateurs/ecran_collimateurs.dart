import 'package:flutter/material.dart';

import '../../app/lien_outil.dart';
import '../../app/navigation.dart';
import '../../calcul/collimateurs.dart';
import '../../calcul/exposition.dart';
import '../../calcul/identifiants.dart';
import '../../calcul/mise_au_point.dart';
import '../../calcul/prereglage.dart';
import '../../commun/barre_outil.dart';
import '../../commun/blocs_outil.dart';
import '../../commun/curseur_gradue.dart';
import '../../commun/disposition_outil.dart';
import '../../commun/message_reessayer.dart';
import '../../commun/onglets_modes.dart';
import '../../commun/precharger_images.dart';
import '../../commun/viseur_collimateurs.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
import '../../theme/theme.dart';
import 'bande_distances.dart';
import 'photo_plans.dart';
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

  /// Photos dont les calques sont en mémoire, et celles qui n'ont pas pu être
  /// lues.
  final _lues = <PhotoPlans>{}, _illisibles = <PhotoPlans>{};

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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lirePhotos();
  }

  void _changerMode(ModeCollimateurs mode) {
    setState(() {
      _mode = mode;
      // L'image quittée emporte son geste : sa fin ne serait pas signalée.
      _toutNet = false;
    });
    _lirePhotos();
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
      _toutNet = false;
    });
    _lirePhotos();
  }

  /// Lit les trois calques de la photo affichée, pour la montrer d'un coup ;
  /// en Défi, puis d'avance ceux de la suivante.
  Future<void> _lirePhotos() async {
    final photos = switch (_mode) {
      ModeCollimateurs.decouverte => [photoBranche],
      ModeCollimateurs.mouvement => const <PhotoPlans>[],
      ModeCollimateurs.defi => photosDefi.skip(_photo).take(2).toList(),
    };
    for (final photo in photos) {
      if (_lues.contains(photo)) continue;
      _illisibles.remove(photo);
      final lue = await prechargerImages(context, photo.calques);
      if (!mounted) return;
      setState(() {
        if (lue) {
          _lues.add(photo);
        } else {
          _illisibles.add(photo);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.couleurs.fond,
      appBar: barreOutil(
        context,
        titre: nomOutil(context.textes, OutilId.collimateurs),
        aideReinitialiser: context.textes.reglagesDeDepart,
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
                ModeCollimateurs.decouverte => _photoBranche(),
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
                nom: (v) => nomMode(context.textes, v),
                choisi: _mode,
                onChoix: _changerMode,
              ),
            ),
            ...switch (_mode) {
              ModeCollimateurs.decouverte => [
                LegendeOutil(legendeVue(context.textes, _scene)),
                // Dans la page : sous l'image fixe, il la rétrécirait trop
                // sur un petit écran.
                LegendeOutil(photoBranche.credit(context.textes)),
              ],
              ModeCollimateurs.mouvement => [
                TexteOutil(introMouvement(context.textes, _cycliste)),
                LegendeOutil(legendeMouvement(context.textes, _cycliste)),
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
    constraints: BoxConstraints(maxHeight: hauteurImageSousOnglets(context)),
    child: image,
  );

  // ── Découverte ──

  List<Widget> _reglagesDecouverte() => [
    CarteResultat(
      messageMiseAuPoint(context.textes, photoBranche, _choix, _collimateur),
      reussi:
          faireLePoint(_scene, _choix, _collimateur).plan == _scene.planSujet,
    ),
    TexteOutil(context.textes.mapIntro),
    ChoixPastilles(
      titre: context.textes.mapTitreChoix,
      valeurs: ChoixCollimateur.values,
      nom: (v) => nomChoix(context.textes, v),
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
    ...blocsASavoir(context, aSavoirDecouverte(context.textes)),
    ...blocsVoirAussi(context, voirAussiCollimateurs(context.textes)),
  ];

  Widget _photoBranche() => _photoPlans(
    photoBranche,
    ouverture: _ouverture,
    choix: _choix,
    collimateur: _collimateur,
    onCollimateur: _choisirCollimateur,
  );

  /// Orienté comme dans les autres outils : vers la droite, plus ouvert.
  Widget _curseurOuverture() => CurseurGradue(
    nom: context.textes.reglageOuverture,
    valeur: libelleOuverture(_ouverture),
    index: _plusFerme - _ouverture,
    indexMax: _plusFerme - _plusOuvert,
    aideMoins: context.textes.fermerDiaphragme,
    aidePlus: context.textes.ouvrirDiaphragme,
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
      libelle: descriptionMouvement(context.textes, net: photo.net),
    );
  }

  List<Widget> _reglagesMouvement() {
    final photo = _cycliste.photo(_modeAf, _delaiS);
    return [
      ChoixPastilles(
        titre: context.textes.mapModeAf,
        valeurs: ModeAf.values,
        nom: (v) => nomModeAf(context.textes, v),
        choisie: _modeAf,
        onChoix: (mode) => setState(() => _modeAf = mode),
      ),
      const SizedBox(height: espace8),
      CurseurGradue(
        nom: context.textes.mapDelai,
        valeur: libelleDelai(context.textes, _delaiS),
        index: _delai,
        indexMax: _delaiMax,
        crans: 2,
        aideMoins: context.textes.mapDelaiReduire,
        aidePlus: context.textes.mapDelaiAllonger,
        onMoins: _delai > 0 ? () => _changerDelai(_delai - 1) : null,
        onPlus: _delai < _delaiMax ? () => _changerDelai(_delai + 1) : null,
        onIndex: _changerDelai,
      ),
      CarteResultat(
        messageMouvement(context.textes, _cycliste, _modeAf, _delaiS),
        reussi: photo.net,
        aide: _modeAf == ModeAf.continu ? context.textes.mapAideSuivi : null,
      ),
      Padding(
        padding: margesBloc,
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
      ...blocsASavoir(context, aSavoirMouvement(context.textes)),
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
          child: _photoPlans(
            photo,
            ouverture: photo.scene.ouverture,
            choix: essai == null
                ? ChoixCollimateur.auto
                : ChoixCollimateur.pointUnique,
            collimateur: essai ?? collimateurCentral,
            onCollimateur: _essayer,
          ),
        ),
        const SizedBox(height: espace4),
        Text(photo.credit(context.textes), style: context.styles.legende),
      ],
    );
  }

  List<Widget> _jeuDefi() {
    final photo = photosDefi[_photo];
    final s = photo.scene;
    final essai = _essai;
    final derniere = _photo == photosDefi.length - 1;
    return [
      LegendeOutil(numeroPhoto(context.textes, _photo, photosDefi.length)),
      TexteOutil(photo.consigne(context.textes), annonce: true),
      if (essai != null)
        CarteResultat(
          retourDefi(context.textes, photo, essai, montre: _montre),
          reussi: s.planVise[essai] == s.planSujet,
        ),
      if (_trouve) TexteOutil(photo.explication(context.textes)),
      Padding(
        padding: margesBloc,
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: _trouve
              ? FilledButton(
                  onPressed: () => _montrerPhoto(derniere ? 0 : _photo + 1),
                  child: Text(
                    derniere
                        ? context.textes.jeuPremierePhoto
                        : context.textes.photoSuivante,
                  ),
                )
              : TextButton(
                  onPressed: () =>
                      _essayer(s.planVise.indexOf(s.planSujet), montre: true),
                  child: Text(context.textes.voirReponse),
                ),
        ),
      ),
      LegendeOutil(legendeDefi(context.textes, s)),
    ];
  }

  // ── Communs aux modes ──

  /// [photo] sous les collimateurs, ou le sablier tant qu'elle n'est pas lue.
  Widget _photoPlans(
    PhotoPlans photo, {
    required int ouverture,
    required ChoixCollimateur choix,
    required int collimateur,
    required ValueChanged<int> onCollimateur,
  }) => _limiter(
    _lues.contains(photo)
        ? _viseur(
            photo,
            ouverture: ouverture,
            choix: choix,
            collimateur: collimateur,
            onCollimateur: onCollimateur,
          )
        : AspectRatio(
            aspectRatio: photo.scene.rapport,
            child: _illisibles.contains(photo)
                ? MessageReessayer(
                    message: context.textes.photoIllisible,
                    onReessayer: () {
                      setState(() => _illisibles.remove(photo));
                      _lirePhotos();
                    },
                  )
                : const Center(child: CircularProgressIndicator()),
          ),
  );

  /// [photo] sous les collimateurs, floutée selon le plan où est le point ;
  /// toute nette pendant un appui long.
  Widget _viseur(
    PhotoPlans photo, {
    required int ouverture,
    required ChoixCollimateur choix,
    required int collimateur,
    required ValueChanged<int> onCollimateur,
  }) {
    final s = photo.scene;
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
        libelle: photo.description(context.textes),
        valeur: valeurViseur(context.textes, photo, choix, collimateur),
        valeurPour: (i) =>
            valeurViseur(context.textes, photo, _manuel(choix), i),
        onCollimateur: onCollimateur,
        child: VueTroisPlans(
          calques: [
            for (final calque in photo.calques)
              Image.asset(calque, fit: BoxFit.fill),
          ],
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

  Widget _lienProfondeur(Prereglage prereglage) => Padding(
    padding: margesBloc,
    child: TextButton.icon(
      onPressed: () =>
          ouvrirOutil(context, OutilId.profondeurChamp, prereglage: prereglage),
      icon: const Icon(Icons.center_focus_strong_outlined),
      label: Text(context.textes.capteurLienProfondeur),
    ),
  );
}
