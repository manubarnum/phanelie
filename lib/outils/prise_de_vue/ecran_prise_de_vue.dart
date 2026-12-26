import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../app/signalement.dart';
import '../../calcul/identifiants.dart';
import '../../calcul/prise_de_vue.dart';
import '../../commun/barre_outil.dart';
import '../../commun/grille_composition.dart';
import '../../commun/mots_entiers.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
import '../../natif/canal_galerie.dart';
import '../../theme/theme.dart';
import 'atelier_simulation.dart';
import 'examen_photo.dart';
import 'partage.dart';
import 'service_prise_de_vue.dart';
import 'textes_prise_de_vue.dart';

/// Outil 8 : viseur, prise de la photo, puis simulation des réglages
/// choisis sur la photo. L'appareil photo n'est ouvert que si l'écran est
/// visible (aucune page par-dessus : [TickerMode]), l'appli au premier plan
/// et aucune photo en cours d'examen.
class EcranPriseDeVue extends StatefulWidget {
  EcranPriseDeVue({
    super.key,
    this.origine,
    this.ouverture,
    this.vitesse,
    this.ecartEnTiers = 0,
    this.filtreNd = 0,
    ServicePriseDeVue? service,
    this.atelier,
  }) : service = service ?? PriseDeVueCamera();

  /// Outil qui a ouvert la Prise de vue ; `null` depuis la liste des outils
  /// (départ aux réglages de la photo).
  final OrigineReglages? origine;

  /// Index des tables d'exposition repris de l'outil d'origine.
  final int? ouverture;
  final int? vitesse;

  /// Écart voulu avec l'exposition de la photo (mode Libre de l'outil
  /// Exposition).
  final int ecartEnTiers;

  /// Filtre ND repris du calculateur, en tiers d'IL : compté dans
  /// l'exposition simulée (l'ISO auto compense sa perte de lumière).
  final int filtreNd;

  /// Appareil photo (remplacé dans les tests).
  final ServicePriseDeVue service;

  /// Atelier de rendu d'une photo (remplacé dans les tests).
  final AtelierSimulation Function(PhotoPrise photo)? atelier;

  @override
  State<EcranPriseDeVue> createState() => _EcranPriseDeVueState();
}

class _EcranPriseDeVueState extends State<EcranPriseDeVue> {
  late final AppLifecycleListener _cycle;
  bool _visible = false;
  bool _premierPlan = true;
  bool _priseEnCours = false;
  bool _grille = false;
  PhotoPrise? _photo;

  /// Incrémenté par la flèche de la barre : l'examen revient aux réglages
  /// de départ, comme dans les autres outils (la photo reste).
  int _remise = 0;

  ServicePriseDeVue get _service => widget.service;

  @override
  void initState() {
    super.initState();
    _cycle = AppLifecycleListener(
      onShow: () => _changer(premierPlan: true),
      onHide: () => _changer(premierPlan: false),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _changer(visible: TickerMode.valuesOf(context).enabled);
  }

  void _changer({bool? visible, bool? premierPlan}) {
    _visible = visible ?? _visible;
    _premierPlan = premierPlan ?? _premierPlan;
    if (_visible && _premierPlan && _photo == null) {
      _service.ouvrir();
    } else {
      _service.fermer();
    }
  }

  Future<void> _prendre() async {
    if (_priseEnCours) return;
    setState(() => _priseEnCours = true);
    try {
      final photo = await _service.prendre();
      if (!mounted) return;
      setState(() => _photo = photo);
      _changer();
    } catch (e) {
      debugPrint('Prise de vue : $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: MotsEntiers(child: Text(context.textes.pdvPriseEchec)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _priseEnCours = false);
    }
  }

  void _reprendre() {
    setState(() => _photo = null);
    _changer();
  }

  // Photo sans réglages connus : gardée ou partagée telle quelle.
  Future<void> _enregistrerPhoto(Uint8List jpeg) async {
    final textes = context.textes;
    final messager = ScaffoldMessenger.of(context);
    final resultat = await enregistrerDansGalerie(
      jpeg,
      nomFichierPhoto(DateTime.now()),
    );
    messager.showSnackBar(
      SnackBar(
        content: MotsEntiers(
          child: Text(messageEnregistrement(textes, resultat, photo: true)),
        ),
      ),
    );
  }

  Future<void> _partagerPhoto(Uint8List jpeg) async {
    final textes = context.textes;
    final messager = ScaffoldMessenger.of(context);
    try {
      await partagerImage(
        jpeg,
        nomFichierPhoto(DateTime.now()),
        legende: textes.partageSignature,
      );
    } catch (e) {
      debugPrint('Partage de la photo : $e');
      messager.showSnackBar(
        SnackBar(content: MotsEntiers(child: Text(textes.pdvPartageEchec))),
      );
    }
  }

  @override
  void dispose() {
    _cycle.dispose();
    _service.fermer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nom = nomOutil(context.textes, OutilId.priseDeVue);
    final photo = _photo;
    // Pendant l'examen, « retour » rouvre le viseur au lieu de quitter
    // l'outil et de perdre la photo.
    return PopScope(
      canPop: photo == null,
      onPopInvokedWithResult: (sorti, _) {
        if (!sorti) _reprendre();
      },
      child: Scaffold(
        backgroundColor: context.couleurs.fond,
        appBar: barreOutil(
          context,
          titre: nom,
          aideReinitialiser: context.textes.reglagesDeDepart,
          onReinitialiser: () => setState(() => _remise++),
        ),
        body: SafeArea(
          top: false,
          child: photo == null ? _viseur() : _examen(photo),
        ),
      ),
    );
  }

  // ── Viseur ────────────────────────────────────────────────────────────

  Widget _viseur() {
    return ValueListenableBuilder<EtatPriseDeVue>(
      valueListenable: _service.etat,
      builder: (context, etat, _) {
        final message = messageEtatPriseDeVue(context.textes, etat);
        if (message != null) return _messageEtat(message, etat);
        final service = _service;
        final controleur = service is PriseDeVueCamera
            ? service.controleur
            : null;
        final pret = etat == EtatPriseDeVue.prete;
        return _avecCommandes(
          image: !pret
              ? const Center(child: CircularProgressIndicator())
              : Center(
                  child: controleur == null
                      ? const SizedBox.expand()
                      : CameraPreview(
                          controleur,
                          child: _grille ? const GrilleComposition() : null,
                        ),
                ),
          commandes: [
            // Place gardée : le déclencheur ne bouge pas quand le message
            // paraît ; TalkBack l'annonce.
            Visibility(
              visible: _priseEnCours,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: Semantics(
                container: true,
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: espace8),
                  child: Text(
                    context.textes.pdvNeBougezPas,
                    textAlign: TextAlign.center,
                    style: context.styles.corps,
                  ),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox.square(dimension: zoneTactileMin),
                const SizedBox(width: espace24),
                _Declencheur(
                  actif: pret && !_priseEnCours,
                  onPrendre: _prendre,
                ),
                const SizedBox(width: espace24),
                IconButton(
                  icon: Icon(_grille ? Icons.grid_on : Icons.grid_off),
                  isSelected: _grille,
                  tooltip: _grille
                      ? context.textes.pdvMasquerGrille
                      : context.textes.pdvAfficherGrille,
                  onPressed: () => setState(() => _grille = !_grille),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _messageEtat(String message, EtatPriseDeVue etat) {
    final c = context.couleurs;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(espace24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.no_photography_outlined,
              size: 48,
              color: c.texteSecondaire,
            ),
            const SizedBox(height: espace16),
            Semantics(
              liveRegion: true,
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: context.styles.corps,
              ),
            ),
            if (etat != EtatPriseDeVue.aucuneCamera) ...[
              const SizedBox(height: espace24),
              OutlinedButton(
                onPressed: () {
                  _service.fermer();
                  _changer();
                },
                child: Text(context.textes.reessayer),
              ),
            ],
            const LienSignalement(),
          ],
        ),
      ),
    );
  }

  // ── Photo prise ───────────────────────────────────────────────────────

  Widget _examen(PhotoPrise photo) {
    final reel = photo.reglages;
    if (reel != null) {
      return ExamenPhoto(
        photo: photo,
        reel: reel,
        depart: departSouhaite(
          reel,
          ouverture: widget.ouverture,
          vitesse: widget.vitesse,
          ecartEnTiers: widget.ecartEnTiers,
          filtreNd: widget.filtreNd,
        ),
        origine: widget.origine,
        remise: _remise,
        onReprendre: _reprendre,
        atelier: widget.atelier?.call(photo),
      );
    }
    // Sans réglages réels, pas de simulation : la photo seule.
    return _avecCommandes(
      image: Center(
        child: Image.memory(
          photo.jpeg,
          fit: BoxFit.contain,
          cacheWidth: AtelierSimulation.coteApercu,
        ),
      ),
      commandes: [
        Text(
          context.textes.pdvReglagesInconnus,
          textAlign: TextAlign.center,
          style: context.styles.corps.copyWith(
            color: context.couleurs.texteSecondaire,
          ),
        ),
        const SizedBox(height: espace12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: espace8,
          runSpacing: espace8,
          children: [
            FilledButton.icon(
              onPressed: () => _enregistrerPhoto(photo.jpeg),
              icon: const Icon(Icons.save_alt),
              label: Text(context.textes.enregistrer),
            ),
            OutlinedButton.icon(
              onPressed: () => _partagerPhoto(photo.jpeg),
              icon: const Icon(Icons.share_outlined),
              label: Text(context.textes.partager),
            ),
            OutlinedButton.icon(
              onPressed: _reprendre,
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(context.textes.pdvReprendrePhoto),
            ),
          ],
        ),
      ],
    );
  }

  // Image en haut et commandes en bas ; en paysage, commandes à droite.
  Widget _avecCommandes({
    required Widget image,
    required List<Widget> commandes,
  }) {
    final paysage = MediaQuery.orientationOf(context) == Orientation.landscape;
    final panneau = Padding(
      padding: const EdgeInsets.all(espace16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: commandes,
      ),
    );
    return Flex(
      direction: paysage ? Axis.horizontal : Axis.vertical,
      children: [
        Expanded(
          child: ColoredBox(color: Colors.black, child: image),
        ),
        paysage
            ? SizedBox(width: 256, child: SingleChildScrollView(child: panneau))
            : panneau,
      ],
    );
  }
}

/// Déclencheur rond ; désactivé (et annoncé comme tel) tant que
/// l'appareil n'est pas prêt.
class _Declencheur extends StatelessWidget {
  const _Declencheur({required this.actif, required this.onPrendre});

  final bool actif;
  final VoidCallback onPrendre;

  @override
  Widget build(BuildContext context) {
    final c = context.couleurs;
    return Semantics(
      button: true,
      enabled: actif,
      label: context.textes.pdvPrendrePhoto,
      child: InkResponse(
        onTap: actif ? onPrendre : null,
        radius: 40,
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: c.textePrincipal, width: 4),
          ),
          padding: const EdgeInsets.all(5),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: actif
                  ? c.textePrincipal
                  : c.textePrincipal.withValues(alpha: 0.3),
            ),
          ),
        ),
      ),
    );
  }
}
