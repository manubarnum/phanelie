import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../calcul/compression_jpeg.dart';
import '../../calcul/identifiants.dart';
import '../../calcul/image_lineaire.dart';
import '../../calcul/raw.dart';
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
import 'images_compression_jpeg.dart';
import 'textes_compression_jpeg.dart';

/// Outil 13 : une photo trop sombre, éclaircie depuis le RAW et depuis de
/// vrais JPEG plus ou moins compressés.
class EcranCompressionJpeg extends StatefulWidget {
  const EcranCompressionJpeg({super.key, this.lireImages});

  /// Lecture des images (remplacée dans les tests) ;
  /// `chargerImagesCompression` par défaut.
  final Future<ImagesCompression> Function()? lireImages;

  @override
  State<EcranCompressionJpeg> createState() => _EcranCompressionJpegState();
}

class _EcranCompressionJpegState extends State<EcranCompressionJpeg> {
  int _correction = 0;
  NiveauCompression _niveau = NiveauCompression.moyenne;

  /// Change à chaque réinitialisation, pour remettre le trait au milieu.
  int _depart = 0;

  ImagesCompression? _images;
  bool _illisible = false;

  /// Vues affichées ; `null` pendant le chargement.
  ui.Image? _raw, _jpeg;

  /// Numéro de la dernière vue demandée : les précédentes sont jetées.
  int _demande = 0;

  @override
  void initState() {
    super.initState();
    _lireImages();
  }

  @override
  void dispose() {
    _raw?.dispose();
    _jpeg?.dispose();
    super.dispose();
  }

  void _lireImages() {
    (widget.lireImages ?? chargerImagesCompression)().then(
      (images) {
        if (!mounted) return;
        _images = images;
        _afficher();
      },
      onError: (Object _) {
        if (mounted) setState(() => _illisible = true);
      },
    );
  }

  void _reessayer() {
    setState(() => _illisible = false);
    _lireImages();
  }

  /// Calcule les deux vues. L'extrait est petit : pas besoin d'isolate.
  Future<void> _afficher() async {
    final images = _images;
    if (images == null) return;
    final demande = ++_demande;
    final (raw, jpeg) = await (
      _versImage(vueRaw(images.scene, _correction)),
      _versImage(vueJpeg(images.jpeg[_niveau]!, _correction)),
    ).wait;
    if (!mounted || demande != _demande) {
      raw.dispose();
      jpeg.dispose();
      return;
    }
    setState(() {
      _raw?.dispose();
      _jpeg?.dispose();
      _raw = raw;
      _jpeg = jpeg;
    });
  }

  static Future<ui.Image> _versImage(ImageLineaire vue) {
    final fini = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      versRgba8(appliquerGamma(vue)),
      vue.largeur,
      vue.hauteur,
      ui.PixelFormat.rgba8888,
      fini.complete,
    );
    return fini.future;
  }

  void _changer(VoidCallback modification) {
    setState(modification);
    _afficher();
  }

  void _reinitialiser() => _changer(() {
    _correction = 0;
    _niveau = NiveauCompression.moyenne;
    _depart++;
  });

  @override
  Widget build(BuildContext context) {
    final s = context.styles;
    return Scaffold(
      backgroundColor: context.couleurs.fond,
      appBar: barreOutil(
        context,
        titre: nomOutil(context.textes, OutilId.compressionJpeg),
        aideReinitialiser: context.textes.reglagesDeDepart,
        onReinitialiser: _reinitialiser,
      ),
      body: DispositionOutil(
        fixe: _vueImage(),
        gauche: [
          _texte(
            legendeCompression(context.textes, _correction),
            annonce: true,
            haut: espace8,
          ),
        ],
        droite: [
          _intertitre(context.textes.jpegTitreEclaircir),
          CurseurGradue(
            nom: context.textes.jpegEclaircirPhoto,
            valeur: ecartIL(context.textes, _correction),
            detail: detailCorrection(context.textes),
            index: _correction,
            indexMax: correctionMax,
            aideMoins: context.textes.assombrir,
            aidePlus: context.textes.eclaircir,
            onMoins: _correction > 0
                ? () => _changer(() => _correction--)
                : null,
            onPlus: _correction < correctionMax
                ? () => _changer(() => _correction++)
                : null,
            onIndex: (v) => _changer(() => _correction = v),
          ),
          _intertitre(context.textes.jpegTitreComparer),
          _texte(context.textes.jpegConsigneComparer),
          _intertitre(context.textes.jpegTitreCompression),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: espace16),
            child: Wrap(
              spacing: espace8,
              children: [
                for (final n in NiveauCompression.values)
                  ChoiceChip(
                    label: LibellePastille(nomNiveau(context.textes, n)),
                    selected: n == _niveau,
                    onSelected: (_) {
                      if (n != _niveau) _changer(() => _niveau = n);
                    },
                  ),
              ],
            ),
          ),
          _texte(
            resultatCompression(context.textes, _niveau, _correction),
            annonce: true,
            haut: espace8,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(espace16, espace8, espace16, 0),
            child: Text(
              context.textes.jpegPoids,
              style: s.legende.copyWith(
                color: context.couleurs.texteSecondaire,
              ),
            ),
          ),
          _intertitre(context.textes.jpegTitrePourquoi),
          Card(
            margin: const EdgeInsets.fromLTRB(
              espace16,
              espace8,
              espace16,
              espace8,
            ),
            child: Padding(
              padding: const EdgeInsets.all(espace16),
              child: Text(context.textes.jpegExplication, style: s.corps),
            ),
          ),
        ],
      ),
    );
  }

  /// RAW et JPEG de part et d'autre du trait, puis le crédit ; l'extrait
  /// rétrécit si la hauteur manque.
  Widget _vueImage() {
    final raw = _raw, jpeg = _jpeg;
    // Sans lissage : les carrés de la compression doivent rester nets.
    Widget vue(ui.Image image) => RawImage(
      image: image,
      fit: BoxFit.fill,
      filterQuality: FilterQuality.none,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: espace16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: Center(
              heightFactor: 1,
              child: raw == null || jpeg == null
                  ? AspectRatio(
                      aspectRatio: 1,
                      child: _illisible
                          ? MessageReessayer(
                              message: context.textes.photoIllisible,
                              onReessayer: _reessayer,
                            )
                          : const Center(child: CircularProgressIndicator()),
                    )
                  : AvantApres(
                      key: ValueKey(_depart),
                      rapport: 1,
                      etiquetteAvant: 'RAW',
                      etiquetteApres: 'JPEG',
                      description: context.textes.jpegDescription,
                      avant: vue(raw),
                      apres: vue(jpeg),
                    ),
            ),
          ),
          const SizedBox(height: espace4),
          Text(
            photoSourceCompression.credit(context.textes),
            style: context.styles.legende,
          ),
        ],
      ),
    );
  }

  /// [annonce] : TalkBack lit le texte quand il change.
  Widget _texte(String texte, {bool annonce = false, double haut = 0}) =>
      Padding(
        padding: EdgeInsets.fromLTRB(espace16, haut, espace16, 0),
        child: Semantics(
          liveRegion: annonce,
          child: Text(texte, style: context.styles.corps),
        ),
      );

  Widget _intertitre(String texte) => Padding(
    padding: const EdgeInsets.fromLTRB(espace16, espace12, espace16, espace8),
    child: Semantics(
      header: true,
      child: Text(
        texte,
        style: context.styles.corps.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
  );
}
