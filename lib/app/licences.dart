import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../calcul/identifiants.dart';
import '../commun/format_nombres.dart';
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
import '../theme/styles.dart';
import 'appli.dart' show langueAppli;
import 'textes_accueil.dart'
    show creditPhotoOutil, introPhotosReservees, nomAppli, usagePhotoPortrait;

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
String _introduction(LicencePhoto licence) => switch (licence) {
  LicencePhoto.cc0 =>
    'Photos du répertoire Photos de WordPress.org, publiées par leurs '
        'auteurs sous licence CC0 1.0 (domaine public). Le crédit est donné '
        'par courtoisie. Elles ne sont pas couvertes par la licence MIT de '
        'l’appli.',
  LicencePhoto.unsplash =>
    'Photos publiées sur Unsplash, sous licence Unsplash '
        '(https://unsplash.com/license)$espaceInsecable: usage et '
        'modification gratuits. Le crédit est donné par courtoisie. Elles ne '
        'sont pas couvertes par la licence MIT de l’appli.',
  LicencePhoto.reservee => introPhotosReservees,
};

/// Ajoute les crédits des photos, rangés par licence, à la page « Licences ».
void declarerLicencesPhotos() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
      ['Photos d’illustration'],
      [
        for (final licence in LicencePhoto.values) ...[
          _introduction(licence),
          for (final p in photosIntegrees)
            if (p.licence == licence)
              '${p.auteur} — ${p.page ?? usagePhotoPortrait}',
          if (licence == LicencePhoto.cc0) ...[
            for (final p in photosDefi) '${p.auteur} — ${p.page}',
            'Extrait de l’outil «${espaceInsecable}La compression '
                'JPEG$espaceInsecable»$espaceInsecable: '
                '${photoSourceCompression.auteur} — '
                '${photoSourceCompression.page}',
          ],
          if (licence == photoBranche.licence)
            creditPhotoOutil(
              photoBranche.auteur,
              nomOutil(lookupTextes(langueAppli), OutilId.collimateurs),
            ),
        ],
      ].join('\n\n'),
    );
  });
}
