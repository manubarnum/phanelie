import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../langues/langues.dart';
import '../theme/theme.dart';

/// Dossier des photos d'illustration intégrées.
const String dossierPhotos = 'assets/images/photos';

/// Licence d'une photo intégrée.
enum LicencePhoto {
  cc0,
  unsplash,

  /// Photo prêtée par son auteur, pour Phanélie seulement.
  reservee,
}

/// Crédit d'une photo intégrée, affiché dessous.
String creditPhoto(Textes t, String auteur, LicencePhoto licence) =>
    t.creditPhoto(
      auteur: auteur,
      licence: switch (licence) {
        LicencePhoto.cc0 => 'CC0',
        LicencePhoto.unsplash => t.licenceUnsplash,
        LicencePhoto.reservee => t.licenceReservee,
      },
    );

/// Photo d'illustration intégrée à l'appli, avec son crédit.
///
/// Les photos sont réduites à 1 440 px au plus grand côté et sans
/// métadonnées ; [largeur] et [hauteur] sont celles du fichier intégré.
class PhotoIllustration {
  const PhotoIllustration({
    required this.fichier,
    required this.largeur,
    required this.hauteur,
    required this.auteur,
    this.page,
    required this.description,
    this.licence = LicencePhoto.cc0,
  });

  /// Nom du fichier dans [dossierPhotos].
  final String fichier;

  final int largeur, hauteur;

  /// Nom de l'auteur, tel qu'il est publié.
  final String auteur;

  /// Page d'origine de la photo, si elle est publiée.
  final String? page;

  /// Description lue par TalkBack, dans la langue de l'appli.
  final String Function(Textes t) description;

  final LicencePhoto licence;

  String get chemin => '$dossierPhotos/$fichier';

  double get rapport => largeur / hauteur;

  /// Crédit affiché sous la photo.
  String credit(Textes t) => creditPhoto(t, auteur, licence);
}

/// Photo d'illustration sur toute la largeur disponible, sans dépasser
/// [hauteurMax], avec son crédit dessous. TalkBack lit la description puis
/// le crédit, en un seul arrêt.
class VuePhotoIllustration extends StatelessWidget {
  const VuePhotoIllustration(this.photo, {super.key, this.hauteurMax = 320});

  final PhotoIllustration photo;
  final double hauteurMax;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, contraintes) {
        var largeur = contraintes.maxWidth;
        var hauteur = largeur / photo.rapport;
        if (hauteur > hauteurMax) {
          hauteur = hauteurMax;
          largeur = hauteur * photo.rapport;
        }
        final ratioPixels = MediaQuery.devicePixelRatioOf(context);
        return MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                image: true,
                label: photo.description(context.textes),
                child: ExcludeSemantics(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(rayonCarte),
                    child: Image.asset(
                      photo.chemin,
                      width: largeur,
                      height: hauteur,
                      fit: BoxFit.cover,
                      // Décode à la taille affichée : moins de mémoire.
                      // Au moins 1 px : la largeur peut valoir 0 au premier
                      // layout ou pendant une animation de taille.
                      cacheWidth: max(1, (largeur * ratioPixels).round()),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: espace4),
              Text(photo.credit(context.textes), style: context.styles.legende),
            ],
          ),
        );
      },
    );
  }
}

/// [photo] réduite au rectangle [cadre] (en px du fichier), qui remplit la
/// largeur disponible. Le parent fixe la hauteur (même rapport que [cadre]).
class PhotoRecadree extends StatelessWidget {
  const PhotoRecadree(this.photo, {super.key, required this.cadre});

  final PhotoIllustration photo;
  final Rectangle<double> cadre;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, contraintes) {
        final e = contraintes.maxWidth / cadre.width;
        return ClipRect(
          child: Stack(
            children: [
              Positioned(
                left: -cadre.left * e,
                top: -cadre.top * e,
                width: photo.largeur * e,
                height: photo.hauteur * e,
                child: Image.asset(photo.chemin, fit: BoxFit.fill),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Pixels RVBA (sRGB) d'une photo décodée. Données simples, envoyées aux
/// isolates de calcul.
class PixelsPhoto {
  const PixelsPhoto(this.rgba, this.largeur, this.hauteur);

  final Uint8List rgba;
  final int largeur, hauteur;
}

/// Lit [photo] et la décode à [largeur] × [hauteur] px.
Future<PixelsPhoto> decoderPhoto(
  PhotoIllustration photo,
  int largeur,
  int hauteur,
) async {
  final octets = await rootBundle.load(photo.chemin);
  final codec = await ui.instantiateImageCodec(
    octets.buffer.asUint8List(octets.offsetInBytes, octets.lengthInBytes),
    targetWidth: largeur,
    targetHeight: hauteur,
  );
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  final pixels = await image.toByteData();
  image.dispose();
  return PixelsPhoto(pixels!.buffer.asUint8List(), largeur, hauteur);
}
