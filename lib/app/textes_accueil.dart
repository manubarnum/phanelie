// Ce que l'accueil et la politique de confidentialité affichent, dans l'ordre :
// les phrases sont dans lib/langues/.

import '../calcul/identifiants.dart';
import '../commun/plateforme.dart';
import '../langues/etat_langue.dart';
import '../langues/langues.dart';
import 'editeur.dart';

export 'editeur.dart';

/// Version de l'appli, la seule du code : affichée dans « À propos » et
/// envoyée dans le `User-Agent` de l'outil Heure dorée. Doit suivre
/// `version:` de pubspec.yaml, sans le numéro de compilation (testé).
const String versionAppli = '1.3.0';

/// Version montrée à l'utilisateur : « 1.3.0 », ou « 1.3.0 (web) ».
String versionAffichee({bool web = surLeWeb}) =>
    web ? '$versionAppli (web)' : versionAppli;

const String nomAppli = 'Phanélie';

/// Une ligne de description par outil (carte de l'accueil).
String descriptionOutil(Textes t, OutilId id) => switch (id) {
  OutilId.exposition => t.descriptionExposition,
  OutilId.profondeurChamp => t.descriptionProfondeurChamp,
  OutilId.capteurs => t.descriptionCapteurs,
  OutilId.balanceBlancs => t.descriptionBalanceBlancs,
  OutilId.raw => t.descriptionRaw,
  OutilId.heureDoree => t.descriptionHeureDoree,
  OutilId.composition => t.descriptionComposition,
  OutilId.collimateurs => t.descriptionCollimateurs,
  OutilId.mesureLumiere => t.descriptionMesureLumiere,
  OutilId.priseDeVue => t.descriptionPriseDeVue,
  OutilId.compressionJpeg => t.descriptionCompressionJpeg,
  OutilId.developpement => t.descriptionDeveloppement,
  OutilId.retouche => t.descriptionRetouche,
};

// Politique de confidentialité. La version Android reprend la page
// `/confidentialite` du site (1er janvier 2027) : un changement de l'une se
// reporte dans l'autre.

String dateConfidentialite(Textes t, {bool web = surLeWeb}) =>
    web ? t.confidentialiteDateWeb : t.confidentialiteDateAndroid;

/// Ce que couvre la politique, et qui publie l'appli : version Android.
String introConfidentialite(Textes t) =>
    t.confidentialiteIntroAndroid(editeur: nomEditeur);

typedef SectionTexte = (String, List<String>);

String _puce(String texte) => '•\u00a0$texte';

/// Sections (titre, paragraphes).
///
/// [signalement] : l'appli a des traductions, dont les erreurs se signalent
/// par e-mail. Une traduction rappelle d'abord que le français fait foi.
List<SectionTexte> sectionsConfidentialite(
  Textes t, {
  bool web = surLeWeb,
  bool signalement = false,
}) => [
  if (t.signalable) (t.langueNom, [t.confidentialiteTraduction]),
  ...web ? _confidentialiteWeb(t) : _confidentialiteAndroid(t),
  if (signalement) (t.signalerErreur, [t.confidentialiteSignalement]),
  if (!web) ..._finAndroid(t, signalement: signalement),
  if (web && signalement)
    (t.confidentialiteTitreConservation, [t.confidentialiteConservationEmails]),
  (
    t.aProposContact,
    [t.confidentialiteContact(editeur: nomEditeur, adresse: adresseContact)],
  ),
];

List<SectionTexte> _confidentialiteAndroid(Textes t) => [
  (
    t.confidentialiteTitreBref,
    [
      _puce(t.confidentialiteBrefRien),
      _puce(t.confidentialiteBrefStockage),
      _puce(t.confidentialiteBrefPhotos),
      _puce(t.confidentialiteBrefCommune),
    ],
  ),
  (t.confidentialiteTitreStockageAndroid, [t.confidentialiteStockageAndroid]),
  (t.confidentialiteTitrePosition, [t.confidentialitePositionAndroid]),
  (t.confidentialiteTitreCommune, [t.confidentialiteCommuneAndroid]),
  (
    t.confidentialiteTitreAppareilPhoto,
    [t.confidentialiteAppareilPhoto, t.confidentialiteAppareilPhotoDetourage],
  ),
];

/// Après le signalement, comme sur le site.
List<SectionTexte> _finAndroid(Textes t, {required bool signalement}) => [
  (
    t.confidentialiteTitreAutorisations,
    [
      _puce(t.confidentialiteAutorisationPosition),
      _puce(t.confidentialiteAutorisationAppareilPhoto),
      _puce(t.confidentialiteAutorisationInternet),
      t.confidentialiteAutorisationsRefus,
    ],
  ),
  (t.confidentialiteTitreSecurite, [t.confidentialiteSecurite]),
  (
    t.confidentialiteTitreConservation,
    [
      _puce(t.confidentialiteConservationTelephone),
      if (signalement) _puce(t.confidentialiteConservationEmails),
    ],
  ),
];

List<SectionTexte> _confidentialiteWeb(Textes t) => [
  (t.confidentialiteTitreBref, [t.confidentialiteBrefWeb]),
  (t.confidentialiteTitreStockageWeb, [t.confidentialiteStockageWeb]),
  (
    t.confidentialiteTitreHebergement,
    [
      t.confidentialiteHebergement(
        domaine: domaineWeb,
        hebergeur: hebergeurWeb,
      ),
    ],
  ),
  (t.confidentialiteTitrePosition, [t.confidentialitePositionWeb]),
  (t.confidentialiteTitreCommune, [t.confidentialiteCommuneWeb]),
];
