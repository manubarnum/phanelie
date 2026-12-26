import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/lien_outil.dart';
import '../../calcul/collimateurs.dart';
import '../../calcul/identifiants.dart';
import '../../calcul/mesure_lumiere.dart';
import '../../calcul/prereglage.dart';
import '../../commun/avant_apres.dart';
import '../../commun/barre_outil.dart';
import '../../commun/blocs_outil.dart';
import '../../commun/curseur_gradue.dart';
import '../../commun/disposition_outil.dart';
import '../../commun/jauge_il.dart';
import '../../commun/message_reessayer.dart';
import '../../commun/onglets_modes.dart';
import '../../commun/photo_illustration.dart';
import '../../commun/plateforme.dart';
import '../../commun/precharger_images.dart';
import '../../commun/viseur_collimateurs.dart';
import '../../commun/vue_histogramme.dart';
import '../../langues/langues.dart';
import '../../langues/textes_calcul.dart';
import '../../theme/theme.dart';
import '../exposition/textes_exposition.dart' show ecartIL;
import 'photo_mesure.dart';
import 'scenes_mesure.dart';
import 'textes_mesure_lumiere.dart';
import 'zone_mesuree.dart';

/// Outil 12 : comment l'appareil mesure la lumière. Deux modes : Découverte
/// (choisir où mesurer, mémoriser l'exposition, corriger) et Défi (trouver la
/// correction de trois photos).
class EcranMesureLumiere extends StatefulWidget {
  const EcranMesureLumiere({
    super.key,
    this.prereglage,
    this.lirePhoto,
    this.web = surLeWeb,
  });

  /// Mode d'ouverture et première photo du Défi : `modeMesureLumiere` et
  /// `sceneMesure`.
  final Prereglage? prereglage;

  /// Lecture de la photo de la Découverte (remplacée dans les tests) ;
  /// [chargerPhotoMesure] par défaut.
  final Future<PixelsPhoto> Function()? lirePhoto;

  /// Version web : pas de lien vers la Prise de vue.
  final bool web;

  @override
  State<EcranMesureLumiere> createState() => _EcranMesureLumiereState();
}

class _EcranMesureLumiereState extends State<EcranMesureLumiere> {
  /// Correction la plus forte, en tiers d'IL.
  static const int _correctionMax = demiEtendueJaugeTiers;

  static const double _rapport = 3 / 2;

  late ModeMesureLumiere _mode =
      widget.prereglage?.modeMesureLumiere ?? ModeMesureLumiere.decouverte;

  // ── Découverte ──

  /// `null` pendant la lecture.
  PhotoMesuree? _photo;
  bool _illisible = false;

  ModeMesure _mesure = ModeMesure.evaluative;
  PlaceSpot _place = PlaceSpot.centre;
  int _collimateur = sceneStatue.collimateurDepart;
  int _correction = 0;

  /// Vrai pendant la visée : le cadre est déplacé, la statue est au centre.
  bool _vise = false;

  /// Écart mémorisé sur la statue, en tiers d'IL ; `null` : aucun.
  int? _memorisee;

  // ── Défi ──

  /// Place dans [defisMesure].
  late int _defi = max(
    0,
    defisMesure.indexWhere((d) => d.scene.id == widget.prereglage?.sceneMesure),
  );

  /// Correction du curseur, pas encore validée.
  int _essai = 0;

  /// Dernière correction validée ; `null` : la photo sans correction.
  int? _validee;

  /// Vrai si [_validee] vient de « Voir la réponse ».
  bool _montre = false;

  /// Vrai une fois la correction trouvée : on peut encore essayer, ou
  /// continuer.
  bool _trouve = false;

  /// Photos du Défi en mémoire.
  final _lues = <DefiMesure>{};

  /// Vrai si la photo du Défi affichée n'a pas pu être lue.
  bool _defiIllisible = false;

  @override
  void initState() {
    super.initState();
    _lirePhoto();
  }

  void _lirePhoto() {
    (widget.lirePhoto ?? chargerPhotoMesure)().then(
      (pixels) {
        if (mounted) setState(() => _photo = PhotoMesuree(pixels));
      },
      onError: (Object _) {
        if (mounted) setState(() => _illisible = true);
      },
    );
  }

  void _reessayer() {
    setState(() => _illisible = false);
    _lirePhoto();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_mode == ModeMesureLumiere.defi) _lireDefis();
  }

  void _changerMode(ModeMesureLumiere mode) {
    setState(() => _mode = mode);
    if (mode == ModeMesureLumiere.defi) _lireDefis();
  }

  void _reinitialiser() {
    switch (_mode) {
      case ModeMesureLumiere.decouverte:
        setState(() {
          _mesure = ModeMesure.evaluative;
          _place = PlaceSpot.centre;
          _collimateur = sceneStatue.collimateurDepart;
          _correction = 0;
          _oublier();
        });
      case ModeMesureLumiere.defi:
        _montrerDefi(0);
    }
  }

  /// Oublie l'exposition mémorisée et revient au cadrage.
  void _oublier() {
    _memorisee = null;
    _vise = false;
  }

  CadreMesure _cadre(PhotoMesuree photo) => _vise ? photo.visee : photo.cadrage;

  /// Écart choisi par l'appareil, sans mémoire ni correction.
  int _ecartMesure(PhotoMesuree photo) =>
      _cadre(photo).ecart(_mesure, _collimateur, _place);

  int _ecart(PhotoMesuree photo) => ecartApplique(
    _ecartMesure(photo),
    memorisee: _memorisee,
    correction: _correction,
  );

  void _montrerDefi(int defi) {
    setState(() {
      _defi = defi;
      _essai = 0;
      _validee = null;
      _montre = false;
      _trouve = false;
      _defiIllisible = false;
    });
    _lireDefis();
  }

  void _valider(int correction, {bool montre = false}) => setState(() {
    _essai = correction;
    _validee = correction;
    _montre = montre;
    if (defisMesure[_defi].scene.accepte(correction)) _trouve = true;
  });

  /// Lit la photo affichée, puis d'avance la suivante.
  Future<void> _lireDefis() async {
    for (final defi in defisMesure.skip(_defi).take(2)) {
      if (_lues.contains(defi)) continue;
      final lue = await prechargerImages(context, [defi.photo.chemin]);
      if (!mounted) return;
      setState(() {
        if (lue) {
          _lues.add(defi);
        } else if (defi == defisMesure[_defi]) {
          _defiIllisible = true;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    return Scaffold(
      backgroundColor: context.couleurs.fond,
      appBar: barreOutil(
        context,
        titre: nomOutil(context.textes, OutilId.mesureLumiere),
        aideReinitialiser: context.textes.reglagesDeDepart,
        onReinitialiser: _reinitialiser,
      ),
      body: SafeArea(
        top: false,
        child: DispositionOutil(
          page: (_mode, _defi),
          fixe: switch (_mode) {
            ModeMesureLumiere.decouverte => _image(
              photoStatue,
              photo == null ? null : _viseur(photo),
              illisible: _illisible,
              onReessayer: _reessayer,
            ),
            ModeMesureLumiere.defi => _image(
              defisMesure[_defi].photo,
              _lues.contains(defisMesure[_defi]) ? _photoDefi() : null,
              illisible: _defiIllisible,
              onReessayer: () => _montrerDefi(_defi),
            ),
          },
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
                modes: ModeMesureLumiere.values,
                nom: (v) => nomModeOutil(context.textes, v),
                choisi: _mode,
                onChoix: _changerMode,
              ),
            ),
            if (_mode == ModeMesureLumiere.decouverte) ...[
              TexteOutil(context.textes.mesIntroMiCourse),
              TexteOutil(context.textes.mesIntro),
            ],
          ],
          // Le résultat vite atteint : visible à côté de l'image en paysage.
          droite: switch (_mode) {
            ModeMesureLumiere.decouverte =>
              photo == null ? const [] : _reglages(photo),
            ModeMesureLumiere.defi => _jeuDefi(),
          },
        ),
      ),
    );
  }

  /// [vue] de [photo], et son crédit, qui reste dessous. L'image rétrécit si
  /// la hauteur manque. [vue] absente : pas encore lue, ou illisible.
  Widget _image(
    PhotoIllustration photo,
    Widget? vue, {
    required bool illisible,
    required VoidCallback onReessayer,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: espace16),
    child: Center(
      heightFactor: 1,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: hauteurImageSousOnglets(context),
              ),
              child:
                  vue ??
                  AspectRatio(
                    aspectRatio: _rapport,
                    child: illisible
                        ? MessageReessayer(
                            message: context.textes.photoIllisible,
                            onReessayer: onReessayer,
                          )
                        : const Center(child: CircularProgressIndicator()),
                  ),
            ),
          ),
          const SizedBox(height: espace4),
          Text(photo.credit(context.textes), style: context.styles.legende),
        ],
      ),
    ),
  );

  Widget _curseurCorrection(int correction, ValueChanged<int> onCorrection) =>
      CurseurGradue(
        nom: context.textes.mesCorrection,
        valeur: ecartIL(context.textes, correction),
        index: correction + _correctionMax,
        indexMax: 2 * _correctionMax,
        aideMoins: context.textes.assombrir,
        aidePlus: context.textes.eclaircir,
        onMoins: correction > -_correctionMax
            ? () => onCorrection(correction - 1)
            : null,
        onPlus: correction < _correctionMax
            ? () => onCorrection(correction + 1)
            : null,
        onIndex: (i) => onCorrection(i - _correctionMax),
      );

  // ── Découverte ──

  Widget _viseur(PhotoMesuree photo) {
    final points = _cadre(photo).points;
    return ViseurCollimateurs(
      rapport: _rapport,
      allumes: {_collimateur},
      collimateur: _collimateur,
      libelle: photoStatue.description(context.textes),
      valeur: valeurViseur(context.textes, _collimateur, points[_collimateur]),
      valeurPour: (i) => valeurViseur(context.textes, i, points[i]),
      onCollimateur: (i) => setState(() => _collimateur = i),
      child: Stack(
        fit: StackFit.expand,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: _vise ? 1 : 0),
            duration: context.dureeAnimation(const Duration(milliseconds: 400)),
            curve: Curves.easeInOut,
            builder: (context, avance, _) => PhotoExposee(
              photoStatue,
              ecart: _ecart(photo),
              cadre: _entre(photo.cadrage.cadre, photo.visee.cadre, avance),
            ),
          ),
          CustomPaint(
            painter: PeintreZoneMesuree(
              mode: _mesure,
              collimateur: _collimateur,
              place: _place,
            ),
          ),
        ],
      ),
    );
  }

  /// Cadre entre [a] et [b], de même taille.
  static Rectangle<double> _entre(
    Rectangle<double> a,
    Rectangle<double> b,
    double avance,
  ) => Rectangle(
    a.left + (b.left - a.left) * avance,
    a.top + (b.top - a.top) * avance,
    a.width,
    a.height,
  );

  List<Widget> _reglages(PhotoMesuree photo) {
    final ecart = _ecart(photo);
    final cadre = _cadre(photo);
    final rendu = cadre.rendu(ecart);
    final statue = photo.etatStatue(ecart);
    final memorisee = _memorisee != null;
    final spotAuCentre =
        _mesure == ModeMesure.spot && _place == PlaceSpot.centre;
    return [
      ChoixPastilles(
        titre: context.textes.mesTitreMesure,
        valeurs: ModeMesure.values,
        nom: (v) => nomMesure(context.textes, v),
        choisie: _mesure,
        onChoix: (mode) => setState(() {
          _mesure = mode;
          _oublier();
        }),
      ),
      if (_mesure == ModeMesure.spot)
        ChoixPastilles(
          titre: context.textes.mesTitrePlace,
          valeurs: PlaceSpot.values,
          nom: (v) => nomPlace(context.textes, v),
          choisie: _place,
          onChoix: (place) => setState(() {
            _place = place;
            _oublier();
          }),
        ),
      CarteResultat(
        messageMesure(
          context.textes,
          mode: _mesure,
          cercle:
              cadre.cercles[_place == PlaceSpot.centre
                  ? collimateurCentral
                  : _collimateur],
          memorisee: memorisee,
          correction: _correction,
          statue: statue,
          neige: photo.etatNeige(ecart),
          brulee: rendu.brulee,
        ),
        reussi: statue == EtatSujet.correct,
        aide: aideMesure(
          context.textes,
          point: cadre.points[_collimateur],
          vise: _vise,
          memorisee: memorisee,
        ),
      ),
      LegendeOutil(legendeMesure(context.textes, _mesure)),
      if (spotAuCentre) ...[
        LegendeOutil(context.textes.mesConsigneMemoriser),
        _boutonsMemoire(photo),
      ],
      const SizedBox(height: espace8),
      _curseurCorrection(
        _correction,
        (correction) => setState(() => _correction = correction),
      ),
      const SizedBox(height: espace8),
      JaugeIL(
        ecartTiers: _correction,
        libelle: libelleCorrection(context.textes, _correction),
      ),
      TexteOutil(
        effetEnAv(context.textes, vitesseEnAv(ecart, photo.ecartDepart)),
      ),
      Padding(padding: margesBloc, child: VueHistogramme(rendu.histogramme)),
      TexteOutil(libelleParts(context.textes, rendu.brulee, rendu.bouchee)),
      LegendeOutil(context.textes.mesLegendeParts),
      ...blocsASavoir(context, aSavoirDecouverte(context.textes)),
      ...blocsVoirAussi(
        context,
        voirAussiMesure(context.textes),
        web: widget.web,
      ),
    ];
  }

  /// Les trois gestes, dans l'ordre ; seuls ceux qui ont un sens sont actifs.
  Widget _boutonsMemoire(PhotoMesuree photo) => Padding(
    padding: margesBloc,
    child: Wrap(
      spacing: espace8,
      runSpacing: espace8,
      children: [
        OutlinedButton(
          onPressed: _vise
              ? null
              : () => setState(() {
                  _memorisee = null;
                  _vise = true;
                }),
          child: Text(context.textes.mesViser),
        ),
        OutlinedButton(
          onPressed: _vise && _memorisee == null
              ? () => setState(() => _memorisee = _ecartMesure(photo))
              : null,
          child: Text(context.textes.mesMemoriser),
        ),
        OutlinedButton(
          onPressed: _vise ? () => setState(() => _vise = false) : null,
          child: Text(context.textes.mesRevenir),
        ),
      ],
    ),
  );

  // ── Défi ──

  /// La photo sans correction ; une fois une correction validée, les deux de
  /// part et d'autre du trait.
  Widget _photoDefi() {
    final DefiMesure(:scene, :photo) = defisMesure[_defi];
    final validee = _validee;
    final sans = PhotoExposee(photo, ecart: scene.ecart(0));
    if (validee == null) {
      return Semantics(
        container: true,
        image: true,
        label: descriptionSansCorrection(
          context.textes,
          photo.description(context.textes),
        ),
        child: AspectRatio(
          aspectRatio: _rapport,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(rayonCarte),
            child: sans,
          ),
        ),
      );
    }
    return AvantApres(
      etiquetteAvant: context.textes.sansCorrection,
      etiquetteApres: context.textes.mesCorrigee,
      description: photo.description(context.textes),
      avant: sans,
      apres: PhotoExposee(photo, ecart: scene.ecart(validee)),
    );
  }

  /// Le retour prend la place de la consigne : le curseur ne bouge pas entre
  /// deux essais, et le retour se voit à côté de l'image en paysage.
  List<Widget> _jeuDefi() {
    final defi = defisMesure[_defi];
    final validee = _validee;
    final derniere = _defi == defisMesure.length - 1;
    return [
      LegendeOutil(numeroPhoto(context.textes, _defi, defisMesure.length)),
      if (validee == null)
        TexteOutil(defi.consigne(context.textes), annonce: true)
      else
        _retour(defi, validee),
      if (_trouve) ...[
        TexteOutil(defi.explication(context.textes)),
        _aDroite([
          FilledButton(
            onPressed: () => _montrerDefi(derniere ? 0 : _defi + 1),
            child: Text(
              derniere
                  ? context.textes.jeuPremierePhoto
                  : context.textes.photoSuivante,
            ),
          ),
        ]),
      ],
      const SizedBox(height: espace8),
      _curseurCorrection(
        _essai,
        (correction) => setState(() => _essai = correction),
      ),
      _aDroite([
        if (_trouve)
          OutlinedButton(
            onPressed: () => _valider(_essai),
            child: Text(context.textes.valider),
          )
        else ...[
          TextButton(
            onPressed: () => _valider(defi.scene.reponse, montre: true),
            child: Text(context.textes.voirReponse),
          ),
          FilledButton(
            onPressed: () => _valider(_essai),
            child: Text(context.textes.valider),
          ),
        ],
      ]),
      LegendeOutil(context.textes.mesLegendeDefi),
    ];
  }

  Widget _retour(DefiMesure defi, int validee) {
    final verdict = defi.scene.verdict(validee);
    return CarteResultat(
      retourDefi(
        context.textes,
        validee,
        verdict,
        defi.effets[verdict]!(context.textes),
        montre: _montre,
      ),
      reussi: verdict == VerdictCorrection.bonne,
    );
  }

  Widget _aDroite(List<Widget> boutons) => Padding(
    padding: margesBloc,
    child: Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Wrap(
        alignment: WrapAlignment.end,
        spacing: espace8,
        runSpacing: espace8,
        children: boutons,
      ),
    ),
  );
}
