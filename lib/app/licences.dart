import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../calcul/identifiants.dart';
import '../commun/photo_illustration.dart';
import '../fiches/photos_fiches.dart';
import '../langues/genere/textes.dart';
import '../langues/textes_calcul.dart';
import '../outils/balance_blancs/photo_balance_blancs.dart';
import '../outils/capteurs/photo_capteurs.dart';
import '../outils/collimateurs/photos_defi.dart';
import '../outils/collimateurs/scenes_collimateurs.dart';
import '../outils/composition/scenes_composition.dart';
import '../outils/compression_jpeg/images_compression_jpeg.dart';
import '../outils/developpement/photos_developpement.dart';
import '../outils/mesure_lumiere/scenes_mesure.dart';
import '../outils/raw/extraits_raw.dart';
import '../outils/retouche/photo_retouche.dart';
import '../outils/scenes_3d/images_scenes_3d.dart';
import '../theme/styles.dart';
import 'langue_appli.dart';
import 'textes_accueil.dart' show nomAppli;

const _licencesPolices = {
  policeTitres: 'assets/fonts/licences/Fraunces-OFL.txt',
  policeTextes: 'assets/fonts/licences/AtkinsonHyperlegibleNext-OFL.txt',
  policeValeurs: 'assets/fonts/licences/AtkinsonHyperlegibleMono-OFL.txt',
  policeAnnotations: 'assets/fonts/licences/Caveat-OFL.txt',
  '$policeSymboles (Noto Sans Math)':
      'assets/fonts/licences/PhanelieSymboles-OFL.txt',
};

/// Ajoute la licence MIT de l'appli à la page « Licences » : le fichier
/// LICENSE du dépôt tel quel, avec ses mentions de copyright (la licence
/// MIT impose de les reproduire dans toute copie, l'APK compris).
void declarerLicenceAppli() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      nomAppli,
    ], await rootBundle.loadString('LICENSE'));
  });
}

/// Ajoute les licences (SIL OFL) des polices intégrées à la page « Licences ».
/// Les textes ne sont lus qu'à l'ouverture de cette page.
void declarerLicencesPolices() {
  LicenseRegistry.addLicense(() async* {
    for (final MapEntry(key: police, value: chemin)
        in _licencesPolices.entries) {
      yield LicenseEntryWithLineBreaks([
        police,
      ], await rootBundle.loadString(chemin));
    }
  });
}

/// Ajoute la source des villes d'Europe (outil Heure dorée) à la page
/// « Licences » : la licence CC BY 4.0 demande de la citer.
void declarerLicenceVilles() {
  LicenseRegistry.addLicense(() async* {
    final langue = LangueAppli.instance;
    yield LicenseEntryWithLineBreaks(
      const ['GeoNames'],
      langue
          .textesDe(langue.actuelle)
          .creditsVilles(
            source: 'https://www.geonames.org',
            licence: 'https://creativecommons.org/licenses/by/4.0/',
          ),
    );
  });
}

/// Toutes les photos d'illustration intégrées.
List<PhotoIllustration> get photosIntegrees => [
  for (final photos in photosFiches.values) ...photos,
  photoCapteurs,
  photoBalanceBlancs,
  for (final e in ExtraitRaw.values) e.photo,
  ...photosComposition,
  photoStatue,
  for (final d in defisMesure) d.photo,
  photoDeveloppement,
  photoVerticales,
  photoRetouche,
];

/// Texte placé au-dessus des photos d'une même licence.
String _introduction(Textes t, LicencePhoto licence) => switch (licence) {
  LicencePhoto.cc0 => t.creditsCc0,
  LicencePhoto.unsplash => t.creditsUnsplash(
    adresse: 'https://unsplash.com/license',
  ),
  LicencePhoto.reservee => t.creditsReserves,
};

/// Ajoute les crédits des photos, rangés par licence, à la page « Licences ».
/// Ils s'écrivent à l'ouverture de la page, dans la langue du moment.
void declarerLicencesPhotos() {
  LicenseRegistry.addLicense(() async* {
    // Flutter n'y donne pas de `BuildContext`.
    final langue = LangueAppli.instance;
    final t = langue.textesDe(langue.actuelle);
    yield LicenseEntryWithLineBreaks(
      [t.creditsTitre],
      [
        for (final licence in LicencePhoto.values) ...[
          _introduction(t, licence),
          for (final p in photosIntegrees)
            if (p.licence == licence)
              switch (p.page) {
                final page? => '${p.auteur} — $page',
                // Le portrait, seule photo sans page d'origine à citer.
                null => t.creditFichePortrait(auteur: p.auteur),
              },
          if (licence == LicencePhoto.cc0) ...[
            for (final p in photosDefi) '${p.auteur} — ${p.page}',
            t.creditExtrait(
              outil: nomOutil(t, OutilId.compressionJpeg),
              auteur: photoSourceCompression.auteur,
              page: photoSourceCompression.page!,
            ),
          ],
          if (licence == photoBranche.licence)
            t.creditOutil(
              auteur: photoBranche.auteur,
              outil: nomOutil(t, OutilId.collimateurs),
            ),
        ],
      ].join('\n\n'),
    );
  });
}

/// Ajoute les auteurs des objets des défis photo à la page « Licences » : ce
/// sont des images de synthèse, à part des photos.
void declarerCreditsScenes() {
  LicenseRegistry.addLicense(() async* {
    final langue = LangueAppli.instance;
    final t = langue.textesDe(langue.actuelle);
    yield LicenseEntryWithLineBreaks(
      [t.sceneCreditsTitre],
      [
        t.sceneCredits,
        for (final c in creditsScenes) '${c.auteur} — ${c.page}',
      ].join('\n\n'),
    );
  });
}
