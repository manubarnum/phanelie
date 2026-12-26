import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/navigation.dart';
import '../../calcul/capteurs.dart';
import '../../calcul/exposition.dart';
import '../../calcul/identifiants.dart';
import '../../calcul/parcours.dart' show EtatOutil;
import '../../calcul/prereglage.dart';
import '../../calcul/prise_de_vue.dart' show OrigineReglages;
import '../../calcul/profondeur_champ.dart';
import '../../commun/barre_outil.dart';
import '../../commun/bouton_essayer_photo.dart';
import '../../commun/curseur_gradue.dart';
import '../../commun/disposition_outil.dart';
import '../../commun/mots_entiers.dart';
import '../../commun/plateforme.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
import '../../theme/theme.dart';
import '../capteurs/textes_capteurs.dart' show libelleCapteur;
import '../prise_de_vue/prise_de_vue.dart';
import 'preferences_profondeur_champ.dart';
import 'schema_profil.dart';
import 'textes_profondeur_champ.dart';

/// Outil 2 : format, focale, ouverture et distance de mise au point → zone
/// nette, schéma de profil, hyperfocale ; mode macro par grossissement.
class EcranProfondeurChamp extends StatefulWidget {
  const EcranProfondeurChamp({
    super.key,
    this.prereglage,
    this.surEtat,
    this.web = surLeWeb,
  });

  /// État d'ouverture demandé par une fiche, le parcours ou l'outil
  /// Capteurs. Sans format précisé, l'outil s'ouvre en plein format. Le
  /// format n'est jamais mémorisé pendant une telle séance.
  final Prereglage? prereglage;

  /// Appelé quand la profondeur de champ change (parcours guidé).
  final ValueChanged<EtatOutil>? surEtat;

  /// Version web : sans le bouton qui ouvre la Prise de vue.
  final bool web;

  @override
  State<EcranProfondeurChamp> createState() => _EcranProfondeurChampState();
}

class _EcranProfondeurChampState extends State<EcranProfondeurChamp> {
  static const int _ouvertureDeDepart = 15; // f/8
  static const double _distanceDeDepartMm = 3000;

  final PreferencesProfondeurChamp _prefs = PreferencesProfondeurChamp.instance;

  /// Dernière profondeur transmise à [EcranProfondeurChamp.surEtat], hors
  /// mode macro.
  double? _profondeurSignalee;

  void _signalerEtat(double profondeurM) {
    final f = widget.surEtat;
    if (f == null || profondeurM == _profondeurSignalee) return;
    _profondeurSignalee = profondeurM;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) f(EtatOutil(profondeurChampM: profondeurM));
    });
  }

  late Capteur _capteur;

  /// Format hors des pastilles, venu d'un préréglage (1 pouce…).
  CapteurId? _capteurTemporaire;

  late double _focaleMm;
  late int _ouverture;
  late double _distanceMm;
  late bool _macro;
  late int _grossissement;

  /// Un geste a déjà eu lieu : le format mémorisé, lu plus tard, ne
  /// remplace plus le format affiché.
  bool _touche = false;

  bool get _parPrereglage => widget.prereglage != null;

  @override
  void initState() {
    super.initState();
    _appliquerDepart(
      widget.prereglage?.capteur ??
          (_parPrereglage ? CapteurId.pleinFormat : _prefs.capteur.value),
    );
    final id = _capteur.id;
    if (!formatsProfondeurChamp.contains(id)) _capteurTemporaire = id;
    if (!_parPrereglage && !_prefs.charge) {
      _prefs.charger().then((_) {
        if (!mounted || _touche || _prefs.capteur.value == _capteur.id) return;
        setState(() => _appliquerDepart(_prefs.capteur.value));
      });
    }
  }

  /// Réglages de départ pour le format [id], préréglage compris.
  void _appliquerDepart(CapteurId id) {
    final p = widget.prereglage;
    _capteur = capteurParId(id);
    final focaleEq = p?.focaleEqMm;
    // Une focale nulle, négative ou infinie ferait lever une ArgumentError
    // au cran le plus proche : focale de départ à la place.
    _focaleMm = focaleEq != null && focaleEq > 0 && focaleEq.isFinite
        ? focalePourMemeCadrage(
            focaleEq,
            capteurParId(CapteurId.pleinFormat),
            _capteur,
          )
        : _focaleDeDepart(_capteur);
    final ouverture = p?.ouverture;
    _ouverture = ouverture != null && ouverture >= 0
        ? math.min(ouverture, Reglage.ouverture.indexMax)
        : _ouvertureDeDepart;
    final distance = p?.distanceM;
    _distanceMm = distance != null && distance > 0
        ? distance * 1000
        : _distanceDeDepartMm;
    if (p?.faireLePointHyperfocale ?? false) _distanceMm = _hyperfocaleMm;
    _bornerDistance();
    final m = p?.grossissement;
    _macro = m != null && m > 0;
    _grossissement = _macro
        ? indexCranLePlusProche(m!, grossissements)
        : grossissements.length - 1;
  }

  /// 50 mm, ou le module principal du téléphone.
  static double _focaleDeDepart(Capteur c) =>
      c.id == CapteurId.smartphone ? modulesTelephone[1].focaleMm : 50;

  double get _n => nombreOuvertureExact(_ouverture);
  double get _cercleMm => cercleConfusionMm(_capteur.coefficient);
  double get _hyperfocaleMm => hyperfocaleMm(_focaleMm, _n, _cercleMm);
  double get _distanceMinMm => distanceMinimaleMm(_focaleMm);

  /// La mise au point ne descend pas sous la distance minimale de la focale.
  void _bornerDistance() => _distanceMm = math.max(_distanceMm, _distanceMinMm);

  void _changerCapteur(CapteurId id) {
    if (id == _capteur.id) return;
    final vers = capteurParId(id);
    setState(() {
      _touche = true;
      // À cadrage égal : la focale la plus proche sur le nouveau format.
      _focaleMm = focalePourMemeCadrage(_focaleMm, _capteur, vers);
      _capteur = vers;
      _bornerDistance();
    });
    if (!_parPrereglage && formatsProfondeurChamp.contains(id)) {
      _prefs.choisirCapteur(id);
    }
  }

  void _changer(VoidCallback modification) {
    setState(() {
      _touche = true;
      modification();
    });
  }

  void _changerFocale(int index) => _changer(() {
    final crans = focalesPour(_capteur);
    _focaleMm = crans[index.clamp(0, crans.length - 1)];
    _bornerDistance();
  });

  void _changerOuverture(int index) =>
      _changer(() => _ouverture = index.clamp(0, Reglage.ouverture.indexMax));

  void _changerDistance(double distanceMm) => _changer(() {
    _distanceMm = distanceMm;
    _bornerDistance();
  });

  void _reinitialiser() {
    setState(() {
      _appliquerDepart(_capteur.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final nom = nomOutil(context.textes, OutilId.profondeurChamp);
    final hyperfocale = _hyperfocaleMm;
    final zone = zoneNettete(_focaleMm, _n, _cercleMm, _distanceMm);
    // En macro, rien n'est transmis : la profondeur macro validerait
    // « moins de 10 cm » (étape 3 du parcours) sans toucher à l'ouverture.
    if (!_macro) _signalerEtat(zone.totaleMm / 1000);
    final pastilles = [...formatsProfondeurChamp, ?_capteurTemporaire];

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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: espace12),
              child: Wrap(
                spacing: espace8,
                alignment: WrapAlignment.center,
                children: [
                  for (final id in pastilles)
                    ChoiceChip(
                      label: LibellePastille(
                        libelleCapteur(context.textes, id),
                      ),
                      selected: id == _capteur.id,
                      onSelected: (_) => _changerCapteur(id),
                    ),
                ],
              ),
            ),
            const SizedBox(height: espace12),
            if (_macro)
              _ResultatsMacro(
                n: _n,
                cercleMm: _cercleMm,
                grossissement: grossissements[_grossissement],
              )
            else ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: espace16),
                child: SchemaProfil(
                  zone: zone,
                  distanceMm: _distanceMm,
                  hyperfocaleMm: hyperfocale,
                ),
              ),
              const SizedBox(height: espace8),
              _Resultats(
                zone: zone,
                hyperfocaleMm: hyperfocale,
                // E11 : une hyperfocale sous la distance minimale ne peut pas
                // être atteinte, mais la zone nette va déjà jusqu'à l'infini.
                pointFait:
                    (_distanceMm - hyperfocale).abs() <= 5 ||
                    hyperfocale < _distanceMinMm,
                onHyperfocale: () => _changerDistance(hyperfocale),
              ),
            ],
          ],
          droite: [
            _ReglageFocale(
              capteur: _capteur,
              focaleMm: _focaleMm,
              onIndex: _changerFocale,
            ),
            _ReglageOuverture(index: _ouverture, onIndex: _changerOuverture),
            if (_macro)
              _ReglageGrossissement(
                index: _grossissement,
                onIndex: (i) => _changer(
                  () => _grossissement = i.clamp(0, grossissements.length - 1),
                ),
              )
            else
              _ReglageDistance(
                distanceMm: _distanceMm,
                minimumMm: _distanceMinMm,
                onDistance: _changerDistance,
              ),
            SwitchListTile(
              title: MotsEntiers(
                child: Text(context.textes.macroMode, style: s.corps),
              ),
              subtitle: MotsEntiers(
                child: Text(
                  context.textes.macroModeDetail,
                  style: s.legende.copyWith(color: c.texteSecondaire),
                ),
              ),
              value: _macro,
              onChanged: (v) => _changer(() => _macro = v),
            ),
            if (outilDisponible(OutilId.priseDeVue, web: widget.web))
              BoutonEssayerPhoto(
                onEssayer: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => EcranPriseDeVue(
                      origine: OrigineReglages.profondeur,
                      ouverture: _ouverture,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ReglageFocale extends StatelessWidget {
  const _ReglageFocale({
    required this.capteur,
    required this.focaleMm,
    required this.onIndex,
  });

  final Capteur capteur;
  final double focaleMm;
  final ValueChanged<int> onIndex;

  @override
  Widget build(BuildContext context) {
    final crans = focalesPour(capteur);
    final index = indexCranLePlusProche(focaleMm, crans);
    final dernier = crans.length - 1;
    return CurseurGradue(
      nom: context.textes.focale,
      valeur: libelleFocale(context.textes, focaleMm),
      detail: libelleEquivalent(context.textes, focaleMm, capteur),
      index: index,
      indexMax: dernier,
      crans: 1,
      aideMoins: context.textes.focalePlusCourte,
      aidePlus: context.textes.focalePlusLongue,
      onMoins: index > 0 ? () => onIndex(index - 1) : null,
      onPlus: index < dernier ? () => onIndex(index + 1) : null,
      onIndex: onIndex,
    );
  }
}

/// Ouverture orientée comme dans l'outil Exposition : f/22 à gauche, f/1.4
/// à droite (vers la droite, plus ouvert, moins de profondeur).
class _ReglageOuverture extends StatelessWidget {
  const _ReglageOuverture({required this.index, required this.onIndex});

  final int index;
  final ValueChanged<int> onIndex;

  @override
  Widget build(BuildContext context) {
    final dernier = Reglage.ouverture.indexMax;
    final position = dernier - index;
    return CurseurGradue(
      nom: context.textes.reglageOuverture,
      valeur: libelleOuverture(index),
      index: position,
      indexMax: dernier,
      aideMoins: context.textes.fermerDiaphragme,
      aidePlus: context.textes.ouvrirDiaphragme,
      onMoins: index < dernier ? () => onIndex(index + 1) : null,
      onPlus: index > 0 ? () => onIndex(index - 1) : null,
      onIndex: (p) => onIndex(dernier - p),
    );
  }
}

/// Mise au point sur les crans de la table ; la distance peut être hors cran
/// (hyperfocale, préréglage) : le curseur se place au cran le plus proche.
class _ReglageDistance extends StatelessWidget {
  const _ReglageDistance({
    required this.distanceMm,
    required this.minimumMm,
    required this.onDistance,
  });

  final double distanceMm;
  final double minimumMm;
  final ValueChanged<double> onDistance;

  @override
  Widget build(BuildContext context) {
    const crans = distancesMiseAuPointM;
    final distanceM = distanceMm / 1000;
    final minimumM = minimumMm / 1000;
    final plusLoin = cranSuivant(distanceM);
    final plusPres =
        cranPrecedent(distanceM, minimumM: minimumM) ??
        (distanceMm > minimumMm * 1.0001 ? minimumM : null);
    return CurseurGradue(
      nom: context.textes.miseAuPoint,
      valeur: libelleDistance(context.textes, distanceMm),
      index: indexCranLePlusProche(distanceM, crans),
      indexMax: crans.length - 1,
      crans: 1,
      aideMoins: context.textes.plusPres,
      aidePlus: context.textes.plusLoin,
      onMoins: plusPres == null ? null : () => onDistance(plusPres * 1000),
      onPlus: plusLoin == null ? null : () => onDistance(plusLoin * 1000),
      // Les crans sous la distance minimale ramènent au minimum.
      onIndex: (i) => onDistance(crans[i] * 1000),
    );
  }
}

class _ReglageGrossissement extends StatelessWidget {
  const _ReglageGrossissement({required this.index, required this.onIndex});

  final int index;
  final ValueChanged<int> onIndex;

  @override
  Widget build(BuildContext context) {
    final dernier = grossissements.length - 1;
    return CurseurGradue(
      nom: context.textes.grossissement,
      valeur: libelleGrossissement(grossissements[index]),
      index: index,
      indexMax: dernier,
      crans: 1,
      aideMoins: context.textes.grossissementPlusFaible,
      aidePlus: context.textes.grossissementPlusFort,
      onMoins: index > 0 ? () => onIndex(index - 1) : null,
      onPlus: index < dernier ? () => onIndex(index + 1) : null,
      onIndex: onIndex,
    );
  }
}

/// Résultats : zone nette, profondeur totale, répartition, hyperfocale.
class _Resultats extends StatelessWidget {
  const _Resultats({
    required this.zone,
    required this.hyperfocaleMm,
    required this.pointFait,
    required this.onHyperfocale,
  });

  final ZoneNettete zone;
  final double hyperfocaleMm;
  final bool pointFait;
  final VoidCallback onHyperfocale;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: espace16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          espace16,
          espace12,
          espace16,
          espace4,
        ),
        child: Column(
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                libelleZone(context.textes, zone),
                textAlign: TextAlign.center,
                style: s.sousTitre,
              ),
            ),
            const SizedBox(height: espace4),
            Text(
              libelleProfondeur(context.textes, zone),
              textAlign: TextAlign.center,
              style: s.legende.copyWith(color: c.texteSecondaire),
            ),
            const SizedBox(height: espace4),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: espace8,
              children: [
                Tooltip(
                  message: context.textes.hyperfocaleAide,
                  triggerMode: TooltipTriggerMode.tap,
                  showDuration: const Duration(seconds: 5),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: zoneTactileMin,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            libelleHyperfocale(context.textes, hyperfocaleMm),
                            style: s.legende.copyWith(
                              color: c.accentTexte,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: espace4),
                        Icon(
                          Icons.info_outline,
                          size: 16,
                          color: c.accentTexte,
                        ),
                      ],
                    ),
                  ),
                ),
                // Point fait : un texte d'état, pas un bouton désactivé,
                // trop peu contrasté pour porter une information.
                if (pointFait)
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: zoneTactileMin,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check, size: 18, color: c.etatCorrecte),
                        const SizedBox(width: espace4),
                        Flexible(
                          child: Text(
                            context.textes.netJusquALInfini,
                            style: s.legende.copyWith(
                              color: c.etatCorrecte,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  TextButton(
                    onPressed: onHyperfocale,
                    child: Text(context.textes.hyperfocaleBouton),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Résultats du mode macro : profondeur de champ, ouverture effective et
/// perte de lumière.
class _ResultatsMacro extends StatelessWidget {
  const _ResultatsMacro({
    required this.n,
    required this.cercleMm,
    required this.grossissement,
  });

  final double n;
  final double cercleMm;
  final double grossissement;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    final s = context.styles;
    final secondaire = s.corps.copyWith(color: c.texteSecondaire);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: espace16),
      child: Padding(
        padding: const EdgeInsets.all(espace16),
        child: Column(
          children: [
            Semantics(
              liveRegion: true,
              child: MotsEntiers(
                child: Text(
                  libelleProfondeurMacro(
                    context.textes,
                    profondeurChampMacroMm(n, cercleMm, grossissement),
                  ),
                  textAlign: TextAlign.center,
                  style: s.sousTitre,
                ),
              ),
            ),
            const SizedBox(height: espace8),
            MotsEntiers(
              child: Text(
                libelleOuvertureEffectiveComplete(
                  context.textes,
                  ouvertureEffective(n, grossissement),
                ),
                textAlign: TextAlign.center,
                style: secondaire,
              ),
            ),
            MotsEntiers(
              child: Text(
                libellePerteLumiere(
                  context.textes,
                  perteLumiereIL(grossissement),
                ),
                textAlign: TextAlign.center,
                style: secondaire,
              ),
            ),
            const SizedBox(height: espace8),
            MotsEntiers(
              child: Text(
                context.textes.macroAide,
                textAlign: TextAlign.center,
                style: s.legende.copyWith(color: c.texteSecondaire),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
