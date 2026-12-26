import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app/navigation.dart';
import '../../calcul/composition.dart';
import '../../calcul/developpement.dart';
import '../../calcul/fiches.dart' show FicheSujet;
import '../../calcul/identifiants.dart';
import '../../commun/avant_apres.dart';
import '../../commun/barre_outil.dart';
import '../../commun/calcul_lourd.dart';
import '../../commun/curseur_gradue.dart';
import '../../commun/disposition_outil.dart';
import '../../commun/format_nombres.dart';
import '../../commun/message_reessayer.dart';
import '../../commun/mots_entiers.dart';
import '../../commun/plateforme.dart';
import '../../commun/vue_histogramme.dart';
import '../../fiches/donnees_fiches.dart';
import '../../fiches/ecran_liste_fiches.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
import '../../theme/theme.dart';
import '../composition/textes_composition.dart' show libelleFormat;
import '../exposition/textes_exposition.dart' show ecartIL;
import 'editeur_courbe.dart';
import 'images_substitution.dart';
import 'photos_developpement.dart';
import 'textes_developpement.dart';
import 'traitement_developpement.dart';

/// Hauteur disponible en dessous de laquelle l'histogramme défile avec les
/// réglages : gardé en haut, il laisserait trop peu de place à la photo
/// (petit écran, ou bandeau de consigne du parcours en bas).
const double hauteurMinHistogrammeFixe = 500;

/// Nombre de pages : les 8 étapes de la chaîne, puis le développement libre.
final int nombrePages = EtapeDeveloppement.values.length + 1;

/// Cadre centré au [format] donné, en coordonnées normalisées : [taille]
/// est la part du plus grand cadre de ce format qui tient dans l'image
/// (1 = le plus grand), pour que chaque cran du curseur change le cadre.
Rectangle<double> cadreRecadrage(FormatCadre format, double taille) {
  const l = largeurApercu * 1.0, h = hauteurApercu * 1.0;
  final w = min(l, h * format.rapport) * taille;
  final px = contraindreCadre(
    Rectangle(
      l / 2 - w / 2,
      h / 2 - w / format.rapport / 2,
      w,
      w / format.rapport,
    ),
    const Rectangle(0, 0, l, h),
    format,
  );
  return Rectangle(
    px.left / l,
    px.top / h,
    min(px.width / l, 1 - px.left / l),
    min(px.height / h, 1 - px.top / h),
  );
}

/// Outil 9, Développer un RAW : 8 pages dans l'ordre de la chaîne, chacune
/// avec avant / après et histogramme, puis le développement libre.
class EcranDeveloppement extends StatefulWidget {
  const EcranDeveloppement({
    super.key,
    this.etape,
    this.calculer,
    this.web = surLeWeb,
  });

  /// Vrai dans un navigateur, où les calculs longs attendent la fin du geste.
  final bool web;

  /// Étape d'ouverture (depuis le parcours) ; la première si `null`.
  final EtapeDeveloppement? etape;

  /// Calcul d'une image développée (remplacé dans les tests) ; par défaut
  /// dans un isolate.
  final Future<ResultatDeveloppement> Function(DemandeDeveloppement)? calculer;

  @override
  State<EcranDeveloppement> createState() => _EcranDeveloppementState();
}

class _EcranDeveloppementState extends State<EcranDeveloppement> {
  late int _page = widget.etape?.index ?? 0;
  ReglagesDeveloppement _reglages = ReglagesDeveloppement.neutres;
  bool _jpeg = false;

  // Recadrage : format (null = image entière) et taille du cadre.
  FormatCadre? _format;
  double _taille = 1;

  // Les bleus et les cyans font le ciel : à fond, « Rouges : teinte »
  // ne change presque rien à la photo (5,5 % de rouges).
  BandeTeinte _bande = BandeTeinte.bleu;

  ui.Image? _avant, _apres;

  /// Réglages de l'image « Avant » affichée ; « Après » à recalculer.
  ReglagesDeveloppement _avantCalcule = ReglagesDeveloppement.neutres;
  bool _apresARefaire = false;
  Histogramme? _histogramme;
  bool _enCours = false, _aRefaire = false, _calculGrand = false;
  late final PauseGeste _pause = PauseGeste(web: widget.web);

  /// Photo illisible à l'ouverture : message et « Réessayer ».
  bool _illisible = false;

  Future<ResultatDeveloppement> Function(DemandeDeveloppement) get _calculer =>
      widget.calculer ?? developperEnIsolate;

  @override
  void initState() {
    super.initState();
    _initialiser();
  }

  Future<void> _initialiser() async {
    try {
      final r = await _calculer(
        const DemandeDeveloppement(reglages: ReglagesDeveloppement.neutres),
      );
      final im = await _versImage(r);
      if (!mounted) return im.dispose();
      setState(() {
        _avant = im;
        _apres ??= im.clone();
        _histogramme ??= r.histogramme;
      });
      _avantCalcule = ReglagesDeveloppement.neutres;
    } catch (_) {
      if (mounted) setState(() => _illisible = true);
    }
  }

  void _reessayer() {
    setState(() => _illisible = false);
    _initialiser();
  }

  void _signaler(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: MotsEntiers(child: Text(message))));

  @override
  void dispose() {
    _avant?.dispose();
    _apres?.dispose();
    super.dispose();
  }

  static Future<ui.Image> _versImage(ResultatDeveloppement r) {
    final fini = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      r.rgba,
      r.largeur,
      r.hauteur,
      ui.PixelFormat.rgba8888,
      fini.complete,
    );
    return fini.future;
  }

  /// « Avant » : la photo d'origine au même cadre que « Après », pour
  /// comparer le même endroit (sauf au recadrage). La distorsion n'y est
  /// pas corrigée à l'étape qui la règle.
  ReglagesDeveloppement get _reglagesAvant => _page == 0
      ? ReglagesDeveloppement.neutres
      : ReglagesDeveloppement(
          angleDeg: _reglages.angleDeg,
          cadre: _reglages.cadre,
          distorsion: _page == 1 ? 0 : _reglages.distorsion,
        );

  /// Un seul calcul à la fois ; s'il y a eu des changements pendant le
  /// calcul, on recommence avec les derniers réglages. « Avant » n'est
  /// recalculée que si son cadre change ; « Après » seulement si [apres].
  Future<void> _developper({bool apres = true}) async {
    if (apres) _apresARefaire = true;
    _pause.noterReglage();
    if (_enCours) {
      _aRefaire = true;
      return;
    }
    _enCours = true;
    try {
      do {
        await _pause.attendre();
        if (!mounted) return;
        _aRefaire = false;
        final ra = _reglagesAvant;
        if (_avant != null && ra != _avantCalcule) {
          final r = await _calculer(DemandeDeveloppement(reglages: ra));
          final im = await _versImage(r);
          if (!mounted) {
            im.dispose();
            return;
          }
          final ancienne = _avant;
          setState(() => _avant = im);
          _avantCalcule = ra;
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => ancienne?.dispose(),
          );
        }
        if (!_apresARefaire) continue;
        _apresARefaire = false;
        final duree = Stopwatch()..start();
        final r = await _calculer(
          DemandeDeveloppement(reglages: _reglages, jpeg: _jpeg),
        );
        _pause.noterCalcul(duree.elapsed);
        final im = await _versImage(r);
        if (!mounted) {
          im.dispose();
          return;
        }
        final ancienne = _apres;
        setState(() {
          _apres = im;
          _histogramme = r.histogramme;
        });
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => ancienne?.dispose(),
        );
      } while (_aRefaire);
    } catch (_) {
      // L'outil reste utilisable : le réglage suivant relance un calcul.
      if (mounted) _signaler(context.textes.devReglageNonApplique);
    } finally {
      _enCours = false;
    }
  }

  void _regler(ReglagesDeveloppement r) {
    setState(() => _reglages = r);
    _developper();
  }

  void _reinitialiser() {
    setState(() {
      _reglages = ReglagesDeveloppement.neutres;
      _jpeg = false;
      _format = null;
      _taille = 1;
    });
    _developper();
  }

  void _cadrer({FormatCadre? format, bool entiere = false, double? taille}) {
    setState(() {
      if (entiere) {
        _format = null;
      } else if (format != null) {
        _format = format;
      }
      _taille = taille ?? _taille;
    });
    final f = _format;
    if (f == null) {
      _regler(_reglages.copieAvec(sansCadre: true));
      return;
    }
    _regler(_reglages.copieAvec(cadre: cadreRecadrage(f, _taille)));
  }

  /// Change de page ; « Avant » suit le cadre de la nouvelle étape. Le
  /// départ en JPEG ne vaut que pour la page où il a été choisi : l'étape
  /// suivante promet de retrouver le ciel, ce que le JPEG ne permet pas.
  void _allerA(int page) {
    final jpeg = _jpeg;
    setState(() {
      _page = page;
      _jpeg = false;
    });
    if (jpeg) {
      _developper();
    } else if (_reglagesAvant != _avantCalcule) {
      _developper(apres: false);
    }
  }

  Future<void> _voirEnGrand() async {
    setState(() => _calculGrand = true);
    final ResultatDeveloppement r;
    try {
      r = await _calculer(
        DemandeDeveloppement(reglages: _reglages, jpeg: _jpeg, grande: true),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _calculGrand = false);
      return _signaler(context.textes.photoIllisible);
    }
    final im = await _versImage(r);
    if (!mounted) return im.dispose();
    setState(() => _calculGrand = false);
    // Le calcul prend plusieurs secondes : si l'on a changé de page ou
    // d'outil entre-temps, l'image ne s'ouvre pas par-dessus.
    final libre = _page == EtapeDeveloppement.values.length;
    if (!libre || !(ModalRoute.of(context)?.isCurrent ?? false)) {
      return im.dispose();
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: AppBar(
            toolbarHeight: hauteurBarre(context),
            title: TitreBarre(context.textes.devEnGrand),
          ),
          body: InteractiveViewer(
            maxScale: 6,
            child: Center(
              child: Semantics(
                image: true,
                label: photoDeveloppement.description(context.textes),
                child: RawImage(image: im),
              ),
            ),
          ),
        ),
      ),
    );
    im.dispose();
  }

  Future<void> _ouvrirFicheArchitecture() async {
    final List<FicheSujet> fiches;
    try {
      fiches = await chargerFiches(context.textes.langue);
    } catch (_) {
      return; // un nouvel appui relit les fiches
    }
    if (!mounted) return;
    final f = fiches.firstWhere((f) => f.id == FicheSujetId.architecture);
    await ouvrirFiche(context, f, fiches);
  }

  @override
  Widget build(BuildContext context) {
    final nom = nomOutil(context.textes, OutilId.developpement);
    final libre = _page == EtapeDeveloppement.values.length;
    final etape = libre ? null : EtapeDeveloppement.values[_page];
    // Texte très grand ou écran bas : l'histogramme défile avec les
    // réglages, sinon la photo gardée en haut deviendrait minuscule.
    final taille = context.styles.legende.fontSize ?? 13;
    final texteModere =
        MediaQuery.textScalerOf(context).scale(taille) <= taille * 1.3;
    return Scaffold(
      appBar: barreOutil(
        context,
        titre: nom,
        aideReinitialiser: context.textes.devReinitialiser,
        onReinitialiser: _reinitialiser,
      ),
      body: LayoutBuilder(
        builder: (context, contraintes) {
          final histogrammeFixe =
              texteModere && contraintes.maxHeight >= hauteurMinHistogrammeFixe;
          return DispositionOutil(
            // Photo et histogramme restent en haut pendant les réglages ;
            // chaque page s'ouvre par le haut.
            fixe: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(child: _vueImage()),
                if (histogrammeFixe) _vueHistogramme(),
              ],
            ),
            page: _page,
            gauche: [if (!histogrammeFixe) _vueHistogramme()],
            droite: [
              _entete(etape),
              if (etape != null)
                ..._controles(etape)
              else
                for (final e in EtapeDeveloppement.values) ...[
                  _SousTitre(titreEtape(context.textes, e)),
                  ..._controles(e),
                ],
              if (libre) _boutonGrand(),
              _navigation(),
            ],
          );
        },
      ),
    );
  }

  /// Avant / après et crédit ; la photo rétrécit si la hauteur manque.
  Widget _vueImage() {
    final avant = _avant, apres = _apres;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: espace16),
      child: avant == null || apres == null
          ? Center(
              heightFactor: 1,
              child: AspectRatio(
                aspectRatio: 3 / 2,
                child: _illisible
                    ? MessageReessayer(
                        message: context.textes.photoIllisible,
                        onReessayer: _reessayer,
                      )
                    : const Center(child: CircularProgressIndicator()),
              ),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Flexible(
                  child: Center(
                    heightFactor: 1,
                    child: AvantApres(
                      description: context.textes.devAvantApresLu(
                        photo: photoDeveloppement.description(context.textes),
                      ),
                      avant: RawImage(image: avant, fit: BoxFit.contain),
                      apres: RawImage(image: apres, fit: BoxFit.contain),
                    ),
                  ),
                ),
                const SizedBox(height: espace4),
                Text(
                  _jpeg && _page == EtapeDeveloppement.values.length
                      ? context.textes.devCreditJpeg(
                          credit: photoDeveloppement.credit(context.textes),
                        )
                      : photoDeveloppement.credit(context.textes),
                  style: context.styles.legende,
                ),
              ],
            ),
    );
  }

  Widget _vueHistogramme() {
    final h = _histogramme;
    if (h == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(espace16, espace12, espace16, 0),
      child: VueHistogramme(h),
    );
  }

  Widget _entete(EtapeDeveloppement? etape) {
    final s = context.styles;
    return Padding(
      padding: const EdgeInsets.fromLTRB(espace16, espace16, espace16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (etape != null)
            Text(reperePage(context.textes, _page), style: s.legende),
          Semantics(
            header: true,
            child: MotsEntiers(
              child: Text(
                etape == null
                    ? context.textes.devTitreLibre
                    : titreEtape(context.textes, etape),
                style: s.sousTitre,
              ),
            ),
          ),
          const SizedBox(height: espace8),
          MotsEntiers(
            child: Text(
              etape == null
                  ? context.textes.devLibre
                  : explicationEtape(context.textes, etape),
              style: s.corps,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _controles(EtapeDeveloppement e) {
    final r = _reglages;
    return switch (e) {
      EtapeDeveloppement.recadrage => [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: espace16),
          child: Wrap(
            spacing: espace8,
            children: [
              ChoiceChip(
                label: LibellePastille(context.textes.devImageEntiere),
                selected: _format == null,
                onSelected: (_) => _cadrer(entiere: true),
              ),
              for (final f in FormatCadre.values)
                ChoiceChip(
                  label: LibellePastille(libelleFormat(f)),
                  tooltip: context.textes.compoFormat(format: libelleFormat(f)),
                  selected: _format == f,
                  onSelected: (_) => _cadrer(format: f),
                ),
            ],
          ),
        ),
        if (_format != null)
          _Curseur(
            nom: context.textes.devTailleCadre,
            valeur: libellePourcent(context.textes, _taille),
            value: _taille,
            min: 0.4,
            max: 1,
            divisions: 12,
            onChanged: (v) => _cadrer(taille: v),
          ),
        _Curseur(
          nom: context.textes.devRedresser,
          valeur: libelleAngle(context.textes, r.angleDeg),
          value: r.angleDeg,
          min: -10,
          max: 10,
          divisions: 40,
          onChanged: (v) => _regler(r.copieAvec(angleDeg: v)),
        ),
        if (_page < EtapeDeveloppement.values.length) const _Verticales(),
        _Lien(context.textes.devLienArchitecture, _ouvrirFicheArchitecture),
      ],
      EtapeDeveloppement.correctionsObjectif => [
        _Curseur(
          nom: context.textes.devVignetage,
          valeur: valeurSignee(context.textes, r.vignetage),
          value: r.vignetage,
          min: -1,
          max: 1,
          divisions: 40,
          onChanged: (v) => _regler(r.copieAvec(vignetage: v)),
        ),
        _Curseur(
          nom: context.textes.devDistorsion,
          valeur: valeurSignee(context.textes, r.distorsion),
          value: r.distorsion,
          min: -0.3,
          max: 0.3,
          divisions: 30,
          onChanged: (v) => _regler(r.copieAvec(distorsion: v)),
        ),
      ],
      EtapeDeveloppement.balanceBlancs => [
        _Curseur(
          nom: context.textes.bbTemperature,
          valeur: libelleKelvins(context.textes, r.temperatureK),
          // Le curseur avance en mireds : 1 000 000 / K.
          value: _versCurseurK(r.temperatureK),
          min: _versCurseurK(1900),
          max: _versCurseurK(10000),
          onChanged: (v) =>
              _regler(r.copieAvec(temperatureK: _depuisCurseurK(v))),
        ),
        _Curseur(
          nom: context.textes.devTeinteVertMagenta,
          valeur: valeurSignee(context.textes, r.teinte),
          value: r.teinte,
          min: -1,
          max: 1,
          divisions: 40,
          onChanged: (v) => _regler(r.copieAvec(teinte: v)),
        ),
        const _LienOutil(OutilId.balanceBlancs),
      ],
      EtapeDeveloppement.exposition => [
        CurseurGradue(
          nom: context.textes.reglageExposition,
          valeur: ecartIL(context.textes, r.expositionTiers),
          index: r.expositionTiers + 6,
          indexMax: 12,
          aideMoins: context.textes.moinsDeLumiereAide,
          aidePlus: context.textes.plusDeLumiereAide,
          onMoins: r.expositionTiers > -6
              ? () =>
                    _regler(r.copieAvec(expositionTiers: r.expositionTiers - 1))
              : null,
          onPlus: r.expositionTiers < 6
              ? () =>
                    _regler(r.copieAvec(expositionTiers: r.expositionTiers + 1))
              : null,
          onIndex: (i) {
            if (i - 6 != r.expositionTiers) {
              _regler(r.copieAvec(expositionTiers: i - 6));
            }
          },
        ),
        SwitchListTile(
          title: MotsEntiers(
            child: Text(
              context.textes.devPartirJpeg,
              style: context.styles.corps,
            ),
          ),
          subtitle: _jpeg
              ? MotsEntiers(
                  child: Text(
                    context.textes.devPartirJpegDetail,
                    style: context.styles.legende,
                  ),
                )
              : null,
          value: _jpeg,
          onChanged: (v) {
            setState(() => _jpeg = v);
            _developper();
          },
        ),
        const _LienOutil(OutilId.raw),
      ],
      EtapeDeveloppement.hautesLumieresOmbres => [
        _Curseur(
          nom: context.textes.devHautesLumieres,
          valeur: valeurSignee(context.textes, r.hautesLumieres),
          value: r.hautesLumieres,
          min: -1,
          max: 1,
          divisions: 40,
          onChanged: (v) => _regler(r.copieAvec(hautesLumieres: v)),
        ),
        _Curseur(
          nom: context.textes.devOmbres,
          valeur: valeurSignee(context.textes, r.ombres),
          value: r.ombres,
          min: -1,
          max: 1,
          divisions: 40,
          onChanged: (v) => _regler(r.copieAvec(ombres: v)),
        ),
      ],
      EtapeDeveloppement.tonalites => [
        _Curseur(
          nom: context.textes.devPointNoir,
          valeur: formaterDecimal(
            r.noir,
            decimales: 2,
            langue: context.textes.langue,
          ),
          value: r.noir,
          min: 0,
          max: 0.4,
          divisions: 40,
          onChanged: (v) => _regler(r.copieAvec(noir: v)),
        ),
        _Curseur(
          nom: context.textes.devPointBlanc,
          valeur: formaterDecimal(
            r.blanc,
            decimales: 2,
            langue: context.textes.langue,
          ),
          value: r.blanc,
          min: 0.6,
          max: 1,
          divisions: 40,
          onChanged: (v) => _regler(r.copieAvec(blanc: v)),
        ),
        _Curseur(
          nom: context.textes.devContraste,
          valeur: valeurSignee(context.textes, r.contraste),
          value: r.contraste,
          min: -1,
          max: 1,
          divisions: 40,
          onChanged: (v) => _regler(r.copieAvec(contraste: v)),
        ),
        Padding(
          padding: const EdgeInsets.all(espace16),
          child: EditeurCourbe(
            points: r.courbe,
            onChanged: (pts) => _regler(_reglages.copieAvec(courbe: pts)),
          ),
        ),
      ],
      EtapeDeveloppement.couleurs => [
        _Curseur(
          nom: context.textes.devSaturation,
          valeur: libellePourcent(context.textes, r.saturation),
          value: r.saturation,
          min: 0,
          max: 2,
          divisions: 40,
          onChanged: (v) => _regler(r.copieAvec(saturation: v)),
        ),
        _Curseur(
          nom: context.textes.devVibrance,
          valeur: valeurSignee(context.textes, r.vibrance),
          value: r.vibrance,
          min: -1,
          max: 1,
          divisions: 40,
          onChanged: (v) => _regler(r.copieAvec(vibrance: v)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(espace16, espace8, espace16, 0),
          child: Wrap(
            spacing: espace8,
            children: [
              for (final b in BandeTeinte.values)
                ChoiceChip(
                  label: LibellePastille(nomBande(context.textes, b)),
                  selected: b == _bande,
                  onSelected: (_) => setState(() => _bande = b),
                ),
            ],
          ),
        ),
        ..._curseursTsl(r),
      ],
      EtapeDeveloppement.netteteEtBruit => [
        _Curseur(
          nom: context.textes.devReductionBruit,
          valeur: libellePourcent(context.textes, r.bruit),
          value: r.bruit,
          min: 0,
          max: 1,
          divisions: 20,
          onChanged: (v) => _regler(r.copieAvec(bruit: v)),
        ),
        _Curseur(
          nom: context.textes.devNettete,
          valeur: libellePourcent(context.textes, r.nettete),
          value: r.nettete,
          min: 0,
          max: 1,
          divisions: 20,
          onChanged: (v) => _regler(r.copieAvec(nettete: v)),
        ),
        const _LienOutil(OutilId.exposition),
      ],
    };
  }

  List<Widget> _curseursTsl(ReglagesDeveloppement r) {
    final t = r.tsl[_bande] ?? const ReglageTsl();
    void changer(ReglageTsl n) =>
        _regler(r.copieAvec(tsl: {...r.tsl, _bande: n}));
    final bande = nomBande(context.textes, _bande);
    return [
      _Curseur(
        nom: context.textes.devBandeTeinte(couleur: bande),
        valeur: valeurSignee(context.textes, t.teinte),
        value: t.teinte,
        min: -1,
        max: 1,
        divisions: 40,
        onChanged: (v) => changer(
          ReglageTsl(
            teinte: v,
            saturation: t.saturation,
            luminance: t.luminance,
          ),
        ),
      ),
      _Curseur(
        nom: context.textes.devBandeSaturation(couleur: bande),
        valeur: valeurSignee(context.textes, t.saturation),
        value: t.saturation,
        min: -1,
        max: 1,
        divisions: 40,
        onChanged: (v) => changer(
          ReglageTsl(teinte: t.teinte, saturation: v, luminance: t.luminance),
        ),
      ),
      _Curseur(
        nom: context.textes.devBandeLuminance(couleur: bande),
        valeur: valeurSignee(context.textes, t.luminance),
        value: t.luminance,
        min: -1,
        max: 1,
        divisions: 40,
        onChanged: (v) => changer(
          ReglageTsl(teinte: t.teinte, saturation: t.saturation, luminance: v),
        ),
      ),
    ];
  }

  Widget _boutonGrand() => Padding(
    padding: const EdgeInsets.fromLTRB(espace16, espace16, espace16, 0),
    child: OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(zoneTactileMin, zoneTactileMin),
      ),
      onPressed: _calculGrand ? null : _voirEnGrand,
      icon: _calculGrand
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.zoom_out_map),
      label: Text(context.textes.devVoirEnGrand),
    ),
  );

  Widget _navigation() => Padding(
    padding: const EdgeInsets.fromLTRB(espace16, espace24, espace16, 0),
    // Les deux boutons passent l'un sous l'autre si le texte est très grand.
    child: OverflowBar(
      alignment: MainAxisAlignment.spaceBetween,
      overflowAlignment: OverflowBarAlignment.end,
      overflowSpacing: espace8,
      children: [
        if (_page > 0)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(zoneTactileMin, zoneTactileMin),
            ),
            onPressed: () => _allerA(_page - 1),
            icon: const Icon(Icons.arrow_back),
            label: Text(context.textes.precedent),
          ),
        if (_page < nombrePages - 1)
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(zoneTactileMin, zoneTactileMin),
            ),
            onPressed: () => _allerA(_page + 1),
            icon: const Icon(Icons.arrow_forward),
            label: Text(context.textes.suivant),
          ),
      ],
    ),
  );
}

// Température : le curseur avance en mireds (1 000 000 / K), plus régulier
// à l'œil que les kelvins ; valeur croissante avec les kelvins.
const double _mMax = 1e6 / 1900, _mMin = 1e6 / 10000;
double _versCurseurK(double k) => _mMax + _mMin - 1e6 / k;
double _depuisCurseurK(double v) =>
    (1e6 / (_mMax + _mMin - v) / 50).round() * 50.0;

/// Avant / après des verticales fuyantes : la photo prise en contre-plongée,
/// puis redressée (homographie, affichée par `Transform`).
class _Verticales extends StatelessWidget {
  const _Verticales();

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    final image = Image.asset(photoVerticales.chemin, fit: BoxFit.fill);
    return Padding(
      padding: const EdgeInsets.fromLTRB(espace16, espace16, espace16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.textes.devTitreVerticales,
            style: s.corps.copyWith(fontWeight: FontWeight.w600),
          ),
          Text(context.textes.devVerticales, style: s.corps),
          const SizedBox(height: espace8),
          AvantApres(
            rapport: photoVerticales.largeur / photoVerticales.hauteur,
            description: context.textes.devVerticalesLu(
              photo: photoVerticales.description(context.textes),
            ),
            avant: image,
            apres: LayoutBuilder(
              builder: (context, contraintes) {
                final m = redressementPhotoVerticales
                    .echelle(contraintes.maxWidth / photoVerticales.largeur)
                    .matrice;
                final transformation = Matrix4.identity()
                  ..setEntry(0, 1, m[1])
                  ..setEntry(0, 3, m[2])
                  ..setEntry(3, 1, m[7])
                  ..setEntry(3, 3, m[8]);
                return ClipRect(
                  child: Transform(transform: transformation, child: image),
                );
              },
            ),
          ),
          const SizedBox(height: espace4),
          Text(photoVerticales.credit(context.textes), style: s.legende),
        ],
      ),
    );
  }
}

class _SousTitre extends StatelessWidget {
  const _SousTitre(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(espace16, espace24, espace16, 0),
    child: Semantics(
      header: true,
      child: Text(
        texte,
        style: context.styles.corps.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
  );
}

/// Curseur continu : nom, valeur en Mono, piste Material.
class _Curseur extends StatelessWidget {
  const _Curseur({
    required this.nom,
    required this.valeur,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.divisions,
  });

  final String nom, valeur;
  final double value, min, max;
  final int? divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    return Padding(
      padding: const EdgeInsets.fromLTRB(espace16, espace12, espace16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            // La valeur passe sous le nom si le texte est très grand.
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: espace8,
              children: [
                Text(nom, style: s.corps),
                Text(valeur, style: s.valeurReglage),
              ],
            ),
          ),
          Semantics(
            label: nom,
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              semanticFormatterCallback: (_) => valeur,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _Lien extends StatelessWidget {
  const _Lien(this.texte, this.onPressed);

  final String texte;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(espace16, espace8, espace16, 0),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      // Libellé qui passe à la ligne si le texte est très grand.
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(zoneTactileMin, zoneTactileMin),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.arrow_forward),
            const SizedBox(width: espace8),
            Flexible(child: Text(texte)),
          ],
        ),
      ),
    ),
  );
}

class _LienOutil extends StatelessWidget {
  const _LienOutil(this.outil);

  final OutilId outil;

  @override
  Widget build(BuildContext context) => _Lien(
    context.textes.voirOutil(outil: nomOutil(context.textes, outil)),
    () => ouvrirOutil(context, outil),
  );
}
