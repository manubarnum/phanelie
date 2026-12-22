import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

import '../../calcul/prise_de_vue.dart';
import '../../calcul/traitement_image.dart';
import 'exif_photo.dart';

/// Une photo prise : le JPEG du téléphone, ses réglages réels et la rafale
/// d'images du viseur prise juste avant (pour simuler une pose longue).
class PhotoPrise {
  /// Crée une photo prise.
  const PhotoPrise({
    required this.jpeg,
    this.reglages,
    this.rafale = const [],
    this.dureeImageS,
  });

  /// JPEG du téléphone.
  final Uint8List jpeg;

  /// Réglages lus dans les EXIF ; `null` si le téléphone ne les écrit pas.
  final ReglagesPhoto? reglages;

  /// Images du viseur, dans l'ordre ; vide si le téléphone ne les fournit
  /// pas dans un format connu.
  final List<ImageFlux> rafale;

  /// Durée d'une image du viseur mesurée pendant la rafale, en secondes ;
  /// `null` si elle n'a pas pu l'être ([dureeImageFluxS] est alors supposée).
  final double? dureeImageS;
}

/// Accès à l'appareil photo de l'outil Prise de vue. Version 1 :
/// [PriseDeVueCamera], réglages automatiques ; plus tard une version native
/// avec vitesse et ISO manuels. Les simulations ne dépendent pas du mode de
/// capture.
abstract class ServicePriseDeVue {
  /// État de l'appareil.
  ValueListenable<EtatPriseDeVue> get etat;

  /// Démarre l'appareil photo (demande l'autorisation la première fois).
  Future<void> ouvrir();

  /// Prend une photo ; seulement quand [etat] vaut [EtatPriseDeVue.prete].
  Future<PhotoPrise> prendre();

  /// Libère l'appareil photo (batterie, autres applis).
  Future<void> fermer();
}

/// Prise de vue avec le paquet camera : objectif principal arrière,
/// réglages automatiques, sans micro.
class PriseDeVueCamera implements ServicePriseDeVue {
  final ValueNotifier<EtatPriseDeVue> _etat = ValueNotifier(
    EtatPriseDeVue.fermee,
  );
  CameraController? _controleur;

  // Ouvertures et fermetures enchaînées dans l'ordre des demandes : l'écran
  // peut être masqué pendant que l'appareil démarre.
  Future<void> _file = Future.value();

  @override
  ValueListenable<EtatPriseDeVue> get etat => _etat;

  /// Contrôleur du viseur ; `null` tant que l'appareil n'est pas prêt.
  CameraController? get controleur =>
      _etat.value == EtatPriseDeVue.prete ? _controleur : null;

  Future<void> _enchainer(Future<void> Function() action) =>
      _file = _file.then((_) => action()).catchError((Object _) {});

  @override
  Future<void> ouvrir() => _enchainer(() async {
    if (_controleur != null) return;
    _etat.value = EtatPriseDeVue.ouverture;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _etat.value = EtatPriseDeVue.aucuneCamera;
        return;
      }
      // Le premier objectif arrière est l'objectif principal.
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controleur = CameraController(
        camera,
        ResolutionPreset.max,
        enableAudio: false,
      );
      _controleur = controleur;
      await controleur.initialize();
      _etat.value = EtatPriseDeVue.prete;
    } on CameraException catch (e) {
      await _liberer();
      _etat.value = etatPourErreur(e.code);
    } catch (e) {
      debugPrint('Prise de vue : $e');
      await _liberer();
      _etat.value = EtatPriseDeVue.erreur;
    }
  });

  @override
  Future<PhotoPrise> prendre() async {
    final camera = controleur;
    if (camera == null) throw StateError('Appareil photo non prêt');
    final (rafale, dureeImageS) = await _rafale(camera);
    final fichier = await camera.takePicture();
    final jpeg = await fichier.readAsBytes();
    // Copie temporaire du greffon : la photo reste en mémoire jusqu'à ce
    // que l'utilisateur l'enregistre.
    File(fichier.path).delete().ignore();
    return PhotoPrise(
      jpeg: jpeg,
      reglages: reglagesDepuisJpeg(jpeg),
      rafale: rafale,
      dureeImageS: dureeImageS,
    );
  }

  // Jusqu'à nombreImagesMax images du viseur (une demi-seconde environ),
  // copiées et réduites (E2) : le greffon réutilise ses tampons. En cas
  // d'échec, pas de rafale : seule la pose longue n'est pas simulée. La
  // durée d'une image est mesurée de la première à la dernière (E5 de la
  // revue finale) et notée dans le journal, pour régler la cadence sur
  // les téléphones d'essai.
  static Future<(List<ImageFlux>, double?)> _rafale(
    CameraController camera,
  ) async {
    final images = <ImageFlux>[];
    final fini = Completer<void>();
    final chrono = Stopwatch();
    var derniere = Duration.zero; // de la première à la dernière image
    final debut = Stopwatch()..start();
    try {
      await camera.startImageStream((image) {
        if (fini.isCompleted) return;
        final copie = copierImageFlux(image);
        if (copie == null) {
          fini.complete();
          return;
        }
        if (images.isEmpty) chrono.start();
        images.add(copie);
        derniere = chrono.elapsed;
        if (images.length >= nombreImagesMax) fini.complete();
      });
      await fini.future.timeout(const Duration(seconds: 2), onTimeout: () {});
      await camera.stopImageStream();
    } catch (e) {
      debugPrint('Prise de vue, rafale : $e');
      return (const <ImageFlux>[], null);
    }
    final duree = dureeImageMesuree(derniere, images.length);
    debugPrint(
      'Prise de vue, rafale : ${images.length} images en '
      '${derniere.inMilliseconds} ms (${debut.elapsedMilliseconds} ms '
      'depuis l’appui), ${duree == null ? '?' : (duree * 1000).round()} ms '
      'par image',
    );
    return (images, duree);
  }

  /// Copie réduite d'une image du viseur YUV 4:2:0 à trois plans ; `null`
  /// pour un autre format.
  static ImageFlux? copierImageFlux(CameraImage image) {
    if (image.format.group != ImageFormatGroup.yuv420 ||
        image.planes.length != 3) {
      return null;
    }
    final [y, u, v] = image.planes;
    return copierFlux(
      largeur: image.width,
      hauteur: image.height,
      y: y.bytes,
      u: u.bytes,
      v: v.bytes,
      ligneY: y.bytesPerRow,
      ligneUV: u.bytesPerRow,
      pasUV: u.bytesPerPixel ?? 1,
    );
  }

  @override
  Future<void> fermer() => _enchainer(() async {
    await _liberer();
    _etat.value = EtatPriseDeVue.fermee;
  });

  Future<void> _liberer() async {
    final controleur = _controleur;
    _controleur = null;
    await controleur?.dispose();
  }

  /// État correspondant à un code d'erreur du paquet camera.
  @visibleForTesting
  static EtatPriseDeVue etatPourErreur(String code) => switch (code) {
    'CameraAccessDenied' ||
    'CameraAccessDeniedWithoutPrompt' ||
    'CameraAccessRestricted' => EtatPriseDeVue.refusee,
    _ => EtatPriseDeVue.erreur,
  };
}
