import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app/navigation.dart';
import '../../calcul/identifiants.dart';
import '../../calcul/retouche.dart';
import '../../commun/avant_apres.dart';
import '../../commun/barre_outil.dart';
import '../../commun/curseur_gradue.dart';
import '../../commun/disposition_outil.dart';
import '../../commun/message_reessayer.dart';
import '../../commun/mots_entiers.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
import '../../theme/theme.dart';
import '../exposition/textes_exposition.dart' show ecartIL;
import 'image_substitution.dart';
import 'photo_retouche.dart';
import 'textes_retouche.dart';
import 'traitement_retouche.dart';
import 'zone_retouche.dart';

/// Rayon du correcteur de taches, en fraction du petit côté.
const double rayonTacheRelatif = 0.02;

/// Rayon d'accrochage d'un toucher à la poussière la plus proche, en
/// fraction du petit côté : environ 24 dp sur un téléphone (la cible de
/// 48 dp de la charte). Les poussières sont bien plus loin l'une de l'autre.
const double accrochageRelatif = 0.11;

/// Tailles du pinceau, en fraction du petit côté.
const List<double> taillesPinceau = [0.02, 0.04, 0.08];

/// Gain d'un trait de pinceau, en IL (2/3 d'IL).
const double gainPinceau = 2 / 3;

/// Douceur du bord du pinceau.
const double douceurPinceau = 0.5;

/// Hauteur relative du trait tout prêt « Éclaircir (ou Assombrir) le premier
/// plan » : le sable ridé, sous l'horizon.
const double premierPlanRelatif = 0.8;

/// Gain du filtre dégradé par défaut, en tiers d'IL (−1 IL).
const int tiersDegradeDefaut = -3;

/// Transitions du dégradé, en fraction de la longueur du geste : 100 % au
/// plus, pour que l'effet atteigne la valeur affichée au début du geste.
const List<double> transitions = [0.25, 0.5, 0.75, 1];
const int _transitionDefaut = 3;

/// Outil 10, Retouches élémentaires : correcteur de taches, filtre dégradé,
/// pinceau éclaircir / assombrir, annuler / refaire, et page « Limites ».
class EcranRetouche extends StatefulWidget {
  const EcranRetouche({super.key, this.calculer});

  /// Calcul de l'image retouchée (remplacé dans les tests) ; par défaut
  /// dans un isolate.
  final Future<ResultatRetouche> Function(DemandeRetouche)? calculer;

  @override
  State<EcranRetouche> createState() => _EcranRetoucheState();
}

class _EcranRetoucheState extends State<EcranRetouche> {
  ModeRetouche _mode = ModeRetouche.taches;
  HistoriqueRetouches _historique = HistoriqueRetouches();

  int _tiersDegrade = tiersDegradeDefaut;
  int _transition = _transitionDefaut;

  /// Geste du dernier dégradé, tant qu'il est la dernière opération : les
  /// curseurs le modifient alors directement.
  (Point<double>, Point<double>)? _dernierGeste;

  bool _eclaircir = true;
  int _taille = 1;

  bool _comparer = false;

  ui.Image? _avant, _apres;
  bool _enCours = false, _aRefaire = false;

  /// Photo illisible à l'ouverture : message et « Réessayer ».
  bool _illisible = false;

  static const int _l = largeurApercu, _h = hauteurApercu;
  static final double _petitCote = min(_l, _h).toDouble();

  Future<ResultatRetouche> Function(DemandeRetouche) get _calculer =>
      widget.calculer ?? retoucherEnIsolate;

  @override
  void initState() {
    super.initState();
    _initialiser();
  }

  Future<void> _initialiser() async {
    try {
      final r = await _calculer(const DemandeRetouche([]));
      final im = await _versImage(r);
      if (!mounted) return im.dispose();
      setState(() {
        _avant = im;
        _apres ??= im.clone();
      });
    } catch (_) {
      if (mounted) setState(() => _illisible = true);
    }
  }

  void _reessayer() {
    setState(() => _illisible = false);
    _initialiser();
  }

  @override
  void dispose() {
    _avant?.dispose();
    _apres?.dispose();
    super.dispose();
  }

  static Future<ui.Image> _versImage(ResultatRetouche r) {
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

  /// Un seul calcul à la fois ; si l'historique a changé pendant le calcul,
  /// on recommence avec les dernières opérations (un résultat périmé n'est
  /// jamais le dernier affiché).
  Future<void> _retoucher() async {
    if (_enCours) {
      _aRefaire = true;
      return;
    }
    _enCours = true;
    try {
      do {
        _aRefaire = false;
        final r = await _calculer(DemandeRetouche(_historique.operations));
        final im = await _versImage(r);
        if (!mounted) {
          im.dispose();
          return;
        }
        final ancienne = _apres;
        setState(() => _apres = im);
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => ancienne?.dispose(),
        );
      } while (_aRefaire);
    } catch (_) {
      // L'outil reste utilisable : la retouche suivante relance un calcul.
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: MotsEntiers(child: Text(context.textes.retNonAppliquee)),
          ),
        );
      }
    } finally {
      _enCours = false;
    }
  }

  /// Après chaque changement de l'historique : recalcul.
  void _apresChangement() {
    setState(() {});
    _retoucher();
  }

  void _faire(Retouche r) {
    _historique.faire(r);
    _dernierGeste = null;
    _apresChangement();
  }

  void _annulerOperation() {
    _historique.annuler();
    _dernierGeste = null;
    _apresChangement();
  }

  void _refaireOperation() {
    _historique.refaire();
    _dernierGeste = null;
    _apresChangement();
  }

  void _reinitialiser() {
    _historique = HistoriqueRetouches();
    _dernierGeste = null;
    _tiersDegrade = tiersDegradeDefaut;
    _transition = _transitionDefaut;
    _eclaircir = true;
    _taille = 1;
    _comparer = false;
    _apresChangement();
  }

  // ── Taches ──────────────────────────────────────────────────────────────

  double get _rayonTache => rayonTacheRelatif * _petitCote;

  /// Corrige autour de [touche] ; près d'une poussière restante, sur
  /// elle : une poussière fait 3 dp de large, bien moins qu'un doigt.
  void _corrigerTache(Point<double> touche) {
    var centre = touche;
    var dMin = accrochageRelatif * _petitCote;
    for (final p in _poussieresRestantes) {
      final d = p.distanceTo(touche);
      if (d < dMin) {
        dMin = d;
        centre = p;
      }
    }
    _faire(
      RetoucheTache(
        centre: centre,
        rayon: _rayonTache,
        source: sourceParDefaut(centre, _rayonTache, _l, _h),
      ),
    );
  }

  /// Poussières pas encore effacées : aucune correction n'a son cœur
  /// (plein effet) sur elles.
  List<Point<double>> get _poussieresRestantes => [
    for (final p in poussieres())
      if (!_historique.operations.any(
        (o) =>
            o is RetoucheTache &&
            o.centre.distanceTo(p) <= o.rayon * (1 - douceurTache),
      ))
        p,
  ];

  // ── Filtre dégradé ──────────────────────────────────────────────────────

  RetoucheDegrade _degrade(Point<double> debut, Point<double> fin) {
    // Plein effet au début du geste ; la transition s'étire autour du
    // milieu.
    final f = transitions[_transition];
    final mx = (debut.x + fin.x) / 2, my = (debut.y + fin.y) / 2;
    final vx = (fin.x - debut.x) / 2 * f, vy = (fin.y - debut.y) / 2 * f;
    return RetoucheDegrade(
      arrivee: Point(mx - vx, my - vy),
      depart: Point(mx + vx, my + vy),
      gainIL: _tiersDegrade / 3,
    );
  }

  void _poserDegrade(Point<double> debut, Point<double> fin) {
    _faire(_degrade(debut, fin));
    _dernierGeste = (debut, fin);
  }

  /// Geste du dégradé tout prêt : du haut de l'image à l'horizon.
  (Point<double>, Point<double>) get _gesteCiel =>
      (Point(_l / 2, 0), Point(_l / 2, horizonRelatif * (_h - 1)));

  /// Le dégradé tout prêt est la dernière opération : les curseurs le
  /// règlent, un second s'ajouterait à lui (−2 IL pour −1 IL affiché).
  bool get _cielAssombri => _dernierGeste == _gesteCiel;

  void _assombrirCiel() => _poserDegrade(_gesteCiel.$1, _gesteCiel.$2);

  void _reglerDegrade({int? tiers, int? transition}) {
    setState(() {
      _tiersDegrade = tiers ?? _tiersDegrade;
      _transition = transition ?? _transition;
    });
    final geste = _dernierGeste;
    final ops = _historique.operations;
    if (geste == null || ops.isEmpty || ops.last is! RetoucheDegrade) return;
    _historique
      ..annuler()
      ..faire(_degrade(geste.$1, geste.$2));
    _apresChangement();
  }

  // ── Pinceau ─────────────────────────────────────────────────────────────

  double get _rayonPinceau => taillesPinceau[_taille] * _petitCote;

  void _peindre(List<Point<double>> points) => _faire(
    RetouchePinceau(
      points: points,
      rayon: _rayonPinceau,
      douceur: douceurPinceau,
      gainIL: _eclaircir ? gainPinceau : -gainPinceau,
    ),
  );

  /// Trait tout prêt, à la taille et dans le sens choisis (Éclaircir /
  /// Assombrir), sur le sable du premier plan : le pinceau sans geste
  /// (TalkBack).
  void _traitPremierPlan() => _peindre(
    traitContinu([
      Point(0.08 * (_l - 1), premierPlanRelatif * (_h - 1)),
      Point(0.92 * (_l - 1), premierPlanRelatif * (_h - 1)),
    ], max(1.0, _rayonPinceau / 4)),
  );

  // ── Construction ────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final nom = nomOutil(context.textes, OutilId.retouche);
    return Scaffold(
      appBar: barreOutil(
        context,
        titre: nom,
        aideReinitialiser: context.textes.retToutEffacer,
        onReinitialiser: _reinitialiser,
      ),
      body: DispositionOutil(
        // La photo reste en haut pendant les retouches : ses gestes ne
        // gênent plus le défilement.
        fixe: _vueImage(),
        gauche: [
          if (_mode != ModeRetouche.limites) ...[
            _annulerRefaire(),
            _interrupteurComparer(),
          ],
        ],
        droite: [_choixMode(), _entete(), ..._controles()],
      ),
    );
  }

  /// Photo et crédit ; la photo rétrécit si la hauteur manque.
  Widget _vueImage() {
    final avant = _avant, apres = _apres;
    final Widget contenu;
    if (avant == null || apres == null) {
      contenu = AspectRatio(
        aspectRatio: _l / _h,
        child: _illisible
            ? MessageReessayer(
                message: context.textes.photoIllisible,
                onReessayer: _reessayer,
              )
            : const Center(child: CircularProgressIndicator()),
      );
    } else if (_comparer || _mode == ModeRetouche.limites) {
      contenu = AvantApres(
        rapport: _l / _h,
        description: context.textes.retAvantApresLu,
        avant: RawImage(image: avant, fit: BoxFit.contain),
        apres: RawImage(image: apres, fit: BoxFit.contain),
      );
    } else {
      contenu = ZoneRetouche(
        image: apres,
        description:
            '${photoRetouche.description(context.textes)} ${consigneZone(context.textes, _mode)}',
        geste: switch (_mode) {
          ModeRetouche.degrade => GesteRetouche.glisser,
          ModeRetouche.pinceau => GesteRetouche.peindre,
          _ => GesteRetouche.toucher,
        },
        rayonPinceau: _rayonPinceau,
        eclaircir: _eclaircir,
        onToucher: _corrigerTache,
        onGlisser: _poserDegrade,
        onPeindre: _peindre,
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: espace16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(child: Center(heightFactor: 1, child: contenu)),
          const SizedBox(height: espace4),
          Text(
            photoRetouche.credit(context.textes),
            style: context.styles.legende,
          ),
        ],
      ),
    );
  }

  Widget _annulerRefaire() {
    final annuler = _historique.peutAnnuler;
    final refaire = _historique.peutRefaire;
    // Bouton désactivé : libellé changé en plus de l'estompage.
    return Padding(
      padding: const EdgeInsets.fromLTRB(espace16, espace12, espace16, 0),
      child: Wrap(
        spacing: espace8,
        runSpacing: espace8,
        children: [
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(zoneTactileMin, zoneTactileMin),
            ),
            onPressed: annuler ? _annulerOperation : null,
            icon: const Icon(Icons.undo),
            label: Text(
              annuler ? context.textes.annuler : context.textes.rienAAnnuler,
            ),
          ),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(zoneTactileMin, zoneTactileMin),
            ),
            onPressed: refaire ? _refaireOperation : null,
            icon: const Icon(Icons.redo),
            label: Text(
              refaire ? context.textes.refaire : context.textes.rienARefaire,
            ),
          ),
        ],
      ),
    );
  }

  Widget _interrupteurComparer() => SwitchListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: espace16),
    title: MotsEntiers(
      child: Text(context.textes.retComparer, style: context.styles.corps),
    ),
    // Les gestes sur la photo déplacent alors le séparateur : le dire, pour
    // qu'on ne croie pas la retouche en panne.
    subtitle: _comparer
        ? MotsEntiers(
            child: Text(
              '${context.textes.retComparerAide} ${consigneComparer(context.textes, _mode) ?? ''}'
                  .trimRight(),
              style: context.styles.legende,
            ),
          )
        : null,
    value: _comparer,
    onChanged: (v) => setState(() => _comparer = v),
  );

  Widget _choixMode() => Padding(
    padding: const EdgeInsets.fromLTRB(espace16, espace16, espace16, 0),
    child: Wrap(
      spacing: espace8,
      runSpacing: espace8,
      children: [
        for (final m in ModeRetouche.values)
          ChoiceChip(
            label: LibellePastille(nomMode(context.textes, m)),
            selected: m == _mode,
            onSelected: (_) => setState(() => _mode = m),
          ),
      ],
    ),
  );

  Widget _entete() {
    final s = context.styles;
    return Padding(
      padding: const EdgeInsets.fromLTRB(espace16, espace16, espace16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              _mode == ModeRetouche.limites
                  ? context.textes.retTitreLimites
                  : nomMode(context.textes, _mode),
              style: s.sousTitre,
            ),
          ),
          const SizedBox(height: espace8),
          if (_mode == ModeRetouche.limites)
            for (final p in paragraphesLimites(context.textes))
              Padding(
                padding: const EdgeInsets.only(bottom: espace8),
                child: Text(p, style: s.corps),
              )
          else
            Text(explicationMode(context.textes, _mode), style: s.corps),
        ],
      ),
    );
  }

  List<Widget> _controles() => switch (_mode) {
    ModeRetouche.taches => _controlesTaches(),
    ModeRetouche.degrade => _controlesDegrade(),
    ModeRetouche.pinceau => _controlesPinceau(),
    ModeRetouche.limites => [_LienOutil(OutilId.developpement)],
  };

  List<Widget> _controlesTaches() {
    final c = context.couleurs;
    final restantes = _poussieresRestantes;
    final total = poussieresRelatives.length;
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(espace16, espace12, espace16, 0),
        child: Semantics(
          liveRegion: true,
          child: Row(
            children: [
              ExcludeSemantics(
                child: Icon(
                  restantes.isEmpty
                      ? Icons.check_circle_outline
                      : Icons.blur_on,
                  color: restantes.isEmpty ? c.accent : c.texteSecondaire,
                ),
              ),
              const SizedBox(width: espace8),
              Expanded(
                child: Text(
                  etatPoussieres(context.textes, restantes.length, total),
                  style: context.styles.corps,
                ),
              ),
            ],
          ),
        ),
      ),
      if (restantes.isNotEmpty)
        _BoutonAction(
          icone: Icons.auto_fix_high,
          texte: context.textes.retCorrigerPoussiere,
          onPressed: () => _corrigerTache(restantes.first),
        ),
    ];
  }

  List<Widget> _controlesDegrade() => [
    Padding(
      padding: const EdgeInsets.only(top: espace12),
      child: CurseurGradue(
        nom: context.textes.retEffetDebut,
        valeur: ecartIL(context.textes, _tiersDegrade),
        index: _tiersDegrade + 6,
        indexMax: 6,
        aideMoins: context.textes.retAssombrirDavantage,
        aidePlus: context.textes.retAssombrirMoins,
        onMoins: _tiersDegrade > -6
            ? () => _reglerDegrade(tiers: _tiersDegrade - 1)
            : null,
        onPlus: _tiersDegrade < 0
            ? () => _reglerDegrade(tiers: _tiersDegrade + 1)
            : null,
        onIndex: (i) {
          if (i - 6 != _tiersDegrade) _reglerDegrade(tiers: i - 6);
        },
      ),
    ),
    Padding(
      padding: const EdgeInsets.only(top: espace12),
      child: CurseurGradue(
        nom: context.textes.retTransition,
        valeur: libelleTransition(context.textes, transitions[_transition]),
        detail: context.textes.retTransitionDetail,
        index: _transition,
        indexMax: transitions.length - 1,
        crans: 1,
        aideMoins: context.textes.retTransitionCourte,
        aidePlus: context.textes.retTransitionLongue,
        onMoins: _transition > 0
            ? () => _reglerDegrade(transition: _transition - 1)
            : null,
        onPlus: _transition < transitions.length - 1
            ? () => _reglerDegrade(transition: _transition + 1)
            : null,
        onIndex: (i) {
          if (i != _transition) _reglerDegrade(transition: i);
        },
      ),
    ),
    _BoutonAction(
      icone: Icons.gradient,
      // Bouton désactivé : libellé changé en plus de l'estompage.
      texte: _cielAssombri
          ? context.textes.retCielAssombri
          : context.textes.retAssombrirCiel,
      onPressed: _cielAssombri ? null : _assombrirCiel,
    ),
  ];

  List<Widget> _controlesPinceau() => [
    Padding(
      padding: const EdgeInsets.fromLTRB(espace16, espace12, espace16, 0),
      child: Wrap(
        spacing: espace8,
        runSpacing: espace8,
        children: [
          ChoiceChip(
            avatar: const Icon(Icons.wb_sunny_outlined),
            label: LibellePastille(context.textes.eclaircir),
            selected: _eclaircir,
            onSelected: (_) => setState(() => _eclaircir = true),
          ),
          ChoiceChip(
            avatar: const Icon(Icons.nights_stay_outlined),
            label: LibellePastille(context.textes.assombrir),
            selected: !_eclaircir,
            onSelected: (_) => setState(() => _eclaircir = false),
          ),
        ],
      ),
    ),
    Padding(
      padding: const EdgeInsets.fromLTRB(espace16, espace12, espace16, 0),
      child: Semantics(
        label: context.textes.retTaillePinceau,
        container: true,
        child: Wrap(
          spacing: espace8,
          runSpacing: espace8,
          children: [
            for (var i = 0; i < taillesPinceau.length; i++)
              ChoiceChip(
                label: LibellePastille(nomTaillePinceau(context.textes, i)),
                tooltip: aideTaillePinceau(context.textes, i),
                selected: i == _taille,
                onSelected: (_) => setState(() => _taille = i),
              ),
          ],
        ),
      ),
    ),
    _BoutonAction(
      icone: _eclaircir ? Icons.wb_sunny_outlined : Icons.nights_stay_outlined,
      texte: traitPremierPlan(context.textes, eclaircir: _eclaircir),
      onPressed: _traitPremierPlan,
    ),
    _LienOutil(
      OutilId.composition,
      texte: context.textes.retLienComposition(
        outil: nomOutil(context.textes, OutilId.composition),
      ),
    ),
  ];
}

class _BoutonAction extends StatelessWidget {
  const _BoutonAction({
    required this.icone,
    required this.texte,
    required this.onPressed,
  });

  final IconData icone;
  final String texte;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(espace16, espace16, espace16, 0),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(zoneTactileMin, zoneTactileMin),
        ),
        onPressed: onPressed,
        // Libellé qui passe à la ligne si le texte est très grand.
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone),
            const SizedBox(width: espace8),
            Flexible(child: Text(texte)),
          ],
        ),
      ),
    ),
  );
}

class _LienOutil extends StatelessWidget {
  const _LienOutil(this.outil, {this.texte});

  final OutilId outil;
  final String? texte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(espace16, espace8, espace16, 0),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(zoneTactileMin, zoneTactileMin),
        ),
        onPressed: () => ouvrirOutil(context, outil),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.arrow_forward),
            const SizedBox(width: espace8),
            Flexible(
              child: Text(
                texte ??
                    context.textes.voirOutil(
                      outil: nomOutil(context.textes, outil),
                    ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
