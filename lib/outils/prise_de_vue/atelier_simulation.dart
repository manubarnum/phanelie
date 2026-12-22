import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import '../../calcul/prise_de_vue.dart';
import '../../calcul/traitement_image.dart';
import 'detourage.dart';
import 'simulation_image.dart';

/// Détoure le sujet d'une image (ML Kit par défaut, remplacé dans les
/// tests).
typedef Detoureur = Future<Detourage> Function(ImageRgb image);

/// Rendu des simulations d'une photo prise : aperçu rapide à l'écran,
/// pleine définition pour l'enregistrer ou la partager. Les calculs se font
/// dans un isolate ; la photo réduite et les moyennes de rafale déjà
/// calculées sont gardées pour que changer un réglage reste rapide.
class AtelierSimulation {
  /// Crée l'atelier d'une photo.
  AtelierSimulation({
    required this.jpeg,
    required this.rafale,
    this._detourer = Detourage.detourer,
  });

  /// JPEG du téléphone.
  final Uint8List jpeg;

  /// Images du viseur prises juste avant la photo (vide si le téléphone ne
  /// les fournit pas).
  final List<ImageFlux> rafale;

  final Detoureur _detourer;

  /// Plus grand côté de l'aperçu, en pixels.
  static const int coteApercu = 1280;

  /// Plus grand côté de la simulation enregistrée ou partagée : assez pour
  /// un tirage A4 et pour le partage, et un calcul plus court (décision 17
  /// du 22/12/2026). La photo d'origine garde sa pleine définition.
  static const int coteExport = 3000;

  ImageRgb? _photoApercu;
  int? _rotation;
  final Map<int, ImageRgb> _moyennes = {};
  Future<Detourage>? _detourage;

  /// Nombre d'images réellement utilisables pour [p] : au moins 1, la
  /// photo elle-même, même sans rafale.
  int imagesUtilisables(ParametresSimulation p) =>
      math.min(p.images, math.max(1, rafale.length));

  /// Détourage du sujet, fait une seule fois (sur la photo réduite).
  Future<Detourage> detourage() =>
      _detourage ??= _photoReduite().then(_detourer);

  /// Vrai si la rafale, une fois tournée, n'a pas le cadre de la photo :
  /// le masque du sujet ne s'y applique pas (E12). Faux sans rafale.
  Future<bool> cadreRafaleDifferent() async {
    if (rafale.isEmpty) return false;
    final rotation = await _rotationFlux();
    final f = rafale.first;
    final quart = rotation % 180 != 0;
    final photo = await _photoReduite();
    return !memeCadre(
      quart ? f.hauteur : f.largeur,
      quart ? f.largeur : f.hauteur,
      photo.largeur,
      photo.hauteur,
    );
  }

  // Masque à appliquer : seulement s'il y a du flou à simuler, et, en pose
  // longue, si la rafale a le cadre de la photo (E12).
  Future<MasqueSujet?> _masque(ParametresSimulation p, int images) async {
    if (p.rayonFlou <= 0) return null;
    if (images > 1 && await cadreRafaleDifferent()) return null;
    return (await detourage()).masque;
  }

  /// Aperçu de la simulation, en BMP (rapide à produire et à afficher).
  Future<Uint8List> apercu(ParametresSimulation p) async {
    final base = await _baseFloueApercu(p);
    final gain = p.gain, grain = p.grain;
    return Isolate.run(
      () => rendreSimulation(base, gain: gain, grain: grain, jpeg: false),
    );
  }

  // Dernière base floutée de l'aperçu : changer l'exposition ou l'ISO ne
  // refait pas le flou.
  (int, double, ImageRgb)? _derniereFloue;

  Future<ImageRgb> _baseFloueApercu(ParametresSimulation p) async {
    final n = imagesUtilisables(p);
    final base = await _baseApercu(n);
    final masque = await _masque(p, n);
    if (masque == null) return base;
    final rayon = p.rayonFlou;
    final derniere = _derniereFloue;
    if (derniere != null && derniere.$1 == n && derniere.$2 == rayon) {
      return derniere.$3;
    }
    final floue = await Isolate.run(
      () => flouterArrierePlan(base, masque, rayon),
    );
    _derniereFloue = (n, rayon, floue);
    return floue;
  }

  /// Simulation en pleine définition, en JPEG : la photo, réduite à
  /// [coteExport], ou la moyenne de la rafale dans la définition du viseur
  /// (réduite, E2).
  Future<Uint8List> pleineDefinition(ParametresSimulation p) async {
    final n = imagesUtilisables(p);
    final masque = await _masque(p, n);
    final rayon = p.rayonFlou, gain = p.gain, grain = p.grain;
    if (n <= 1) {
      final photo = jpeg;
      return Isolate.run(
        () => rendreSimulation(
          decoderPhoto(photo, cote: coteExport),
          masque: masque,
          rayon: rayon,
          gain: gain,
          grain: grain,
          jpeg: true,
        ),
      );
    }
    final rotation = await _rotationFlux();
    final images = rafale.sublist(0, n);
    return Isolate.run(
      () => rendreSimulation(
        reduire(tourner(moyenneFlux(images), rotation), coteExport),
        masque: masque,
        rayon: rayon,
        gain: gain,
        grain: grain,
        jpeg: true,
      ),
    );
  }

  Future<ImageRgb> _photoReduite() async {
    final enCache = _photoApercu;
    if (enCache != null) return enCache;
    final photo = jpeg;
    final reduite = await Isolate.run(
      () => decoderPhoto(photo, cote: coteApercu),
    );
    return _photoApercu = reduite;
  }

  Future<int> _rotationFlux() async {
    final connue = _rotation;
    if (connue != null) return connue;
    final photo = await _photoReduite();
    final premiere = rafale.first;
    final rotation = await Isolate.run(
      () => rotationVers(moyenneFlux([premiere]), photo),
    );
    return _rotation = rotation;
  }

  Future<ImageRgb> _baseApercu(int n) async {
    if (n <= 1) return _photoReduite();
    final enCache = _moyennes[n];
    if (enCache != null) return enCache;
    final rotation = await _rotationFlux();
    final images = rafale.sublist(0, n);
    return _moyennes[n] = await Isolate.run(
      () => reduire(tourner(moyenneFlux(images), rotation), coteApercu),
    );
  }
}
