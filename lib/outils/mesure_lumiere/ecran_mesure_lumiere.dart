import 'dart:math';

import 'package:flutter/material.dart';

import '../../calcul/collimateurs.dart';
import '../../calcul/identifiants.dart';
import '../../calcul/mesure_lumiere.dart';
import '../../commun/barre_outil.dart';
import '../../commun/blocs_outil.dart';
import '../../commun/curseur_gradue.dart';
import '../../commun/disposition_outil.dart';
import '../../commun/jauge_il.dart';
import '../../commun/message_reessayer.dart';
import '../../commun/photo_illustration.dart';
import '../../commun/viseur_collimateurs.dart';
import '../../commun/vue_histogramme.dart';
import '../../theme/theme.dart';
import '../exposition/textes_exposition.dart' show ecartIL;
import 'photo_mesure.dart';
import 'scenes_mesure.dart';
import 'textes_mesure_lumiere.dart';
import 'zone_mesuree.dart';

/// Outil 12 : comment l'appareil mesure la lumière. Choisir où mesurer,
/// mémoriser l'exposition, corriger, et voir ce que devient la photo.
class EcranMesureLumiere extends StatefulWidget {
  const EcranMesureLumiere({super.key, this.lirePhoto});

  /// Lecture de la photo (remplacée dans les tests) ; [chargerPhotoMesure] par
  /// défaut.
  final Future<PixelsPhoto> Function()? lirePhoto;

  @override
  State<EcranMesureLumiere> createState() => _EcranMesureLumiereState();
}

class _EcranMesureLumiereState extends State<EcranMesureLumiere> {
  /// Correction la plus forte, en tiers d'IL.
  static const int _correctionMax = demiEtendueJaugeTiers;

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

  void _reinitialiser() => setState(() {
    _mesure = ModeMesure.evaluative;
    _place = PlaceSpot.centre;
    _collimateur = sceneStatue.collimateurDepart;
    _correction = 0;
    _oublier();
  });

  /// Oublie l'exposition mémorisée et revient au cadrage.
  void _oublier() {
    _memorisee = null;
    _vise = false;
  }

  void _corriger(int correction) => setState(
    () => _correction = correction.clamp(-_correctionMax, _correctionMax),
  );

  CadreMesure _cadre(PhotoMesuree photo) => _vise ? photo.visee : photo.cadrage;

  /// Écart choisi par l'appareil, sans mémoire ni correction.
  int _ecartMesure(PhotoMesuree photo) =>
      _cadre(photo).ecart(_mesure, _collimateur, _place);

  int _ecart(PhotoMesuree photo) => ecartApplique(
    _ecartMesure(photo),
    memorisee: _memorisee,
    correction: _correction,
  );

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    return Scaffold(
      backgroundColor: context.couleurs.fond,
      appBar: barreOutil(
        context,
        titre: outils.firstWhere((o) => o.id == OutilId.mesureLumiere).nom,
        aideReinitialiser: 'Revenir aux réglages de départ',
        onReinitialiser: _reinitialiser,
      ),
      body: SafeArea(
        top: false,
        child: DispositionOutil(
          fixe: _image(photo),
          gauche: [TexteOutil(introDecouverte)],
          droite: photo == null ? const [] : _reglages(photo),
        ),
      ),
    );
  }

  /// La photo dans le viseur, et son crédit, qui reste dessous. L'image
  /// rétrécit si la hauteur manque.
  Widget _image(PhotoMesuree? photo) => Padding(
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
              child: photo == null
                  ? AspectRatio(
                      aspectRatio: _rapport,
                      child: _illisible
                          ? MessageReessayer(
                              message: messagePhotoIllisible,
                              onReessayer: _reessayer,
                            )
                          : const Center(child: CircularProgressIndicator()),
                    )
                  : _viseur(photo),
            ),
          ),
          const SizedBox(height: espace4),
          Text(photoStatue.credit, style: context.styles.legende),
        ],
      ),
    ),
  );

  static const double _rapport = 3 / 2;

  Widget _viseur(PhotoMesuree photo) {
    final points = _cadre(photo).points;
    return ViseurCollimateurs(
      rapport: _rapport,
      allumes: {_collimateur},
      collimateur: _collimateur,
      libelle: photoStatue.description,
      valeur: valeurViseur(_collimateur, points[_collimateur]),
      valeurPour: (i) => valeurViseur(i, points[i]),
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

  // Le résultat vite atteint : visible à côté de l'image en paysage.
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
        titre: titreMesure,
        valeurs: ModeMesure.values,
        nom: nomMesure,
        choisie: _mesure,
        onChoix: (mode) => setState(() {
          _mesure = mode;
          _oublier();
        }),
      ),
      if (_mesure == ModeMesure.spot)
        ChoixPastilles(
          titre: titrePlace,
          valeurs: PlaceSpot.values,
          nom: nomPlace,
          choisie: _place,
          onChoix: (place) => setState(() {
            _place = place;
            _oublier();
          }),
        ),
      CarteResultat(
        messageMesure(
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
          point: cadre.points[_collimateur],
          vise: _vise,
          memorisee: memorisee,
        ),
      ),
      LegendeOutil(legendeMesure(_mesure)),
      if (spotAuCentre) ...[
        LegendeOutil(consigneMemoriser),
        _boutonsMemoire(photo),
      ],
      const SizedBox(height: espace8),
      CurseurGradue(
        nom: nomCorrection,
        valeur: ecartIL(_correction),
        index: _correction + _correctionMax,
        indexMax: 2 * _correctionMax,
        aideMoins: 'Assombrir',
        aidePlus: 'Éclaircir',
        onMoins: _correction > -_correctionMax
            ? () => _corriger(_correction - 1)
            : null,
        onPlus: _correction < _correctionMax
            ? () => _corriger(_correction + 1)
            : null,
        onIndex: (i) => _corriger(i - _correctionMax),
      ),
      const SizedBox(height: espace8),
      JaugeIL(ecartTiers: _correction, libelle: libelleCorrection(_correction)),
      TexteOutil(effetEnAv(vitesseEnAv(ecart, photo.ecartDepart))),
      Padding(padding: margesBloc, child: VueHistogramme(rendu.histogramme)),
      TexteOutil(libelleParts(rendu.brulee, rendu.bouchee)),
      LegendeOutil(legendeParts),
      ...blocsASavoir(aSavoirDecouverte),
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
          child: const Text(viser),
        ),
        OutlinedButton(
          onPressed: _vise && _memorisee == null
              ? () => setState(() => _memorisee = _ecartMesure(photo))
              : null,
          child: const Text(memoriser),
        ),
        OutlinedButton(
          onPressed: _vise ? () => setState(() => _vise = false) : null,
          child: const Text(revenir),
        ),
      ],
    ),
  );
}
