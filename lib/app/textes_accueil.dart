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
const String versionAppli = '1.2.0';

/// Version montrée à l'utilisateur : « 1.2.0 », ou « 1.2.0 (web) ».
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

// Politique de confidentialité : version web relue le 23/12/2026, sauf la
// recherche d'un lieu et la langue, ajoutées le 26/12/2026. Version Android : BROUILLON.
// À relire par Emmanuel avant publication.

String dateConfidentialite(Textes t, {bool web = surLeWeb}) =>
    web ? t.confidentialiteDateWeb : t.confidentialiteDateAndroid;

typedef SectionTexte = (String, List<String>);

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
  (
    t.aProposContact,
    [t.confidentialiteContact(editeur: nomEditeur, adresse: adresseContact)],
  ),
];

List<SectionTexte> _confidentialiteAndroid(Textes t) => [
  (t.confidentialiteTitreBref, [t.confidentialiteBrefAndroid]),
  (t.confidentialiteTitreStockageAndroid, [t.confidentialiteStockageAndroid]),
  (t.confidentialiteTitrePosition, [t.confidentialitePositionAndroid]),
  (t.confidentialiteTitreCommune, [t.confidentialiteCommuneAndroid]),
  (
    t.confidentialiteTitreAppareilPhoto,
    [t.confidentialiteAppareilPhoto, t.confidentialiteAppareilPhotoDetourage],
  ),
  (t.confidentialiteTitreAutorisations, [t.confidentialiteAutorisations]),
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
