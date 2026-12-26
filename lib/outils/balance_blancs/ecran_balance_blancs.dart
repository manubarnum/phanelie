import 'dart:math';

import 'package:flutter/material.dart';

import '../../calcul/balance_blancs.dart';
import '../../calcul/identifiants.dart';
import '../../calcul/prereglage.dart';
import '../../commun/barre_outil.dart';
import '../../commun/curseur_gradue.dart';
import '../../commun/disposition_outil.dart';
import '../../commun/mots_entiers.dart';
import '../../commun/onglets_modes.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
import '../../theme/theme.dart';
import 'photo_balance_blancs.dart';
import 'preferences_balance_blancs.dart';
import 'textes_balance_blancs.dart';
import 'visuels_balance_blancs.dart';

const Rvb _neutre = (r: 1, g: 1, b: 1);

/// Outil 4 : la lumière de la scène, compensée (ou non) par le réglage de
/// balance des blancs de l'appareil. Trois modes : Découverte, Défi,
/// Pipette.
class EcranBalanceBlancs extends StatefulWidget {
  const EcranBalanceBlancs({
    super.key,
    this.prereglage,
    this.manches = manchesDefi,
    this.hasard,
    this.onDefiTermine,
    this.lirePhoto,
  });

  /// Réglages de départ : `sceneK`, `reglageK`, `modeBalanceBlancs`.
  final Prereglage? prereglage;

  /// Manches d'une partie du Défi : 5, ou 3 depuis le parcours. Seules les
  /// parties complètes (5 manches) comptent pour le meilleur score.
  final int manches;

  /// Tirage des lumières cachées (graine fixe dans les tests).
  final Random? hasard;

  /// Appelé à la fin d'une partie du Défi, avec son score en mireds.
  final ValueChanged<double>? onDefiTermine;

  /// Lecture de la photo de la pipette (remplacée dans les tests) ;
  /// `chargerPhotoBalanceBlancs` par défaut.
  final Future<PixelsPhoto> Function()? lirePhoto;

  @override
  State<EcranBalanceBlancs> createState() => _EcranBalanceBlancsState();
}

class _EcranBalanceBlancsState extends State<EcranBalanceBlancs> {
  late final Random _hasard = widget.hasard ?? Random();
  final _prefs = PreferencesBalanceBlancs.instance;

  late ModeBalanceBlancs _mode;

  // ── Découverte ──
  PrereglageLumiere? _scene;
  late double _sceneK;
  PrereglageLumiere? _prereglage;
  late double _reglageK;
  double _teinte = 0;

  /// Teinte dépliée à la main ; elle l'est d'office quand elle sert.
  bool _teinteOuverte = false;

  double get _teinteScene => _scene == null ? 0 : teinteDeLumiere(_scene!);
  bool get _teinteUtile => _teinteScene != 0 || _teinte != 0;

  // ── Défi ──
  int _manche = 1;
  late double _sceneDefi = lumiereCachee(_hasard);
  double _reglageDefi = departDefi;
  final List<double> _ecarts = [];
  bool _record = false;

  /// Numéro de la partie : un record enregistré après « Rejouer » ne
  /// s'affiche pas dans la partie suivante.
  int _partie = 0;

  bool get _valide => _ecarts.length == _manche;
  bool get _fini => _ecarts.length == widget.manches;
  bool get _partieComplete => widget.manches == manchesDefi;

  // ── Pipette ──
  PhotoPipette _photoPipette = PhotoPipette.chaude;
  static final Map<PhotoPipette, PixelsPhoto> _pixels = {};
  Offset? _point;
  MesurePipette? _mesure;
  Rvb? _correction;
  double? _estimeK;

  @override
  void initState() {
    super.initState();
    _mode =
        widget.prereglage?.modeBalanceBlancs ?? ModeBalanceBlancs.decouverte;
    _departDecouverte();
    _prefs.charger();
  }

  // Un préréglage aux mêmes kelvins (soleil et flash) n'est pas deviné :
  // on garde le premier. Un préréglage qui a une teinte (néon) ne l'est
  // jamais : une fiche qui demande 4 000 K ne demande pas un néon.
  static PrereglageLumiere? _prereglageDe(double k) {
    for (final p in PrereglageLumiere.values) {
      if (p.kelvin == k && teinteDeLumiere(p) == 0) return p;
    }
    return null;
  }

  static double _borner(num k) =>
      k.toDouble().clamp(kelvinMin, kelvinMax).toDouble();

  /// Réglage de l'appareil : à partir de [reglageMinK].
  static double _bornerReglage(num k) =>
      k.toDouble().clamp(reglageMinK, kelvinMax).toDouble();

  void _departDecouverte() {
    final p = widget.prereglage;
    _sceneK = _borner(p?.sceneK ?? PrereglageLumiere.soleil.kelvin);
    _scene = _prereglageDe(_sceneK);
    _reglageK = _bornerReglage(p?.reglageK ?? PrereglageLumiere.soleil.kelvin);
    _prereglage = _prereglageDe(_reglageK);
    _teinte = _prereglage == null ? 0 : teinteDeLumiere(_prereglage!);
    _teinteOuverte = false;
  }

  void _choisirScene(PrereglageLumiere p) => setState(() {
    _scene = p;
    _sceneK = p.kelvin;
  });

  void _choisirPrereglage(PrereglageLumiere p) => setState(() {
    _prereglage = p;
    _reglageK = p.kelvin;
    _teinte = teinteDeLumiere(p);
  });

  void _changerKelvin(double k) => setState(() {
    _reglageK = _bornerReglage(k);
    _prereglage = null;
  });

  void _changerTeinte(double t) =>
      setState(() => _teinte = (t * 10).round().clamp(-10, 10) / 10);

  // ── Défi ──

  Future<void> _valider() async {
    // Deux appuis dans la même image : un seul écart.
    if (_valide) return;
    final partie = _partie;
    setState(() => _ecarts.add(ecartDefiMired(_sceneDefi, _reglageDefi)));
    if (!_fini) return;
    final score = scoreDefi(_ecarts);
    widget.onDefiTermine?.call(score);
    if (!_partieComplete) return;
    final record = await _prefs.proposerScore(score);
    if (mounted && partie == _partie) setState(() => _record = record);
  }

  void _mancheSuivante() => setState(() {
    _manche++;
    _sceneDefi = lumiereCachee(_hasard);
    _reglageDefi = departDefi;
  });

  void _nouvellePartie() => setState(() {
    _partie++;
    _manche = 1;
    _ecarts.clear();
    _record = false;
    _sceneDefi = lumiereCachee(_hasard);
    _reglageDefi = departDefi;
  });

  // ── Pipette ──

  void _effacerMesure() {
    _point = null;
    _mesure = null;
    _correction = null;
    _estimeK = null;
  }

  void _choisirPhotoPipette(PhotoPipette p) => setState(() {
    _photoPipette = p;
    _effacerMesure();
  });

  Future<void> _mesurer(Offset point) async {
    final photoPipette = _photoPipette;
    // Photo décodée une seule fois, puis ses pixels sous chaque dominante.
    final PixelsPhoto photo;
    try {
      photo = await (widget.lirePhoto ?? chargerPhotoBalanceBlancs)();
    } catch (_) {
      return; // lecture en échec : le toucher suivant relit la photo
    }
    if (!mounted || photoPipette != _photoPipette) return;
    final pixels = _pixels[photoPipette] ??= pixelsSousDominante(
      photo,
      photoPipette.dominante,
    );
    final x = (point.dx * (pixels.largeur - 1)).round();
    final y = (point.dy * (pixels.hauteur - 1)).round();
    setState(() {
      // E13 : rien de la mesure précédente ne survit à la nouvelle.
      _effacerMesure();
      _point = point;
      final m = mesurerPipette(
        pixels.rgba,
        pixels.largeur,
        pixels.hauteur,
        x,
        y,
        reglageK: PrereglageLumiere.soleil.kelvin,
        lumiereK: photoPipette.lumiereK,
      );
      _mesure = m.mesure;
      _correction = m.correction;
      _estimeK = m.kelvin;
    });
  }

  void _reinitialiser() {
    switch (_mode) {
      case ModeBalanceBlancs.decouverte:
        setState(_departDecouverte);
      case ModeBalanceBlancs.defi:
        _nouvellePartie();
      case ModeBalanceBlancs.pipette:
        setState(_effacerMesure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nom = nomOutil(context.textes, OutilId.balanceBlancs);
    final apercu = switch (_mode) {
      ModeBalanceBlancs.decouverte => _apercuDecouverte(),
      ModeBalanceBlancs.defi => _apercuDefi(),
      ModeBalanceBlancs.pipette => _apercuPipette(),
    };
    return Scaffold(
      backgroundColor: context.couleurs.fond,
      appBar: barreOutil(
        context,
        titre: nom,
        aideReinitialiser: switch (_mode) {
          ModeBalanceBlancs.decouverte => context.textes.reglagesDeDepart,
          ModeBalanceBlancs.defi => context.textes.nouvellePartie,
          ModeBalanceBlancs.pipette => context.textes.bbAnnuler,
        },
        onReinitialiser: _reinitialiser,
      ),
      body: SafeArea(
        top: false,
        child: DispositionOutil(
          // La photo reste en haut pendant le réglage ; quand elle défile
          // (paysage), elle suit le sélecteur de mode, comme avant.
          fixe: _CadrePhoto(child: apercu.photo),
          placeFixe: 1 + apercu.avant.length,
          gauche: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                espace16,
                0,
                espace16,
                espace8,
              ),
              child: OngletsModes(
                modes: ModeBalanceBlancs.values,
                nom: (m) => nomModeOutil(context.textes, m),
                choisi: _mode,
                onChoix: (mode) => setState(() => _mode = mode),
              ),
            ),
            ...apercu.avant,
            ...apercu.apres,
          ],
          droite: switch (_mode) {
            ModeBalanceBlancs.decouverte => _reglagesDecouverte(),
            ModeBalanceBlancs.defi => _reglagesDefi(),
            ModeBalanceBlancs.pipette => _reglagesPipette(),
          },
        ),
      ),
    );
  }

  // ── Découverte ──

  _Apercu _apercuDecouverte() {
    final message = messageBalance(
      context.textes,
      sceneK: _sceneK,
      scene: _scene,
      teinteScene: _teinteScene,
      reglageK: _reglageK,
      prereglage: _prereglage,
      teinteReglage: _teinte,
    );
    return (
      avant: const [],
      photo: PhotoBalance(
        correction: coefficients(
          _sceneK,
          _reglageK,
          teinteAppliquee(_teinteScene, _teinte),
        ),
        badge: context.textes.bbSansDominante,
        semantique: context.textes.bbPhotoLue(message: message),
      ),
      apres: [
        _Aide(context.textes.bbAppuiLong),
        _Message(
          message: message,
          dominante: dominante(_sceneK, _reglageK),
          details: [
            explicationBalance(context.textes, _sceneK, _reglageK),
            messageTeinte(context.textes, _teinteScene, _teinte),
          ],
        ),
      ],
    );
  }

  List<Widget> _reglagesDecouverte() => [
    _Titre(context.textes.bbLumiereScene),
    _Pastilles(
      prereglages: PrereglageLumiere.values,
      choisie: _scene,
      semantique: (p) => context.textes.bbLumiereLue(
        kelvin: libelleKelvin(context.textes, p.kelvin),
        lumiere: nomLumiere(context.textes, p),
      ),
      onChoix: _choisirScene,
    ),
    _Titre(context.textes.bbReglageAppareil),
    _Pastilles(
      prereglages: prereglagesAppareil,
      choisie: _prereglage,
      semantique: (p) => semantiqueReglage(context.textes, p.kelvin, p),
      onChoix: _choisirPrereglage,
    ),
    const SizedBox(height: espace4),
    _CurseurTemperature(
      kelvin: _reglageK,
      detail: _prereglage == null
          ? context.textes.bbReglageLibre
          : context.textes.bbPrereglage(
              prereglage: nomLumiere(context.textes, _prereglage!),
            ),
      onKelvin: _changerKelvin,
    ),
    _Aide(context.textes.bbAideReglage),
    _Aide(context.textes.bbAideAuto),
    if (!_teinteUtile)
      Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.only(left: espace8),
          child: TextButton.icon(
            onPressed: () => setState(() => _teinteOuverte = !_teinteOuverte),
            icon: Icon(_teinteOuverte ? Icons.expand_less : Icons.expand_more),
            label: Text(context.textes.bbTeinteNeons),
          ),
        ),
      ),
    if (_teinteOuverte || _teinteUtile)
      CurseurGradue(
        nom: context.textes.bbTeinte,
        valeur: libelleTeinte(context.textes, _teinte),
        detail: context.textes.bbTeinteDetail,
        index: (_teinte * 10).round() + 10,
        indexMax: 20,
        crans: 10,
        aideMoins: context.textes.bbVersVert,
        aidePlus: context.textes.bbVersMagenta,
        onMoins: _teinte > -1 ? () => _changerTeinte(_teinte - 0.1) : null,
        onPlus: _teinte < 1 ? () => _changerTeinte(_teinte + 0.1) : null,
        onIndex: (i) => _changerTeinte((i - 10) / 10),
      ),
  ];

  // ── Défi ──

  _Apercu _apercuDefi() {
    final s = context.styles;
    final c = context.couleurs;
    final principal = s.corps.copyWith(fontWeight: FontWeight.w600);
    final secondaire = s.legende.copyWith(color: c.texteSecondaire);
    final meilleur = _prefs.meilleurScore.value;
    final score = _fini ? scoreDefi(_ecarts) : null;
    return (
      avant: [
        Padding(
          padding: const EdgeInsets.fromLTRB(espace16, 0, espace16, espace8),
          child: Semantics(
            header: true,
            child: Text(
              libelleManche(
                context.textes,
                _manche,
                widget.manches,
              ).toUpperCase(),
              style: s.legende.copyWith(
                color: c.accentTexte,
                fontWeight: FontWeight.w700,
                letterSpacing: 2,
              ),
            ),
          ),
        ),
      ],
      photo: PhotoBalance(
        correction: coefficients(_sceneDefi, _reglageDefi, 0),
        badge: context.textes.bbSansDominante,
        semantique: context.textes.bbPhotoInconnueLue,
      ),
      apres: [
        _Aide(context.textes.bbAppuiLong),
        Card(
          margin: const EdgeInsets.fromLTRB(
            espace16,
            espace12,
            espace16,
            espace8,
          ),
          child: Padding(
            padding: const EdgeInsets.all(espace16),
            child: Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!_valide)
                    Text(context.textes.bbConsigneDefi, style: principal)
                  else ...[
                    Text(
                      resultatManche(context.textes, _sceneDefi, _reglageDefi),
                      style: principal,
                    ),
                    if (score != null) ...[
                      const SizedBox(height: espace8),
                      Text(
                        context.textes.bbScoreNiveau(
                          score: libelleScore(context.textes, score),
                          niveau: nomNiveau(context.textes, niveauDefi(score)),
                        ),
                        style: s.sousTitre,
                      ),
                      if (_partieComplete && meilleur != null)
                        Padding(
                          padding: const EdgeInsets.only(top: espace4),
                          child: Text(
                            _record
                                ? context.textes.nouveauRecord
                                : context.textes.record(
                                    score: libelleMireds(
                                      context.textes,
                                      meilleur.toDouble(),
                                    ),
                                  ),
                            style: secondaire,
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.only(top: espace8),
                        child: Text(
                          context.textes.bbAideMireds,
                          style: secondaire,
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: espace12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: !_valide
                        ? FilledButton.icon(
                            onPressed: _valider,
                            icon: const Icon(Icons.check),
                            label: Text(context.textes.valider),
                          )
                        : _fini
                        ? FilledButton.icon(
                            onPressed: _nouvellePartie,
                            icon: const Icon(Icons.replay),
                            label: Text(context.textes.rejouer),
                          )
                        : FilledButton.icon(
                            onPressed: _mancheSuivante,
                            icon: const Icon(Icons.arrow_forward),
                            label: Text(context.textes.mancheSuivante),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _reglagesDefi() => [
    _Titre(context.textes.bbReglageAppareil),
    _CurseurTemperature(
      kelvin: _reglageDefi,
      actif: !_valide,
      onKelvin: (k) => setState(() => _reglageDefi = _bornerReglage(k)),
    ),
  ];

  // ── Pipette ──

  _Apercu _apercuPipette() {
    final s = context.styles;
    final c = context.couleurs;
    final secondaire = s.legende.copyWith(color: c.texteSecondaire);
    final alerte = switch (_mesure) {
      MesurePipette.tropColoree => context.textes.bbPipetteTropColoree,
      MesurePipette.brulee => context.textes.bbPipetteBrulee,
      MesurePipette.tropSombre => context.textes.bbPipetteTropSombre,
      MesurePipette.fauxNeutre => pipetteFauxNeutre(
        context.textes,
        _photoPipette.lumiereK,
        _estimeK!,
      ),
      _ => null,
    };
    return (
      avant: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: espace16),
          child: Wrap(
            spacing: espace8,
            children: [
              for (final p in PhotoPipette.values)
                ChoiceChip(
                  label: LibellePastille(nomPhotoPipette(context.textes, p)),
                  selected: p == _photoPipette,
                  onSelected: (_) => _choisirPhotoPipette(p),
                ),
            ],
          ),
        ),
      ],
      photo: PhotoBalance(
        dominante: _photoPipette.dominante,
        correction: _correction ?? _neutre,
        badge: context.textes.sansCorrection,
        semantique: context.textes.bbPhotoPipetteLue,
        onToucher: _mesurer,
        point: _point,
      ),
      apres: [
        _Aide(
          _correction == null
              ? context.textes.bbAidePipette
              : context.textes.bbAppuiLongPipette,
        ),
        if (_mesure != null)
          Card(
            margin: const EdgeInsets.fromLTRB(
              espace16,
              espace12,
              espace16,
              espace8,
            ),
            child: Padding(
              padding: const EdgeInsets.all(espace16),
              child: Semantics(
                liveRegion: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_mesure == MesurePipette.neutralisee) ...[
                      Text(
                        messagePipette(context.textes, _estimeK!),
                        style: s.corps.copyWith(fontWeight: FontWeight.w600),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: espace4),
                        child: Text(
                          context.textes.bbPipetteNeutralisee,
                          style: secondaire,
                        ),
                      ),
                    ],
                    if (alerte != null)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 20,
                            color: c.accent,
                          ),
                          const SizedBox(width: espace8),
                          Expanded(child: Text(alerte, style: s.corps)),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _reglagesPipette() => [
    _Titre(context.textes.bbTitrePipette),
    Padding(
      padding: const EdgeInsets.fromLTRB(espace16, 0, espace16, espace8),
      child: Text(
        context.textes.bbPipetteExplication,
        style: context.styles.corps.copyWith(
          color: context.couleurs.texteSecondaire,
        ),
      ),
    ),
  ];
}

/// Ce qui précède la photo quand elle défile, la photo, puis ce qui la suit.
typedef _Apercu = ({List<Widget> avant, Widget photo, List<Widget> apres});

/// Marges de la photo.
class _CadrePhoto extends StatelessWidget {
  const _CadrePhoto({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(espace16, espace4, espace16, 0),
    child: child,
  );
}

class _Aide extends StatelessWidget {
  const _Aide(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(espace16, espace8, espace16, 0),
    child: Text(
      texte,
      style: context.styles.legende.copyWith(
        color: context.couleurs.texteSecondaire,
      ),
    ),
  );
}

class _Titre extends StatelessWidget {
  const _Titre(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(espace16, espace12, espace16, espace4),
    child: Semantics(
      header: true,
      child: Text(
        texte.toUpperCase(),
        style: context.styles.legende.copyWith(
          color: context.couleurs.texteSecondaire,
          fontWeight: FontWeight.w700,
          letterSpacing: 2,
        ),
      ),
    ),
  );
}

/// Message sous la photo : une icône par dominante (pas seulement une
/// couleur), le message, puis le pourquoi et la teinte restante.
class _Message extends StatelessWidget {
  const _Message({
    required this.message,
    required this.dominante,
    required this.details,
  });

  final String message;
  final Dominante dominante;
  final List<String?> details;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final icone = switch (dominante) {
      Dominante.neutre => Icons.check_circle_outline,
      Dominante.bleue => Icons.ac_unit,
      Dominante.orange => Icons.local_fire_department_outlined,
    };
    return Card(
      margin: const EdgeInsets.fromLTRB(espace16, espace12, espace16, espace8),
      child: Padding(
        padding: const EdgeInsets.all(espace16),
        child: Semantics(
          liveRegion: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(child: Icon(icone, size: 20, color: c.accent)),
              const SizedBox(width: espace12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message,
                      style: s.corps.copyWith(fontWeight: FontWeight.w600),
                    ),
                    for (final d in details)
                      if (d != null)
                        Padding(
                          padding: const EdgeInsets.only(top: espace4),
                          child: Text(
                            d,
                            style: s.legende.copyWith(color: c.texteSecondaire),
                          ),
                        ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pastilles des préréglages, avec icône ; [choisie] `null` : aucune.
class _Pastilles extends StatelessWidget {
  const _Pastilles({
    required this.prereglages,
    required this.choisie,
    required this.semantique,
    required this.onChoix,
  });

  /// Les sept lumières de la scène, ou les six réglages de l'appareil.
  final List<PrereglageLumiere> prereglages;
  final PrereglageLumiere? choisie;
  final String Function(PrereglageLumiere) semantique;
  final ValueChanged<PrereglageLumiere> onChoix;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: espace16),
      child: Wrap(
        spacing: espace8,
        children: [
          for (final p in prereglages)
            ChoiceChip(
              avatar: Icon(iconeLumiere(p), size: 18),
              label: LibellePastille(
                nomPrereglage(context.textes, p),
                semantique: semantique(p),
              ),
              selected: p == choisie,
              showCheckmark: false,
              onSelected: (_) => onChoix(p),
            ),
        ],
      ),
    );
  }
}

/// Température de l'appareil : curseur régulier en mireds, kelvins
/// croissants vers la droite, de [reglageMinK] à [kelvinMax].
class _CurseurTemperature extends StatelessWidget {
  const _CurseurTemperature({
    required this.kelvin,
    required this.onKelvin,
    this.detail,
    this.actif = true,
  });

  final double kelvin;
  final String? detail;
  final bool actif;
  final ValueChanged<double> onKelvin;

  @override
  Widget build(BuildContext context) {
    final plusBas = actif ? kelvinVoisin(kelvin, -1, minK: reglageMinK) : null;
    final plusHaut = actif ? kelvinVoisin(kelvin, 1) : null;
    return CurseurGradue(
      nom: context.textes.bbTemperature,
      valeur: libelleKelvin(context.textes, kelvin),
      detail: detail,
      index: indexDeKelvin(kelvin) - indexReglageMin,
      indexMax: pasTemperature - indexReglageMin,
      crans: 10,
      aideMoins: context.textes.bbTemperatureBasse,
      aidePlus: context.textes.bbTemperatureHaute,
      onMoins: plusBas == null ? null : () => onKelvin(plusBas),
      onPlus: plusHaut == null ? null : () => onKelvin(plusHaut),
      onIndex: (i) {
        if (actif) onKelvin(kelvinDeIndex(i + indexReglageMin));
      },
    );
  }
}
