import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../app/lien_outil.dart';
import '../../calcul/exposition.dart';
import '../../calcul/prise_de_vue.dart';
import '../../commun/a_savoir.dart';
import '../../commun/blocs_outil.dart';
import '../../commun/curseur_gradue.dart';
import '../../commun/disposition_outil.dart';
import '../../commun/mots_entiers.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
import '../../natif/canal_galerie.dart';
import '../../theme/theme.dart';
import '../exposition/textes_exposition.dart';
import 'atelier_simulation.dart';
import 'partage.dart';
import 'service_prise_de_vue.dart';
import 'textes_prise_de_vue.dart';

/// Photo prise et simulation des réglages choisis : photo ou simulation
/// (appui long sur l'image : la photo), les trois réglages (au départ ceux
/// de la photo ou de l'outil d'origine), puis enregistrement ou partage.
class ExamenPhoto extends StatefulWidget {
  const ExamenPhoto({
    super.key,
    required this.photo,
    required this.reel,
    required this.depart,
    required this.onReprendre,
    this.origine,
    this.remise = 0,
    this.atelier,
  });

  final PhotoPrise photo;
  final ReglagesPhoto reel;

  /// Réglages de départ (ceux de la photo, ou repris d'un autre outil).
  final Exposition depart;
  final OrigineReglages? origine;
  final VoidCallback onReprendre;

  /// Change quand l'utilisateur demande les réglages de départ (flèche de
  /// la barre).
  final int remise;

  /// Atelier de rendu (remplacé dans les tests).
  final AtelierSimulation? atelier;

  @override
  State<ExamenPhoto> createState() => _ExamenPhotoState();
}

class _ExamenPhotoState extends State<ExamenPhoto> {
  late final AtelierSimulation _atelier =
      widget.atelier ??
      AtelierSimulation(jpeg: widget.photo.jpeg, rafale: widget.photo.rafale);
  late Exposition _choisie = widget.depart;
  Uint8List? _apercu;
  bool _avant = false;
  bool _appuiLong = false;
  bool _calcul = false;
  bool _aRefaire = false;
  bool _export = false;
  bool _erreurRendu = false;
  bool _cadreDifferent = false;
  EtatDetourage? _detourage;

  ParametresSimulation get _parametres => parametresSimulation(
    widget.reel,
    _choisie,
    dureeImageS: widget.photo.dureeImageS ?? dureeImageFluxS,
  );

  /// Effets réellement appliqués : sans sujet détouré (ou en pose longue
  /// sans le cadre de la photo), pas de flou ; sans rafale, une image.
  ParametresSimulation get _effets {
    final p = _parametres;
    final images = _atelier.imagesUtilisables(p);
    final detoure = _detourage == null || _detourage == EtatDetourage.sujet;
    return p.effetsAppliques(
      flou: detoure && !(images > 1 && _cadreDifferent),
      images: images,
    );
  }

  /// Vrai si l'écran montre la photo du téléphone : « Photo » choisi, ou
  /// aucun effet à simuler. Elle s'enregistre et se partage telle quelle.
  bool get _photoChoisie => _avant || _effets.neutre;

  @override
  void initState() {
    super.initState();
    _atelier.detourage().then(
      (d) {
        if (mounted) setState(() => _detourage = d.etat);
      },
      // Photo illisible, module absent… : pas de flou, et l'écran le dit
      // au lieu de rester sur « Détourage du sujet… ».
      onError: (Object e) {
        debugPrint('Détourage : $e');
        if (mounted) setState(() => _detourage = etatApresErreurDetourage(e));
      },
    );
    _atelier.cadreRafaleDifferent().then((d) {
      if (mounted) setState(() => _cadreDifferent = d);
    }, onError: (Object _) {});
    _rendre();
  }

  @override
  void didUpdateWidget(ExamenPhoto ancien) {
    super.didUpdateWidget(ancien);
    if (widget.remise != ancien.remise) _changer(widget.depart);
  }

  // Un seul calcul à la fois ; un réglage changé pendant le calcul en
  // relance un, avec les derniers réglages.
  Future<void> _rendre() async {
    if (_calcul) {
      _aRefaire = true;
      return;
    }
    setState(() => _calcul = true);
    do {
      _aRefaire = false;
      try {
        final image = await _atelier.apercu(_parametres);
        if (!mounted) return;
        setState(() {
          _apercu = image;
          _erreurRendu = false;
        });
      } catch (e) {
        debugPrint('Simulation : $e');
        if (mounted) setState(() => _erreurRendu = true);
      }
    } while (_aRefaire && mounted);
    if (mounted) setState(() => _calcul = false);
  }

  void _changer(Exposition e) {
    if (e == _choisie) return;
    setState(() => _choisie = e);
    _rendre();
  }

  Future<Uint8List?> _pleineDefinition({required bool photo}) async {
    // La photo du téléphone, telle quelle : pleine qualité et données EXIF.
    if (photo) return widget.photo.jpeg;
    setState(() => _export = true);
    try {
      return await _atelier.pleineDefinition(_parametres);
    } catch (e) {
      debugPrint('Simulation, pleine définition : $e');
      return null;
    } finally {
      if (mounted) setState(() => _export = false);
    }
  }

  String _legende({required bool photo}) => photo
      ? legendePartage(context.textes, widget.reel.versExposition())
      : legendePhoto(context.textes, widget.reel, _choisie, effets: _effets);

  String _nomFichier({required bool photo}) => photo
      ? nomFichierPhoto(DateTime.now())
      : nomFichierSimulation(DateTime.now());

  void _message(ScaffoldMessengerState messager, String texte) =>
      messager.showSnackBar(SnackBar(content: MotsEntiers(child: Text(texte))));

  Future<void> _enregistrer() async {
    final textes = context.textes;
    final messager = ScaffoldMessenger.of(context);
    final photo = _photoChoisie;
    final nom = _nomFichier(photo: photo);
    final jpeg = await _pleineDefinition(photo: photo);
    final resultat = jpeg == null
        ? ResultatEnregistrement.echec
        : await enregistrerDansGalerie(jpeg, nom);
    _message(messager, messageEnregistrement(textes, resultat, photo: photo));
  }

  Future<void> _partager() async {
    final textes = context.textes;
    final messager = ScaffoldMessenger.of(context);
    final photo = _photoChoisie;
    final nom = _nomFichier(photo: photo);
    final legende = _legende(photo: photo);
    final jpeg = await _pleineDefinition(photo: photo);
    try {
      if (jpeg == null) throw StateError('Simulation impossible');
      await partagerImage(jpeg, nom, legende: legende);
    } catch (e) {
      debugPrint('Partage de la simulation : $e');
      _message(messager, textes.pdvPartageEchec);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _parametres;
    final images = _atelier.imagesUtilisables(p);
    final remarques = [
      ...remarquesSimulation(
        context.textes,
        p,
        reel: widget.reel,
        choisie: _choisie,
        images: images,
        detourage: _detourage,
      ),
      if (_cadreDifferent &&
          images > 1 &&
          p.rayonFlou > 0 &&
          _detourage == EtatDetourage.sujet)
        context.textes.pdvRemarqueCadre,
    ];
    final c = context.couleurs;
    final s = context.styles;
    return DispositionOutil(
      // La photo reste en haut pendant le réglage des curseurs.
      fixe: _image(),
      gauche: [_choixAvantApres()],
      droite: [
        for (final r in Reglage.values) _curseur(r),
        if (widget.origine case final origine?)
          _ligne(texteOrigine(context.textes, origine)),
        if (_choisie.filtreNd > 0)
          _ligne(texteFiltreNd(context.textes, _choisie.filtreNd)),
        Padding(
          padding: const EdgeInsets.fromLTRB(espace16, espace8, espace16, 0),
          child: Semantics(
            liveRegion: true,
            child: Text(
              libelleEcartPhoto(context.textes, p.ecartEnTiers),
              textAlign: TextAlign.center,
              style: s.sousTitre.copyWith(color: c.textePrincipal),
            ),
          ),
        ),
        for (final r in remarques) _ligne(r),
        const SizedBox(height: espace8),
        if (_export)
          Semantics(
            container: true,
            liveRegion: true,
            child: _ligne(context.textes.pdvCalculImage),
          ),
        _boutons(),
        TexteOutil(context.textes.pdvRawOuJpeg),
        Padding(
          // Le bouton a sa propre marge : l'icône s'aligne sur le texte.
          padding: const EdgeInsets.symmetric(horizontal: espace4),
          child: LienOutil(
            lienRawOuJpeg(context.textes).outil,
            texte: texteVoirAussi(
              context.textes,
              lienRawOuJpeg(context.textes),
            ),
            prereglage: lienRawOuJpeg(context.textes).prereglage,
          ),
        ),
      ],
    );
  }

  Widget _image() {
    final c = context.couleurs;
    final photo = _photoChoisie || _appuiLong || _apercu == null;
    final octets = photo ? widget.photo.jpeg : _apercu!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: espace16),
      // Zone de hauteur fixe : la page ne saute pas quand l'image arrive.
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.45,
        child: Semantics(
          image: true,
          label: photo
              ? context.textes.pdvPhotoLue
              : context.textes.pdvSimulationLue,
          hint: context.textes.pdvAppuiLong,
          child: GestureDetector(
            onLongPressStart: (_) => setState(() => _appuiLong = true),
            onLongPressEnd: (_) => setState(() => _appuiLong = false),
            onLongPressCancel: () => setState(() => _appuiLong = false),
            child: Stack(
              alignment: Alignment.center,
              fit: StackFit.expand,
              children: [
                Image.memory(
                  octets,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  cacheWidth: AtelierSimulation.coteApercu,
                  excludeFromSemantics: true,
                ),
                Positioned(
                  left: espace8,
                  top: espace8,
                  child: _Badge(
                    photo
                        ? context.textes.pdvPhotoBadge
                        : context.textes.pdvSimulationBadge,
                  ),
                ),
                if (_calcul && !photo)
                  const Positioned(
                    right: espace12,
                    top: espace12,
                    child: SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                  ),
                if (_erreurRendu)
                  Positioned(
                    left: espace8,
                    right: espace8,
                    bottom: espace8,
                    child: Container(
                      padding: const EdgeInsets.all(espace8),
                      color: c.surface,
                      child: Text(
                        context.textes.pdvSimulationEchec,
                        textAlign: TextAlign.center,
                        style: context.styles.corps,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _choixAvantApres() {
    final c = context.couleurs;
    return Padding(
      padding: const EdgeInsets.fromLTRB(espace16, espace12, espace16, espace4),
      child: Column(
        children: [
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(
                value: true,
                label: LibellePastille(context.textes.pdvPhoto),
              ),
              ButtonSegment(
                value: false,
                label: LibellePastille(context.textes.pdvSimulation),
              ),
            ],
            selected: {_avant},
            onSelectionChanged: (choix) => setState(() => _avant = choix.first),
          ),
          const SizedBox(height: espace8),
          Text(
            context.textes.pdvPhotoPriseA(
              reglages: libelleReglagesPhoto(context.textes, widget.reel),
            ),
            textAlign: TextAlign.center,
            style: context.styles.legende.copyWith(color: c.texteSecondaire),
          ),
        ],
      ),
    );
  }

  // Curseur orienté selon la lumière, comme l'outil Exposition : vers la
  // droite = plus de lumière (ouverture inversée). Pas d'un tiers d'IL.
  Widget _curseur(Reglage r) {
    final index = _choisie.indexDe(r);
    final dernier = r.indexMax;
    int versIndex(int position) =>
        r.sensLumiere > 0 ? position : dernier - position;
    final position = versIndex(index);
    final nom = nomReglage(context.textes, r);
    return CurseurGradue(
      nom: nom,
      valeur: libelleReglage(context.textes, r, index),
      index: position,
      indexMax: dernier,
      aideMoins: context.textes.moinsDeLumiereReglage(reglage: nom),
      aidePlus: context.textes.plusDeLumiereReglage(reglage: nom),
      onMoins: position > 0
          ? () => _changer(_choisie.avecIndex(r, versIndex(position - 1)))
          : null,
      onPlus: position < dernier
          ? () => _changer(_choisie.avecIndex(r, versIndex(position + 1)))
          : null,
      onIndex: (p) => _changer(_choisie.avecIndex(r, versIndex(p))),
    );
  }

  Widget _ligne(String texte) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(espace16, espace8, espace16, 0),
      child: Text(
        texte,
        textAlign: TextAlign.center,
        style: context.styles.corps.copyWith(
          color: context.couleurs.texteSecondaire,
        ),
      ),
    );
  }

  Widget _boutons() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: espace16,
        vertical: espace8,
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: espace8,
        runSpacing: espace8,
        children: [
          FilledButton.icon(
            onPressed: _export ? null : _enregistrer,
            icon: _export
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_alt),
            label: Text(context.textes.enregistrer),
          ),
          OutlinedButton.icon(
            onPressed: _export ? null : _partager,
            icon: const Icon(Icons.share_outlined),
            label: Text(context.textes.partager),
          ),
          OutlinedButton.icon(
            onPressed: widget.onReprendre,
            icon: const Icon(Icons.photo_camera_outlined),
            label: Text(context.textes.pdvReprendre),
          ),
        ],
      ),
    );
  }
}

/// Marque « PHOTO » ou « SIMULATION » sur l'image.
class _Badge extends StatelessWidget {
  const _Badge(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: espace8, vertical: 3),
        child: Text(
          texte,
          style: context.styles.legende.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.6,
          ),
        ),
      ),
    );
  }
}
