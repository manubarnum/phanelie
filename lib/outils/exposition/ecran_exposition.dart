import 'package:flutter/material.dart';

import '../../app/navigation.dart';
import '../../calcul/exposition.dart';
import '../../calcul/identifiants.dart';
import '../../calcul/parcours.dart' show EtatOutil;
import '../../calcul/prereglage.dart';
import '../../calcul/prise_de_vue.dart' show OrigineReglages;
import '../../commun/barre_outil.dart';
import '../../commun/bouton_essayer_photo.dart';
import '../../commun/curseur_gradue.dart';
import '../../commun/disposition_outil.dart';
import '../../commun/jauge_il.dart';
import '../../commun/message_limite.dart';
import '../../commun/mots_entiers.dart';
import '../../commun/plateforme.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
import '../../theme/theme.dart';
import '../prise_de_vue/prise_de_vue.dart';
import 'preferences_exposition.dart';
import 'textes_exposition.dart';
import 'vignette_exposition.dart';

/// Outil 1 : triangle ouverture · vitesse · ISO, avec filtre ND.
///
/// Équivalence : un réglage est verrouillé ; modifier un autre réglage
/// ajuste le troisième pour garder la même exposition. Libre : rien n'est
/// compensé ; la jauge montre l'écart avec la référence.
class EcranExposition extends StatefulWidget {
  const EcranExposition({
    super.key,
    this.prereglage,
    this.surEtat,
    this.web = surLeWeb,
  });

  /// État d'ouverture demandé par une fiche ou le parcours.
  final Prereglage? prereglage;

  /// Appelé après chaque changement de l'exposition ou de la référence
  /// (parcours guidé).
  final ValueChanged<EtatOutil>? surEtat;

  /// Version web : sans le bouton qui ouvre la Prise de vue.
  final bool web;

  @override
  State<EcranExposition> createState() => _EcranExpositionState();
}

class _EcranExpositionState extends State<EcranExposition> {
  final PreferencesExposition _prefs = PreferencesExposition.instance;

  late final Exposition _depart;
  late final Exposition _referenceDepart;

  late ModeExposition _mode;
  late Exposition _expo;
  late Exposition _reference;
  late Reglage _verrou;

  /// Pas imposé pour la séance par un préréglage hors IL entier ; la
  /// préférence n'est pas modifiée.
  Pas? _pasSeance;

  // Dernier geste, pour le message du mode Équivalence.
  Exposition? _avantGeste;
  Reglage? _modifie;
  String? _messageFiltre;
  bool _butee = false;

  /// Pastille « Libre » du filtre ND choisie.
  bool _filtreLibre = false;

  Pas get _pas => _pasSeance ?? _prefs.pas.value;

  /// Dernier état transmis à [EcranExposition.surEtat].
  (Exposition, Exposition)? _etatSignale;

  void _signalerEtat() {
    final f = widget.surEtat;
    final etat = (_expo, _reference);
    if (f == null || etat == _etatSignale) return;
    _etatSignale = etat;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) f(EtatOutil(exposition: etat.$1, reference: etat.$2));
    });
  }

  @override
  void initState() {
    super.initState();
    final p = widget.prereglage;
    final demande = Exposition(
      p?.ouverture ?? expositionDeDepart.ouverture,
      p?.vitesse ?? expositionDeDepart.vitesse,
      p?.iso ?? expositionDeDepart.iso,
      p?.filtreNd ?? 0,
    );
    _depart = demande.estValide ? demande : expositionDeDepart;
    final reference = p?.reference;
    _referenceDepart = reference != null && reference.estValide
        ? reference
        : _depart;
    _mode = p?.mode ?? ModeExposition.equivalence;
    _verrou = p?.verrouille ?? Reglage.iso;
    _expo = _depart;
    _reference = _referenceDepart;
    _filtreLibre = !_estFiltrePropose(_depart.filtreNd);
    _imposerPasDuDepart();
    _prefs.pas.addListener(_rafraichir);
    _prefs.charger();
  }

  @override
  void dispose() {
    _prefs.pas.removeListener(_rafraichir);
    super.dispose();
  }

  void _rafraichir() {
    if (mounted) setState(() {});
  }

  static bool _auILEntier(Exposition e) =>
      [e.ouverture, e.vitesse, e.iso, e.filtreNd].every((i) => i % 3 == 0);

  /// Pas de 1/3 d'IL pour la séance quand le départ ou sa référence sont
  /// hors IL entier : à l'ouverture et à chaque réinitialisation.
  void _imposerPasDuDepart() {
    if (!_auILEntier(_depart) || !_auILEntier(_referenceDepart)) {
      _pasSeance = Pas.tiersIL;
    }
  }

  static bool _estFiltrePropose(int tiers) =>
      FiltreNd.values.any((f) => f.tiers == tiers);

  void _oublierGeste() {
    _avantGeste = null;
    _modifie = null;
    _messageFiltre = null;
    _butee = false;
  }

  void _debutGeste(Reglage r) {
    _avantGeste = _expo;
    _modifie = r;
    _messageFiltre = null;
  }

  void _modifier(Reglage r, int index) {
    if (index == _expo.indexDe(r)) return;
    if (_mode == ModeExposition.libre) {
      setState(() => _expo = _expo.avecIndex(r, index));
      return;
    }
    final compensee = compenser(_expo, r, index, _verrou);
    setState(() {
      _butee = compensee == null;
      if (compensee != null) _expo = compensee;
    });
  }

  void _choisirFiltre(int tiers) {
    if (tiers == _expo.filtreNd) return;
    if (_mode == ModeExposition.libre) {
      setState(() {
        _oublierGeste();
        _expo = _expo.copieAvec(filtreNd: tiers);
      });
      return;
    }
    final compensee = compenserFiltreNd(
      _expo,
      tiers,
      reglageCompensantFiltreNd(_verrou),
    );
    setState(() {
      _oublierGeste();
      if (compensee == null) {
        _butee = true;
      } else {
        _messageFiltre = messageFiltreNd(context.textes, _expo, compensee);
        _expo = compensee;
      }
    });
  }

  void _choisirPastilleFiltre(FiltreNd f) {
    final tiers = f.tiers;
    if (tiers == null) {
      if (_expo.filtreNd < filtreNdLibreMinTiers) {
        _choisirFiltre(filtreNdLibreMinTiers);
      }
      // En butée, le filtre n'a pas pu être posé : la pastille ne change pas.
      if (_expo.filtreNd >= filtreNdLibreMinTiers) {
        setState(() => _filtreLibre = true);
      }
      return;
    }
    setState(() => _filtreLibre = false);
    _choisirFiltre(tiers);
  }

  void _changerMode(ModeExposition mode) {
    if (mode == _mode) return;
    setState(() {
      _mode = mode;
      // La référence est gardée (celle du départ ou d'un préréglage) :
      // l'Équivalence conserve l'exposition, donc l'écart ne change pas.
      _oublierGeste();
    });
  }

  void _verrouiller(Reglage r) {
    setState(() {
      _verrou = r;
      _oublierGeste();
    });
  }

  void _changerPas(bool tiers) {
    final nouveau = tiers ? Pas.tiersIL : Pas.unIL;
    setState(() {
      _pasSeance = null;
      if (nouveau == Pas.unIL) {
        _expo = arrondiPourPasUnIL(
          _expo,
          _mode,
          _modifie,
          _verrou,
          reference: _reference,
        );
        _reference = _reference.arrondiAuILEntier();
      }
      _oublierGeste();
    });
    _prefs.choisirPas(nouveau);
  }

  void _reinitialiser() {
    setState(() {
      _expo = _depart;
      _reference = _referenceDepart;
      _filtreLibre = !_estFiltrePropose(_depart.filtreNd);
      _imposerPasDuDepart();
      _oublierGeste();
    });
  }

  String get _message {
    final avant = _avantGeste;
    final texte =
        _messageFiltre ??
        (avant == null
            ? ''
            : messageCompensation(
                context.textes,
                avant,
                _expo,
                modifie: _modifie,
              ));
    return texte.isEmpty ? context.textes.expoConsigne : texte;
  }

  /// Ouvre la Prise de vue avec l'ouverture, la vitesse et le filtre ND
  /// choisis ; l'ISO y reste auto. En mode Libre, l'écart avec la référence
  /// est gardé sur la photo.
  void _essayerPhoto() {
    final ecart = _mode == ModeExposition.libre
        ? _expo.ecartEnTiers(_reference)
        : 0;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranPriseDeVue(
          origine: OrigineReglages.calculateur,
          ouverture: _expo.ouverture,
          vitesse: _expo.vitesse,
          ecartEnTiers: ecart,
          filtreNd: _expo.filtreNd,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final libre = _mode == ModeExposition.libre;
    final ecart = _expo.ecartEnTiers(_reference);
    final nom = nomOutil(context.textes, OutilId.exposition);
    _signalerEtat();

    return Scaffold(
      backgroundColor: c.fond,
      appBar: barreOutil(
        context,
        titre: nom,
        aideReinitialiser: context.textes.reglagesDeDepart,
        onReinitialiser: _reinitialiser,
      ),
      body: SafeArea(
        top: false,
        child: DispositionOutil(
          gauche: [
            _ChoixMode(mode: _mode, onChoix: _changerMode),
            const SizedBox(height: espace8),
            _ModeReflex(
              libelle: libelleModeReflex(
                context.textes,
                modeReflex(_mode, _modifie, _verrou),
              ),
              aide: aideModeReflex(context.textes, _mode),
            ),
            const SizedBox(height: espace12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: espace16),
              child: VignetteExposition(expo: _expo, ecart: libre ? ecart : 0),
            ),
            const SizedBox(height: espace12),
            if (libre)
              _PanneauLibre(
                ecart: ecart,
                reference: _reference,
                onDefinirReference: () => setState(() => _reference = _expo),
              )
            else if (_butee)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: espace16),
                child: MessageLimite(),
              )
            else
              _Message(texte: _message),
          ],
          droite: [
            const _SensLumiere(),
            for (final r in Reglage.values)
              _LigneReglage(
                reglage: r,
                index: _expo.indexDe(r),
                crans: _pas.crans,
                verrouille: libre ? null : _verrou == r,
                onVerrouiller: () => _verrouiller(r),
                onDebut: () => _debutGeste(r),
                onIndex: (i) => _modifier(r, i),
              ),
            _ReglageFiltre(
              tiers: _expo.filtreNd,
              libre: _filtreLibre,
              onPastille: _choisirPastilleFiltre,
              onTiers: _choisirFiltre,
            ),
            SwitchListTile(
              title: MotsEntiers(
                child: Text(context.textes.expoPasTiers, style: s.corps),
              ),
              subtitle: MotsEntiers(
                child: Text(
                  detailPas(context.textes, _pas),
                  style: s.legende.copyWith(color: c.texteSecondaire),
                ),
              ),
              value: _pas == Pas.tiersIL,
              onChanged: _changerPas,
            ),
            if (outilDisponible(OutilId.priseDeVue, web: widget.web))
              BoutonEssayerPhoto(onEssayer: _essayerPhoto),
          ],
        ),
      ),
    );
  }
}

/// Bascule Équivalence / Libre.
class _ChoixMode extends StatelessWidget {
  const _ChoixMode({required this.mode, required this.onChoix});

  final ModeExposition mode;
  final ValueChanged<ModeExposition> onChoix;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: espace8,
      children: [
        for (final (m, libelle, icone) in [
          (
            ModeExposition.equivalence,
            context.textes.modeEquivalence,
            Icons.balance_outlined,
          ),
          (ModeExposition.libre, context.textes.modeLibre, Icons.tune_outlined),
        ])
          ChoiceChip(
            avatar: Icon(icone),
            label: LibellePastille(libelle),
            selected: m == mode,
            showCheckmark: false,
            onSelected: (_) => onChoix(m),
          ),
      ],
    );
  }
}

/// Mode du reflex équivalent, discret, avec son aide à l'appui.
class _ModeReflex extends StatelessWidget {
  const _ModeReflex({required this.libelle, required this.aide});

  final String libelle;
  final String aide;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    return Tooltip(
      message: aide,
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 4),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: zoneTactileMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: espace16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: MotsEntiers(
                  child: Text(
                    libelle,
                    textAlign: TextAlign.center,
                    style: s.legende.copyWith(
                      color: c.accentTexte,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: espace4),
              Icon(Icons.info_outline, size: 16, color: c.accentTexte),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rappel du sens des boutons : le + de l'ouverture fait baisser le nombre
/// affiché (f/8 → f/5.6).
class _SensLumiere extends StatelessWidget {
  const _SensLumiere();

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final style = context.styles.legende.copyWith(color: c.texteSecondaire);
    return Padding(
      padding: const EdgeInsets.fromLTRB(espace16, 0, espace16, espace8),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: espace4,
        children: [
          Icon(Icons.remove, size: 16, color: c.texteSecondaire),
          Text(context.textes.moinsDeLumiere, style: style),
          Text('·', style: style),
          Icon(Icons.add, size: 16, color: c.texteSecondaire),
          Text(context.textes.plusDeLumiere, style: style),
        ],
      ),
    );
  }
}

/// Un réglage, orienté selon la lumière : vers la droite (+), toujours plus
/// de lumière. L'ouverture est donc inversée (f/22 à gauche, f/1.4 à
/// droite) : une compensation fait partir deux curseurs en sens opposé.
class _LigneReglage extends StatelessWidget {
  const _LigneReglage({
    required this.reglage,
    required this.index,
    required this.crans,
    required this.verrouille,
    required this.onVerrouiller,
    required this.onDebut,
    required this.onIndex,
  });

  final Reglage reglage;
  final int index;
  final int crans;

  /// `null` : pas de cadenas (mode Libre).
  final bool? verrouille;
  final VoidCallback onVerrouiller;
  final VoidCallback onDebut;
  final ValueChanged<int> onIndex;

  @override
  Widget build(BuildContext context) {
    final dernier = reglage.indexMax;
    final nom = nomReglage(context.textes, reglage);

    // Position sur la piste (0 = le moins de lumière) <-> index.
    int versIndex(int position) =>
        reglage.sensLumiere > 0 ? position : dernier - position;
    final position = versIndex(index);

    // Au pas de 1 IL, la piste s'arrête sur les IL entiers.
    int caler(int p) => crans == 1 ? p : ((p + 1) ~/ 3) * 3;

    void pas(int sens) {
      onDebut();
      onIndex(versIndex(position + sens * crans));
    }

    return CurseurGradue(
      nom: nom,
      valeur: libelleReglage(context.textes, reglage, index),
      index: position,
      indexMax: dernier,
      aideMoins: context.textes.moinsDeLumiereReglage(reglage: nom),
      aidePlus: context.textes.plusDeLumiereReglage(reglage: nom),
      onMoins: position - crans >= 0 ? () => pas(-1) : null,
      onPlus: position + crans <= dernier ? () => pas(1) : null,
      onDebut: onDebut,
      onIndex: (p) => onIndex(versIndex(caler(p))),
      verrouille: verrouille,
      onVerrou: onVerrouiller,
      etatVerrouille: reglage == Reglage.ouverture
          ? context.textes.ouvertureVerrouillee
          : context.textes.isoVerrouille,
    );
  }
}

/// Filtre ND : pastilles, puis densité libre de 1 à 15 IL.
class _ReglageFiltre extends StatelessWidget {
  const _ReglageFiltre({
    required this.tiers,
    required this.libre,
    required this.onPastille,
    required this.onTiers,
  });

  final int tiers;
  final bool libre;
  final ValueChanged<FiltreNd> onPastille;
  final ValueChanged<int> onTiers;

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    const nombre =
        (filtreNdMaxTiers - filtreNdLibreMinTiers) ~/ filtreNdLibrePasTiers;
    final position = ((tiers - filtreNdLibreMinTiers) ~/ filtreNdLibrePasTiers)
        .clamp(0, nombre);
    int versTiers(int p) => filtreNdLibreMinTiers + p * filtreNdLibrePasTiers;

    return Padding(
      padding: const EdgeInsets.only(top: espace8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: espace16),
            child: Text(context.textes.filtreNd, style: s.sousTitre),
          ),
          const SizedBox(height: espace4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: espace12),
            child: Wrap(
              spacing: espace8,
              children: [
                for (final f in FiltreNd.values)
                  ChoiceChip(
                    label: LibellePastille(nomChoixFiltreNd(context.textes, f)),
                    selected: f == FiltreNd.libre
                        ? libre
                        : !libre && f.tiers == tiers,
                    onSelected: (_) => onPastille(f),
                  ),
              ],
            ),
          ),
          if (libre)
            CurseurGradue(
              nom: context.textes.filtreNd,
              valeur: libelleFiltreNd(context.textes, tiers),
              index: position,
              indexMax: nombre,
              crans: 1,
              aideMoins: context.textes.filtreMoinsDense,
              aidePlus: context.textes.filtrePlusDense,
              onMoins: position > 0
                  ? () => onTiers(versTiers(position - 1))
                  : null,
              onPlus: position < nombre
                  ? () => onTiers(versTiers(position + 1))
                  : null,
              onIndex: (p) => onTiers(versTiers(p)),
            ),
        ],
      ),
    );
  }
}

/// Explication du mode Équivalence.
class _Message extends StatelessWidget {
  const _Message({required this.texte});

  final String texte;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    return Semantics(
      liveRegion: true,
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: espace16),
        child: Padding(
          padding: const EdgeInsets.all(espace12),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: c.accentTexte),
              const SizedBox(width: espace12),
              Expanded(
                child: MotsEntiers(child: Text(texte, style: s.corps)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mode Libre : jauge de l'écart avec la référence, et bouton pour la
/// redéfinir.
class _PanneauLibre extends StatelessWidget {
  const _PanneauLibre({
    required this.ecart,
    required this.reference,
    required this.onDefinirReference,
  });

  final int ecart;
  final Exposition reference;
  final VoidCallback onDefinirReference;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    return Column(
      children: [
        JaugeIL(ecartTiers: ecart),
        const SizedBox(height: espace8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: espace16),
          child: MotsEntiers(
            child: Text(
              libelleReference(context.textes, reference),
              textAlign: TextAlign.center,
              style: s.legende.copyWith(color: c.texteSecondaire),
            ),
          ),
        ),
        TextButton.icon(
          onPressed: onDefinirReference,
          icon: const Icon(Icons.push_pin_outlined),
          label: Text(context.textes.expoDefinirReference),
        ),
      ],
    );
  }
}
