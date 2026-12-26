// Textes de l'accueil, de « À propos » et de la politique de
// confidentialité (Dart pur, sans import Flutter).

import '../calcul/identifiants.dart';
import '../commun/format_nombres.dart';
import '../commun/plateforme.dart';

const _ins = espaceInsecable;

/// Dans la page « Licences », au-dessus des photos prêtées par leur auteur.
const String introPhotosReservees =
    'Photos prêtées par leur auteur, tous droits réservés$_ins: leur usage '
    'est limité à Phanélie. Elles ne sont pas couvertes par la licence MIT de '
    'l’appli.';

/// Crédit de la photo du chat, dans la page « Licences ».
String creditPhotoOutil(String auteur, String outil) =>
    '$auteur — outil «$_ins$outil$_ins»';

/// Version de l'appli, la seule du code : affichée dans « À propos » et
/// envoyée dans le `User-Agent` de l'outil Heure dorée. Doit suivre
/// `version:` de pubspec.yaml, sans le numéro de compilation (testé).
const String versionAppli = '1.1.2';

/// Version montrée à l'utilisateur : « 1.1.2 », ou « 1.1.2 (web) ».
String versionAffichee({bool web = surLeWeb}) =>
    web ? '$versionAppli (web)' : versionAppli;

const String nomAppli = 'Phanélie';
const String accroche = 'Révéler l’image';
const String presentationAppli =
    'Apprendre à se servir de son reflex$_ins: exposition, netteté, '
    'lumière, puis développement.';

const String adresseContact = 'contact@spiphoto.fr';
const String adresseDepot = 'https://github.com/manubarnum/phanelie';

/// Une ligne de description par outil (carte de l'accueil).
String descriptionOutil(OutilId id) => switch (id) {
  OutilId.exposition =>
    'Ouverture, vitesse, ISO$_ins: ce que l’on perd sur un réglage se '
        'regagne sur un autre.',
  OutilId.profondeurChamp =>
    'La zone de netteté selon l’ouverture, la focale et la distance, et '
        'l’hyperfocale.',
  OutilId.capteurs =>
    'Pourquoi un 50${_ins}mm ne cadre pas pareil sur tous les '
        'boîtiers$_ins: focale équivalente et angle de champ.',
  OutilId.balanceBlancs =>
    'Pourquoi une photo bleuit ou vire à l’orange$_ins: le réglage '
        'compense la couleur de la lumière.',
  OutilId.raw =>
    'Ce que fait l’appareil entre les photosites et la photo$_ins: '
        'matrice de Bayer, dématriçage, RAW et JPEG.',
  OutilId.heureDoree =>
    'Les plus belles lumières du jour$_ins: quand et dans quelle '
        'direction, selon le lieu et la date.',
  OutilId.composition =>
    'Placer le sujet et guider le regard$_ins: règle des tiers, lignes, '
        'recadrage.',
  OutilId.collimateurs =>
    'Choisir où l’appareil fait la netteté, et la garder sur un sujet qui '
        'bouge.',
  OutilId.mesureLumiere =>
    'Pourquoi la neige sort grise et le contre-jour trop sombre$_ins: où '
        'l’appareil mesure, et comment corriger.',
  OutilId.priseDeVue =>
    'Prenez une photo et voyez l’effet de vos réglages sur '
        'l’image$_ins: flou, filé, grain, exposition.',
  OutilId.compressionJpeg =>
    'Ce que le JPEG jette pour prendre moins de place, et pourquoi cela se '
        'voit quand on éclaircit une photo.',
  OutilId.developpement =>
    'Du fichier RAW à l’image finale, étape par étape$_ins: exposition, '
        'couleurs, contraste.',
  OutilId.retouche =>
    'Effacer une poussière, assombrir un ciel, éclaircir une ombre, et '
        'savoir où s’arrêter.',
};

const String titreParSujet = 'Fiches par sujet';
const String descriptionParSujet =
    'Portrait, paysage, sport, nuit… les réglages de départ, le pourquoi et '
    'les pièges à éviter.';

// ── Premier lancement ────────────────────────────────────────────────────────

const String questionPortes = 'Par où commencer$_ins?';
const String jeDebute = 'Je débute';
const String detailJeDebute =
    'Un parcours en douze étapes, de la lumière au développement.';
const String jExplore = 'J’explore';
const String detailJExplore = 'Tous les outils et les fiches, en accès libre.';

// ── À propos ─────────────────────────────────────────────────────────────────

List<String> paragraphesAPropos({bool web = surLeWeb}) => [
  'Phanélie aide à comprendre et à maîtriser son appareil photo$_ins: '
      'chaque notion s’explore avec un outil interactif.',
  if (web)
    'Elle est développée bénévolement pour l’association Spiphoto. Elle est '
        'gratuite, sans publicité et sans compte. Cette version s’utilise '
        'dans le navigateur$_ins; l’appli Android y ajoute la Prise de vue, '
        'la boussole et le fonctionnement hors ligne.'
  else
    'Elle est développée bénévolement pour l’association Spiphoto. Elle est '
        'gratuite, sans publicité et sans compte, et fonctionne hors ligne, '
        'sauf la recherche de commune.',
  'Son code source est libre (licence MIT).',
];

// ── Politique de confidentialité ─────────────────────────────────────────────
// Version web relue le 23/12/2026. Version Android : BROUILLON, à relire par
// Emmanuel avant publication.

const String titreConfidentialite = 'Politique de confidentialité';
String dateConfidentialite({bool web = surLeWeb}) =>
    web ? 'Version du 23 décembre 2026' : 'Brouillon du 20 décembre 2026';

typedef SectionTexte = (String, List<String>);

/// Sections (titre, paragraphes).
List<SectionTexte> sectionsConfidentialite({bool web = surLeWeb}) =>
    web ? _confidentialiteWeb : _confidentialiteAndroid;

const SectionTexte _contact = (
  'Contact',
  ['Association Spiphoto$_ins: $adresseContact.'],
);

const List<SectionTexte> _confidentialiteAndroid = [
  (
    'En bref',
    [
      'Phanélie ne collecte aucune donnée personnelle, sauf les données de '
          'diagnostic envoyées par ML Kit (voir «${_ins}Appareil photo$_ins»). '
          'Il n’y a ni compte, ni publicité, ni mesure d’audience. Vos '
          'réglages et votre progression restent sur votre téléphone.',
    ],
  ),
  (
    'Ce qui reste sur le téléphone',
    [
      'L’appli enregistre seulement vos préférences (pas d’exposition, '
          'format de capteur, thème), vos lieux enregistrés pour l’heure '
          'dorée, votre progression dans le parcours et le meilleur score du '
          'Défi de la balance des blancs. Elles sont effacées '
          'quand vous désinstallez l’appli ou effacez ses données.',
    ],
  ),
  (
    'Position (outil Heure dorée)',
    [
      'Si vous l’autorisez, l’appli lit une position approximative pour '
          'calculer les heures du soleil. Ce calcul se fait sur le '
          'téléphone$_ins: la position n’est envoyée nulle part.',
    ],
  ),
  (
    'Recherche de commune (outil Heure dorée)',
    [
      'Quand vous cherchez une commune, le nom tapé est envoyé au service '
          'de géocodage de la Géoplateforme de l’IGN (data.geopf.fr), qui '
          'renvoie les communes correspondantes. Comme pour toute connexion, '
          'le service reçoit aussi l’adresse IP du téléphone.',
    ],
  ),
  (
    'Appareil photo (outil Prise de vue)',
    [
      'Les photos sont traitées sur le téléphone. Elles ne sont enregistrées '
          'dans la galerie ou partagées que si vous le demandez, avec l’appli '
          'que vous choisissez.',
      'Le détourage du sujet utilise ML Kit, de Google. Son modèle est '
          'téléchargé une fois par les services Google Play et l’analyse se '
          'fait sur le téléphone$_ins; ML Kit peut toutefois envoyer à '
          'Google des données de diagnostic et de performances, sans les '
          'photos.',
    ],
  ),
  (
    'Autorisations',
    [
      'Position approximative (Heure dorée), appareil photo (Prise de vue) '
          'et accès à Internet (recherche de commune, modèle ML Kit). La '
          'position et l’appareil photo peuvent être refusés$_ins: seul '
          'l’outil concerné est limité. L’accès à Internet, accordé à '
          'l’installation, ne sert qu’à la recherche de commune et au '
          'modèle ML Kit.',
    ],
  ),
  _contact,
];

const List<SectionTexte> _confidentialiteWeb = [
  (
    'En bref',
    [
      'La version web de Phanélie ne collecte aucune donnée personnelle. Il '
          'n’y a ni compte, ni publicité, ni mesure d’audience, et l’appli '
          'ne dépose aucun cookie. Vos réglages et votre progression restent '
          'dans votre navigateur.',
    ],
  ),
  (
    'Ce qui reste dans votre navigateur',
    [
      'L’appli enregistre seulement vos préférences (pas d’exposition, '
          'format de capteur, thème), vos lieux enregistrés pour l’heure '
          'dorée, votre progression dans le parcours et le meilleur score du '
          'Défi de la balance des blancs. Effacer les données du site dans '
          'le navigateur les supprime.',
    ],
  ),
  (
    'Hébergement',
    [
      'Les fichiers de l’appli sont servis par phanelie.spiphoto.fr, hébergé '
          'chez o2switch. Comme pour toute visite d’un site, le serveur '
          'reçoit l’adresse IP de votre appareil et le nom de votre '
          'navigateur.',
    ],
  ),
  (
    'Position (outil Heure dorée)',
    [
      'Si vous l’autorisez, le navigateur donne votre position à l’appli, '
          'qui calcule les heures du soleil sur place et ne l’envoie nulle '
          'part. Pour la trouver, le navigateur peut interroger le service '
          'de localisation de son éditeur.',
    ],
  ),
  (
    'Recherche de commune (outil Heure dorée)',
    [
      'Quand vous cherchez une commune, le nom tapé est envoyé au service '
          'de géocodage de la Géoplateforme de l’IGN (data.geopf.fr), qui '
          'renvoie les communes correspondantes. Comme pour toute connexion, '
          'le service reçoit aussi l’adresse IP de votre appareil.',
    ],
  ),
  _contact,
];
