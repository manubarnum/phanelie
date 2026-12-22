// Textes de l'accueil, de « À propos » et de la politique de
// confidentialité (Dart pur, sans import Flutter).

import '../calcul/identifiants.dart';
import '../commun/format_nombres.dart';

const _ins = espaceInsecable;

/// Version de l'appli, la seule du code : affichée dans « À propos » et
/// envoyée dans le `User-Agent` de l'outil Heure dorée. Doit suivre
/// `version:` de pubspec.yaml, sans le numéro de compilation (testé).
const String versionAppli = '1.0.0-beta.1';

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
  OutilId.priseDeVue =>
    'Prenez une photo et voyez l’effet de vos réglages sur '
        'l’image$_ins: flou, filé, grain, exposition.',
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

const List<String> paragraphesAPropos = [
  'Phanélie aide à comprendre et à maîtriser son appareil photo$_ins: '
      'chaque notion s’explore avec un outil interactif.',
  'Elle est développée bénévolement pour l’association Spiphoto. Elle est '
      'gratuite, sans publicité et sans compte, et fonctionne hors ligne, '
      'sauf la recherche de commune.',
  'Son code source est libre (licence MIT).',
];

// ── Politique de confidentialité ─────────────────────────────────────────────
// BROUILLON : à relire par Emmanuel avant publication.

const String titreConfidentialite = 'Politique de confidentialité';
const String dateConfidentialite = 'Brouillon du 20 décembre 2026';

/// Sections (titre, paragraphes).
const List<(String, List<String>)> sectionsConfidentialite = [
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
  ('Contact', ['Association Spiphoto$_ins: $adresseContact.']),
];
