import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../calcul/balance_blancs.dart';
import '../../calcul/identifiants.dart';
import '../../calcul/image_lineaire.dart';
import '../../calcul/prereglage.dart';
import '../../calcul/raw.dart';
import '../../commun/barre_outil.dart';
import '../../commun/blocs_outil.dart';
import '../../commun/curseur_gradue.dart';
import '../../commun/disposition_outil.dart';
import '../../commun/message_reessayer.dart';
import '../../commun/mots_entiers.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
import '../../theme/theme.dart';
import '../balance_blancs/ecran_balance_blancs.dart';
import '../balance_blancs/textes_balance_blancs.dart' show libelleKelvin;
import '../compression_jpeg/ecran_compression_jpeg.dart';
import '../exposition/textes_exposition.dart' show ecartIL;
import 'extraits_raw.dart';
import 'textes_raw.dart';
import 'traitement_raw.dart';

/// Outil 5 : du photosite au fichier, en six pages, sur un extrait agrandi.
class EcranRaw extends StatefulWidget {
  const EcranRaw({super.key, this.prereglage, this.calculer, this.lireScenes});

  /// Page de départ : `etapeRaw`.
  final Prereglage? prereglage;

  /// Calcul d'une vue (dans un isolate par défaut ; direct dans les tests).
  final Future<Uint8List> Function(DemandeVue, ImageLineaire)? calculer;

  /// Lecture des extraits (remplacée dans les tests) ; `chargerScenes` par
  /// défaut.
  final Future<Map<ExtraitRaw, ImageLineaire>> Function()? lireScenes;

  @override
  State<EcranRaw> createState() => _EcranRawState();
}

class _EcranRawState extends State<EcranRaw> {
  late EtapeRaw _etape = widget.prereglage?.etapeRaw ?? EtapeRaw.photosites;
  ExtraitRaw _extrait = ExtraitRaw.paysage;

  // Page 1 : exposition, en tiers d'IL.
  int _tiers = 0;
  // Page 2 : filtres colorés visibles, sinon valeurs brutes en gris.
  bool _filtres = false;
  // Page 3 : méthode (null : mosaïque) ; appui long : scène d'origine.
  Dematricage? _methode = Dematricage.bilineaire;
  bool _avant = false;
  // Page 4 : balance appliquée, et son réglage.
  bool _balance = false;
  double _reglageK = lumiereExtraitsK;
  // Page 5 : dosage de la courbe, de 0 (linéaire) à 1 (sRGB).
  double _dosage = 0;
  // Page 6 : fichier, correction au développement. La page s'ouvre sur
  // la photo ratée (correction nulle) : c'est l'adhérent qui la corrige.
  FormatFichier _format = FormatFichier.raw;
  int _correction = 0;

  /// Extraits décodés ; `null` pendant le chargement.
  Map<ExtraitRaw, ImageLineaire>? _scenes;

  /// Lecture des extraits en échec : message et « Réessayer ».
  bool _illisible = false;
  ImageLineaire? get _scene => _scenes?[_extrait];

  /// Vues déjà calculées : revenir sur une page est instantané. Au plus
  /// [_vuesGardees] (256 Ko chacune) : les plus anciennes sont oubliées.
  final Map<DemandeVue, ui.Image> _cache = {};
  static const int _vuesGardees = 48;
  final Map<NiveauxOmbres, ui.Image> _degrades = {};
  ui.Image? _image;
  DemandeVue? _attendue;

  /// Un seul calcul à la fois : la boucle de [_afficher] prend toujours la
  /// dernière demande.
  bool _calculEnCours = false;

  final TransformationController _zoom = TransformationController();
  double _cote = 0;

  Future<Uint8List> Function(DemandeVue, ImageLineaire) get _calculer =>
      widget.calculer ?? calculerEnIsolate;

  @override
  void initState() {
    super.initState();
    _lireScenes();
    for (final codage in NiveauxOmbres.values) {
      _versImage(pixelsDegrade(codage), 256, 1).then((im) {
        if (!mounted) return im.dispose();
        setState(() => _degrades[codage] = im);
      });
    }
  }

  void _lireScenes() {
    (widget.lireScenes ?? chargerScenes)().then(
      (scenes) {
        if (!mounted) return;
        // La légende dépend de la scène : la redessiner sans attendre l'image.
        setState(() => _scenes = scenes);
        _afficher();
      },
      onError: (Object _) {
        if (mounted) setState(() => _illisible = true);
      },
    );
  }

  void _reessayer() {
    setState(() => _illisible = false);
    _lireScenes();
  }

  @override
  void dispose() {
    for (final im in _cache.values) {
      im.dispose();
    }
    for (final im in _degrades.values) {
      im.dispose();
    }
    _zoom.dispose();
    super.dispose();
  }

  static Future<ui.Image> _versImage(Uint8List rgba, int l, int h) {
    final fini = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      rgba,
      l,
      h,
      ui.PixelFormat.rgba8888,
      fini.complete,
    );
    return fini.future;
  }

  DemandeVue get _demande => demandeVue(
    etape: _etape,
    extrait: _extrait,
    tiers: _tiers,
    filtres: _filtres,
    methode: _methode,
    avant: _avant,
    balance: _balance,
    reglageK: _reglageK,
    dosage: _dosage,
    format: _format,
    correction: _correction,
  );

  Future<void> _afficher() async {
    final scenes = _scenes;
    if (scenes == null) return;
    final demande = _demande;
    _attendue = demande;
    final deja = _cache[demande];
    if (deja != null) {
      setState(() => _image = deja);
      return;
    }
    // Un calcul tourne déjà : sa boucle prendra cette demande ensuite.
    if (_calculEnCours) return;
    _calculEnCours = true;
    try {
      while (mounted) {
        final d = _attendue!;
        var im = _cache[d];
        if (im == null) {
          final rgba = await _calculer(d, scenes[d.extrait]!);
          final nouvelle = await _versImage(rgba, coteExtrait, coteExtrait);
          if (!mounted) return nouvelle.dispose();
          _garder(d, nouvelle);
          im = nouvelle;
        }
        if (_attendue == d) {
          setState(() => _image = im);
          return;
        }
      }
    } finally {
      _calculEnCours = false;
    }
  }

  /// Met [im] en cache ; au-delà de [_vuesGardees], oublie la plus ancienne
  /// vue, jamais celle qui est affichée.
  void _garder(DemandeVue d, ui.Image im) {
    if (_cache.length >= _vuesGardees) {
      final k = _cache.keys.firstWhere((k) => _cache[k] != _image);
      _cache.remove(k)!.dispose();
    }
    _cache[d] = im;
  }

  void _changer(VoidCallback modification) {
    setState(modification);
    _afficher();
  }

  void _choisirExtrait(ExtraitRaw e) {
    if (e == _extrait) return;
    _changer(() => _extrait = e);
    _zoomer();
  }

  void _allerA(EtapeRaw e) {
    _changer(() {
      _etape = e;
      _avant = false;
    });
    _zoomer();
  }

  /// Côté de l'extrait affiché, lu pendant la mise en page : il change avec
  /// la place laissée à la photo (rotation, taille du texte). Le zoom est
  /// recalculé juste après l'affichage, pour montrer la même zone.
  void _mesurerCote(double cote) {
    if (cote == _cote) return;
    _cote = cote;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _zoomer();
    });
  }

  /// Zoom d'ouverture : la mosaïque ne se voit qu'agrandie (page 2, au
  /// centre) ; le dématriçage, sur sa zone la plus parlante.
  void _zoomer() {
    final centre = switch (_etape) {
      EtapeRaw.matriceBayer => (128.0, 128.0),
      EtapeRaw.dematricage => _extrait.zoneDetails,
      _ => null,
    };
    if (centre == null || _cote <= 0) {
      _zoom.value = Matrix4.identity();
      return;
    }
    const echelle = 4.0;
    double decalage(double c) => (_cote / 2 - echelle * c * _cote / coteExtrait)
        .clamp(-(echelle - 1) * _cote, 0.0);
    _zoom.value = Matrix4.identity()
      ..translateByDouble(decalage(centre.$1), decalage(centre.$2), 0, 1)
      ..scaleByDouble(echelle, echelle, 1, 1);
  }

  void _reinitialiser() {
    _changer(() {
      _tiers = 0;
      _filtres = false;
      _methode = Dematricage.bilineaire;
      _avant = false;
      _balance = false;
      _reglageK = lumiereExtraitsK;
      _dosage = 0;
      _format = FormatFichier.raw;
      _correction = 0;
    });
    _zoomer();
  }

  String get _legende => switch ((_etape, _scene)) {
    (_, null) => context.textes.rawAideZoom,
    (EtapeRaw.photosites, final scene?) => legendePhotosites(
      context.textes,
      partSatureeGris(scene, _tiers),
    ),
    (EtapeRaw.dematricage, _) =>
      '${legendeMethode(context.textes, _methode)} ${context.textes.rawAideAvantApres}',
    (EtapeRaw.rawContreJpeg, _) => legendeRawJpeg(context.textes, _correction),
    _ => context.textes.rawAideZoom,
  };

  @override
  Widget build(BuildContext context) {
    final nom = nomOutil(context.textes, OutilId.raw);
    final c = context.couleurs;
    final s = context.styles;
    final i = _etape.index;
    final n = EtapeRaw.values.length;
    return Scaffold(
      backgroundColor: c.fond,
      appBar: barreOutil(
        context,
        titre: nom,
        aideReinitialiser: context.textes.reglagesDeDepart,
        onReinitialiser: _reinitialiser,
      ),
      body: DispositionOutil(
        // L'extrait reste en haut pendant les réglages ; quand il défile
        // (paysage), il suit le titre et le choix de l'extrait.
        fixe: Padding(
          padding: const EdgeInsets.symmetric(horizontal: espace16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: Center(
                  heightFactor: 1,
                  child: VueExtrait(
                    image: _image,
                    zoom: _zoom,
                    semantique:
                        '${semantiqueExtrait(context.textes, _etape, nomExtrait(context.textes, _extrait))} '
                        '${_extrait.photo.description(context.textes)}',
                    onAvant: _etape == EtapeRaw.dematricage
                        ? (v) => _changer(() => _avant = v)
                        : null,
                    onCote: _mesurerCote,
                    onReessayer: _illisible ? _reessayer : null,
                  ),
                ),
              ),
              const SizedBox(height: espace4),
              Text(_extrait.photo.credit(context.textes), style: s.legende),
            ],
          ),
        ),
        placeFixe: 2,
        // Chaque page s'ouvre par le haut.
        page: _etape,
        gauche: [
          Padding(
            padding: const EdgeInsets.fromLTRB(espace16, 0, espace16, espace8),
            child: Semantics(
              header: true,
              child: MotsEntiers(
                child: Text(
                  '${i + 1}. ${titreEtape(context.textes, _etape)}'
                      .toUpperCase(),
                  style: s.legende.copyWith(
                    color: c.accentTexte,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: espace16),
            child: Wrap(
              spacing: espace8,
              children: [
                for (final e in ExtraitRaw.values)
                  ChoiceChip(
                    label: LibellePastille(nomExtrait(context.textes, e)),
                    selected: e == _extrait,
                    onSelected: (_) => _choisirExtrait(e),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(espace16, espace8, espace16, 0),
            // Page 6 : la légende guide pas à pas, TalkBack l'annonce.
            child: Semantics(
              liveRegion: _etape == EtapeRaw.rawContreJpeg,
              child: MotsEntiers(
                child: Text(
                  _legende,
                  style: _etape == EtapeRaw.rawContreJpeg
                      ? s.corps
                      : s.legende.copyWith(color: c.texteSecondaire),
                ),
              ),
            ),
          ),
        ],
        droite: [
          // Page 6 : on essaie d'abord, l'explication vient après.
          if (_etape != EtapeRaw.rawContreJpeg) _explication(),
          ...switch (_etape) {
            EtapeRaw.photosites => _reglagesPhotosites(),
            EtapeRaw.matriceBayer => _reglagesBayer(),
            EtapeRaw.dematricage => _reglagesDematricage(),
            EtapeRaw.balanceEtCouleurs => _reglagesBalance(),
            EtapeRaw.courbeGamma => _reglagesCourbe(),
            EtapeRaw.rawContreJpeg => _reglagesRawJpeg(),
          },
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            espace16,
            espace4,
            espace16,
            espace4,
          ),
          child: LayoutBuilder(
            builder: (context, contraintes) {
              final etroit = contraintes.maxWidth < 400;
              final precedent = i > 0
                  ? () => _allerA(EtapeRaw.values[i - 1])
                  : null;
              final suivant = i < n - 1
                  ? () => _allerA(EtapeRaw.values[i + 1])
                  : null;
              return Row(
                children: [
                  if (etroit)
                    IconButton.outlined(
                      onPressed: precedent,
                      tooltip: context.textes.precedent,
                      icon: const Icon(Icons.arrow_back),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: precedent,
                      icon: const Icon(Icons.arrow_back),
                      label: Text(context.textes.precedent),
                    ),
                  Expanded(
                    child: Text(
                      '${i + 1} / $n',
                      textAlign: TextAlign.center,
                      semanticsLabel: context.textes.pageNumero(
                        numero: '${i + 1}',
                        total: '$n',
                      ),
                      style: s.corps.copyWith(color: c.texteSecondaire),
                    ),
                  ),
                  if (etroit)
                    IconButton.filled(
                      // Bouton principal : olive, comme les FilledButton.
                      style: IconButton.styleFrom(
                        backgroundColor: c.boutonFond,
                        foregroundColor: c.boutonTexte,
                      ),
                      onPressed: suivant,
                      tooltip: context.textes.suivant,
                      icon: const Icon(Icons.arrow_forward),
                    )
                  else
                    FilledButton.icon(
                      onPressed: suivant,
                      icon: const Icon(Icons.arrow_forward),
                      label: Text(context.textes.suivant),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _explication() => Card(
    margin: const EdgeInsets.fromLTRB(espace16, espace8, espace16, espace8),
    child: Padding(
      padding: const EdgeInsets.all(espace16),
      child: MotsEntiers(
        child: Text(
          explicationEtape(context.textes, _etape),
          style: context.styles.corps,
        ),
      ),
    ),
  );

  Widget _intertitre(String texte) => Padding(
    padding: const EdgeInsets.fromLTRB(espace16, espace12, espace16, espace8),
    child: Semantics(
      header: true,
      child: MotsEntiers(
        child: Text(
          texte,
          style: context.styles.corps.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    ),
  );

  List<Widget> _reglagesPhotosites() {
    final s = context.styles;
    final c = context.couleurs;
    return [
      CurseurGradue(
        nom: context.textes.reglageExposition,
        valeur: ecartIL(context.textes, _tiers),
        index: _tiers + 9,
        indexMax: 18,
        aideMoins: context.textes.moinsDeLumiereAide,
        aidePlus: context.textes.plusDeLumiereAide,
        onMoins: _tiers > -9 ? () => _changer(() => _tiers--) : null,
        onPlus: _tiers < 9 ? () => _changer(() => _tiers++) : null,
        onIndex: (v) {
          if (v - 9 != _tiers) _changer(() => _tiers = v - 9);
        },
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(espace16, espace16, espace16, 0),
        child: Semantics(
          header: true,
          child: MotsEntiers(
            child: Text(
              context.textes.rawTitreNiveaux,
              style: s.legende.copyWith(
                color: c.texteSecondaire,
                fontWeight: FontWeight.w700,
                letterSpacing: 2,
              ),
            ),
          ),
        ),
      ),
      for (final b in NiveauxOmbres.values)
        Padding(
          padding: const EdgeInsets.fromLTRB(espace16, espace8, espace16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(libelleNiveaux(context.textes, b), style: s.legende),
              const SizedBox(height: espace4),
              ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: 22,
                    width: double.infinity,
                    child: RawImage(
                      image: _degrades[b],
                      fit: BoxFit.fill,
                      filterQuality: FilterQuality.none,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          espace16,
          espace8,
          espace16,
          espace8,
        ),
        child: MotsEntiers(
          child: Text(
            context.textes.rawLegendeNiveaux,
            style: s.legende.copyWith(color: c.texteSecondaire),
          ),
        ),
      ),
    ];
  }

  List<Widget> _reglagesBayer() => [
    ChoixPastilles(
      titre: context.textes.rawAffichageMosaique,
      valeurs: const [false, true],
      nom: (v) => v
          ? context.textes.rawFiltresColores
          : context.textes.rawValeursBrutes,
      choisie: _filtres,
      onChoix: (v) => _changer(() => _filtres = v),
    ),
    const SizedBox(height: espace8),
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: espace16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SchemaBayer(),
          const SizedBox(width: espace16),
          Flexible(
            child: MotsEntiers(
              child: Text(
                context.textes.rawRepartitionBayer,
                style: context.styles.corps,
              ),
            ),
          ),
        ],
      ),
    ),
    const SizedBox(height: espace12),
  ];

  List<Widget> _reglagesDematricage() => [
    ChoixPastilles<Dematricage?>(
      titre: context.textes.rawMethode,
      valeurs: const [null, ...Dematricage.values],
      nom: (m) => nomMethode(context.textes, m),
      choisie: _methode,
      onChoix: (v) => _changer(() => _methode = v),
    ),
  ];

  /// Régler la température, c'est appliquer la balance : le curseur
  /// n'est jamais sans effet.
  void _reglerBalance(double k) => _changer(() {
    _reglageK = k;
    _balance = true;
  });

  List<Widget> _reglagesBalance() {
    final plusBas = kelvinVoisin(_reglageK, -1);
    final plusHaut = kelvinVoisin(_reglageK, 1);
    return [
      ChoixPastilles(
        titre: context.textes.reglageBalanceBlancs,
        valeurs: const [false, true],
        nom: (v) => v
            ? context.textes.rawBalanceAppliquee
            : context.textes.rawBalanceBrut,
        choisie: _balance,
        onChoix: (v) => _changer(() => _balance = v),
      ),
      const SizedBox(height: espace8),
      CurseurGradue(
        nom: context.textes.rawReglageAppareil,
        valeur: libelleKelvin(context.textes, _reglageK),
        detail: context.textes.rawLumiereScene(
          kelvin: libelleKelvin(context.textes, lumiereExtraitsK),
        ),
        index: indexDeKelvin(_reglageK),
        indexMax: pasTemperature,
        crans: 10,
        aideMoins: context.textes.bbTemperatureBasse,
        aidePlus: context.textes.bbTemperatureHaute,
        onMoins: plusBas == null ? null : () => _reglerBalance(plusBas),
        onPlus: plusHaut == null ? null : () => _reglerBalance(plusHaut),
        onIndex: (i) => _reglerBalance(kelvinDeIndex(i)),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          espace16,
          espace8,
          espace16,
          espace8,
        ),
        child: OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const EcranBalanceBlancs()),
          ),
          icon: const Icon(Icons.wb_auto_outlined),
          label: Text(context.textes.rawLienBalance),
        ),
      ),
    ];
  }

  void _doser(double d) =>
      _changer(() => _dosage = (d * 20).round().clamp(0, 20) / 20);

  List<Widget> _reglagesCourbe() => [
    CurseurGradue(
      nom: context.textes.rawCourbeCurseur,
      valeur: libelleCourbe(context.textes, _dosage),
      detail: libelleGrisMoyen(context.textes, _dosage),
      index: (_dosage * 20).round(),
      indexMax: 20,
      crans: 5,
      aideMoins: context.textes.rawMoinsDeCourbe,
      aidePlus: context.textes.rawPlusDeCourbe,
      onMoins: _dosage > 0 ? () => _doser(_dosage - 0.05) : null,
      onPlus: _dosage < 1 ? () => _doser(_dosage + 0.05) : null,
      onIndex: (i) => _doser(i / 20),
    ),
    Padding(
      padding: const EdgeInsets.fromLTRB(espace16, espace8, espace16, espace4),
      child: Center(child: GraphiqueCourbe(dosage: _dosage)),
    ),
    Padding(
      padding: const EdgeInsets.fromLTRB(espace16, 0, espace16, espace12),
      child: MotsEntiers(
        child: Text(
          context.textes.rawLectureCourbe,
          textAlign: TextAlign.center,
          style: context.styles.legende.copyWith(
            color: context.couleurs.texteSecondaire,
          ),
        ),
      ),
    ),
  ];

  List<Widget> _reglagesRawJpeg() {
    return [
      _intertitre(context.textes.rawTitreCorriger),
      CurseurGradue(
        nom: context.textes.rawAssombrirPhoto,
        valeur: ecartIL(context.textes, _correction),
        detail: detailCorrection(context.textes),
        index: _correction + tiersPrise,
        indexMax: tiersPrise,
        aideMoins: context.textes.assombrir,
        aidePlus: context.textes.eclaircir,
        onMoins: _correction > -tiersPrise
            ? () => _changer(() => _correction--)
            : null,
        onPlus: _correction < 0 ? () => _changer(() => _correction++) : null,
        onIndex: (v) {
          final correction = v - tiersPrise;
          if (correction != _correction) {
            _changer(() => _correction = correction);
          }
        },
      ),
      _intertitre(context.textes.rawTitreComparer),
      ChoixPastilles(
        titre: context.textes.rawFormatFichier,
        valeurs: FormatFichier.values,
        nom: nomFormat,
        choisie: _format,
        onChoix: (v) => _changer(() => _format = v),
      ),
      const SizedBox(height: espace8),
      if (_scene case final scene?)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: espace16),
          child: Semantics(
            liveRegion: true,
            child: MotsEntiers(
              child: Text(
                resultatRawJpeg(
                  context.textes,
                  _format,
                  _correction,
                  partEcretee(scene, FormatFichier.jpeg),
                ),
                style: context.styles.corps,
              ),
            ),
          ),
        ),
      _intertitre(context.textes.rawTitrePourquoi),
      _explication(),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: espace16),
        child: OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const EcranCompressionJpeg(),
            ),
          ),
          icon: const Icon(Icons.compress),
          label: Text(context.textes.rawLienCompression),
        ),
      ),
      const SizedBox(height: espace12),
    ];
  }
}

/// L'extrait agrandi, pixels nets (sans lissage), zoom par pincement. Carré,
/// le plus grand que permet la place donnée.
class VueExtrait extends StatelessWidget {
  const VueExtrait({
    super.key,
    required this.image,
    required this.zoom,
    required this.semantique,
    this.onAvant,
    this.onCote,
    this.onReessayer,
  });

  final ui.Image? image;
  final TransformationController zoom;
  final String semantique;

  /// Appui long (vrai) puis relâché (faux), si non null.
  final ValueChanged<bool>? onAvant;

  /// Côté affiché, en dp, à chaque mise en page (pour placer le zoom).
  final ValueChanged<double>? onCote;

  /// Photo illisible, si non null : message et « Réessayer » à la place du
  /// sablier.
  final VoidCallback? onReessayer;

  @override
  Widget build(BuildContext context) {
    final avant = onAvant, reessayer = onReessayer;
    return Semantics(
      image: true,
      label: semantique,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(rayonCarte),
        child: AspectRatio(
          aspectRatio: 1,
          child: LayoutBuilder(
            builder: (context, contraintes) {
              onCote?.call(contraintes.maxWidth);
              return ColoredBox(
                color: context.couleurs.surface,
                child: image == null
                    ? reessayer != null
                          ? MessageReessayer(
                              message: context.textes.photoIllisible,
                              onReessayer: reessayer,
                            )
                          : const Center(child: CircularProgressIndicator())
                    : GestureDetector(
                        onLongPressStart: avant == null
                            ? null
                            : (_) => avant(true),
                        onLongPressEnd: avant == null
                            ? null
                            : (_) => avant(false),
                        onLongPressCancel: avant == null
                            ? null
                            : () => avant(false),
                        child: InteractiveViewer(
                          transformationController: zoom,
                          maxScale: 16,
                          child: RawImage(
                            image: image,
                            fit: BoxFit.fill,
                            filterQuality: FilterQuality.none,
                          ),
                        ),
                      ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// La courbe tonale : valeur linéaire (abscisse) → valeur affichée
/// (ordonnée), avec la diagonale (aucune courbe) et le gris moyen.
class GraphiqueCourbe extends StatelessWidget {
  const GraphiqueCourbe({super.key, required this.dosage});

  final double dosage;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 160,
        child: CustomPaint(
          painter: _PeintreCourbe(
            dosage: dosage,
            trait: c.accent,
            grille: c.trait,
            fond: c.surface,
          ),
        ),
      ),
    );
  }
}

class _PeintreCourbe extends CustomPainter {
  _PeintreCourbe({
    required this.dosage,
    required this.trait,
    required this.grille,
    required this.fond,
  });

  final double dosage;
  final Color trait, grille, fond;

  @override
  void paint(Canvas canvas, Size taille) {
    Offset point(double x, double y) =>
        Offset(x * taille.width, (1 - y) * taille.height);
    canvas.drawRect(Offset.zero & taille, Paint()..color = fond);
    final fin = Paint()
      ..color = grille
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    canvas.drawRect(Offset.zero & taille, fin);
    canvas.drawLine(point(0, 0), point(1, 1), fin);
    final g = courbeTonale(0.18, dosage);
    canvas.drawLine(point(0.18, 0), point(0.18, g), fin);
    canvas.drawLine(point(0, g), point(0.18, g), fin);
    final chemin = Path()..moveTo(0, taille.height);
    for (var i = 1; i <= 100; i++) {
      final x = i / 100;
      final p = point(x, courbeTonale(x, dosage));
      chemin.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      chemin,
      Paint()
        ..color = trait
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );
    canvas.drawCircle(point(0.18, g), 4, Paint()..color = trait);
  }

  @override
  bool shouldRepaint(_PeintreCourbe ancien) =>
      ancien.dosage != dosage ||
      ancien.trait != trait ||
      ancien.grille != grille ||
      ancien.fond != fond;
}

/// Motif RGGB sur 4 × 4 photosites, avec la lettre de chaque filtre (pas
/// seulement sa couleur).
class SchemaBayer extends StatelessWidget {
  const SchemaBayer({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.textes;
    final filtres = {
      CouleurBayer.rouge: (t.rawLettreRouge, const Color(0xFFB8322E)),
      CouleurBayer.vert: (t.rawLettreVert, const Color(0xFF2E7D3E)),
      CouleurBayer.bleu: (t.rawLettreBleu, const Color(0xFF2F5CB8)),
    };
    return ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var y = 0; y < 4; y++)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var x = 0; x < 4; x++)
                  Container(
                    width: 24,
                    height: 24,
                    margin: const EdgeInsets.all(1),
                    alignment: Alignment.center,
                    color: filtres[couleurBayer(x, y)]!.$2,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        filtres[couleurBayer(x, y)]!.$1,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
