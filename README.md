# Phanélie – révéler l'image

Application Android gratuite pour **apprendre à se servir de son reflex** : exposition, netteté, lumière, couleur, composition, puis développement des photos. Chaque notion se manipule plutôt qu'elle ne se lit : curseurs, simulations, avant / après, petits défis.

Phanélie est un projet personnel d'Emmanuel Enkirche, développé bénévolement et offert à l'association photo [Spiphoto](https://www.spiphoto.fr), sous licence [MIT](LICENSE). L'application est **sans compte et sans publicité**, et sa version Android fonctionne **hors ligne**.

> **État** : en développement. L'application n'est pas encore publiée sur le Play Store. Une version de test est disponible dans les [releases](https://github.com/manubarnum/phanelie/releases). La version web est à l'essai.

## Contenu

**Treize outils, en trois rubriques**

| Rubrique | Outils |
|---|---|
| **Comprendre** | Exposition · Profondeur de champ · Capteurs et focales · Balance des blancs |
| **Sur le terrain** | Heure dorée et heure bleue · Cadrage et composition · Collimateurs et mise au point · Mesure de la lumière · Prise de vue |
| **Post-production** | Du capteur à l'image (RAW) · La compression JPEG · Développer un RAW · Retouches élémentaires |

**Par sujet** : dix fiches (portrait, paysage, sport et action, animaux, macro, nuit et étoiles, architecture, photo de rue, filé et pose longue, nature morte et objets). Chacune donne les réglages de départ et les pièges à éviter, et ouvre les outils avec ces réglages.

**Défi photo** : dans la fiche « Nature morte et objets », une scène en image de synthèse à photographier. On choisit la mise au point et l'ouverture, on déclenche, et l'application explique ce que montre la photo. Une loupe permet de vérifier la netteté. Deux défis : détacher un citron du fond, puis garder nets le citron et une tasse.

**Premiers pas** : un parcours guidé pour débutant, en étapes et en petits quiz, avec une version pour reflex et une pour téléphone.

L'interface est en français et en anglais (traduction à relire), avec un thème jour et un thème nuit. Elle est pensée pour l'accessibilité : TalkBack, taille de texte du système, zones tactiles d'au moins 48 dp, et aucun état signalé par la seule couleur.

## Version web

Le même code se compile pour le navigateur, avec quelques limites :
- la Prise de vue, la boussole et la carte « Votre téléphone » n'existent que dans l'application Android ;
- il faut une connexion pour charger l'application ;
- les gros calculs d'image (« Développer un RAW », surtout « Voir en grand ») figent la page quelques instants, car un navigateur n'a pas d'isolate.

Elle est essayée dans Chromium. Firefox, Safari et l'iPhone restent à vérifier.

## Vie privée

- Aucun compte, aucune publicité, aucune statistique d'usage collectée par l'application.
- Dans l'application Android, seules deux fonctions utilisent le réseau :
  - la recherche de commune de l'outil Heure dorée, par la Géoplateforme de l'IGN (les villes d'Europe sont cherchées dans l'application) ;
  - le téléchargement unique, par les services Google Play, du modèle de détourage ML Kit de l'outil Prise de vue. L'analyse se fait sur le téléphone, et l'envoi de statistiques prévu par ML Kit est désactivé.
- Autorisations demandées :
  - position **approximative** (Heure dorée) ;
  - appareil photo (Prise de vue) ;
  - accès à Internet.
  
  Les photos prises ne quittent le téléphone que si vous les partagez.
- La version web se charge depuis son site, puis ne contacte que lui et, pour la recherche de commune, l'IGN. La position n'est demandée que dans l'outil Heure dorée, et reste dans le navigateur.

La politique de confidentialité complète est dans l'application (« À propos »).

## Compiler et lancer

Prérequis : [Flutter](https://docs.flutter.dev/get-started/install) (canal stable, Dart 3.13 ou plus) et le SDK Android.

```bash
flutter pub get
flutter run                  # sur un téléphone branché ou un émulateur
flutter build apk --debug    # APK d'essai dans build/app/outputs/flutter-apk/
```

Ces commandes sont les mêmes sous Linux, macOS et Windows.

### Compiler la version web

```bash
flutter run -d chrome                                  # essai dans Chrome
flutter build web --release --no-web-resources-cdn     # résultat dans build/web/
```

- `--no-web-resources-cdn` livre le moteur d'affichage avec l'application : aucune requête vers Google.
- Pour un sous-dossier du site, ajoutez `--base-href /mon-dossier/`.
- Publiez toujours `build/web/` en entier : le moteur, le code et les données vont ensemble.

### Compiler une version signée

La clé de publication n'est pas dans le dépôt. Gradle lit ses paramètres dans `android/key.properties`, ignoré par git, en quatre lignes :

```properties
storeFile=…
storePassword=…
keyAlias=…
keyPassword=…
```

`storeFile` est le chemin absolu du fichier de la clé (`.jks`). Sous Windows, écrivez-le avec des `/`, car `\` est un caractère d'échappement dans un fichier `.properties`.

```bash
flutter build apk --release                  # un seul APK, pour tous les téléphones
flutter build apk --release --split-per-abi  # un APK par architecture, plus léger
```

- Sans `android/key.properties` (autre poste, collaborateur), la compilation de la version de publication s'arrête avec un message : elle n'est jamais signée avec la clé de débogage. Pour essayer l'appli, `flutter run` et `flutter build apk --debug` n'ont pas besoin de la clé.
- Ne commitez jamais `key.properties` ni la clé.
- Avant chaque nouvelle version, changez `version` dans `pubspec.yaml` (`1.3.1+9` → `1.3.2+10`) et `versionAppli` dans `lib/app/textes_accueil.dart` (`1.3.2`) : un test vérifie qu'elles s'accordent. Le numéro placé après le `+` doit toujours augmenter : Android refuse une mise à jour dont ce numéro est plus petit, et le Play Store un numéro déjà utilisé.

Avant chaque commit :

```bash
dart format .
flutter analyze   # aucun avertissement
flutter test      # tous les tests au vert
```

## Organisation du code

```
lib/
  app/        application, accueil, « À propos », licences, confidentialité
  theme/      couleurs, polices, thèmes jour et nuit
  calcul/     logique en Dart pur, sans Flutter, entièrement testée
  outils/     un dossier par outil : écrans et widgets propres (et `scenes_3d/`, le défi photo)
  fiches/     fiches par sujet (données + écran générique)
  commun/     composants partagés (jauge d'IL, curseurs, photos…)
  langues/    textes de l'interface, un fichier par langue (`app_fr.arb`, `app_en.arb`)
  natif/      canaux vers le code Kotlin (objectifs du téléphone, boussole, galerie)
assets/
  donnees/    tables, fiches et parcours en JSON ; textes à part (`_fr.json`)
  fonts/      polices intégrées et leurs licences
  images/     logo, photos d'illustration et images de synthèse (crédits dans images/LICENCE.md)
design/
  icone/      sources de l'icône et script de génération (Linux, bash + Chromium)
  polices/    script de la police de signes (Python, fonttools)
  scenes/     script des images du défi photo (Python, Blender 4.5) et sources
web/          page, icônes et démarrage de la version web
test/         un fichier de test par fichier de calcul, plus les tests d'écran
```

Quelques principes :
- Les calculs (exposition, optique, soleil, couleur, traitement d'image) sont en **Dart pur** et sont testés avant d'être branchés sur l'interface.
- Les traitements d'image lourds tournent dans un isolate (sur le web, après affichage de l'attente).
- Ce qui change sur le web passe par un paramètre `web` ou un import conditionnel : la version Android reste la version par défaut.
- Chaque outil et chaque fiche a un identifiant fixe (`lib/calcul/identifiants.dart`). L'ordre d'affichage est donné par une seule liste.
- Un nouveau texte de l'interface va dans `lib/langues/app_fr.arb`, avec une note s'il est ambigu hors contexte. Flutter en tire la classe `Textes` (`flutter gen-l10n`), non versionnée. Pour les tests d'écran, `AppliTest` remplace `MaterialApp`.
- Tout texte ajouté ou modifié en français se traduit dans la même PR : `app_en.arb` pour l'interface, `assets/donnees/fiches_sujets_en.json` et `parcours_en.json` pour les fiches et le parcours. `test/langues/traductions_test.dart` signale un texte manquant, un nombre ou une variable qui diffère.
- Aucun texte ne doit être coupé, même traduit ou en grande taille : `test/langues/langue_fictive_test.dart` affiche tous les écrans dans une langue fictive, aux mots plus longs de 40 %, en 360 dp de large, à 100 % et à 200 %. Un texte qui n'y tient pas passe par `MotsEntiers`, un libellé de pastille par `LibellePastille`.
- Les nombres sont mis en forme au même endroit (`lib/commun/format_nombres.dart`), selon la langue. En français : espaces insécables, « f/5.6 », « 1/125 s », « ISO 1 600 ».

## Contribuer

- Une branche par sujet : `feat/…`, `fix/…` ou `docs/…`. Jamais de commit direct sur `main`.
- Commits conventionnels en français : `feat: …`, `fix: …`, `test: …`, `docs: …`, `refactor: …`.
- Chaque branche fait l'objet d'une pull request vers `main`, relue et fusionnée par le mainteneur.
- Pas de nouvelle dépendance sans en discuter d'abord dans une issue.
- Fins de ligne LF (imposées par `.gitattributes`). Chemins avec `/`.

Pour un bug ou une idée, ouvrez une [issue](https://github.com/manubarnum/phanelie/issues).

## Reprendre l'application

Le code est libre : vous pouvez publier votre propre version, pour votre club ou pour vous.

1. **Éditeur** : dans `lib/app/editeur.dart`, mettez votre nom, votre adresse de contact, votre dépôt, votre domaine et votre hébergeur.
2. **Présentation** : dans `lib/langues/app_fr.arb` et `app_en.arb`, adaptez `aProposAssociation`, `aProposAssociationWeb`, `licencesMention`, `confidentialiteIntroAndroid` et `confidentialiteContact`, en citant toujours l'auteur d'origine.
3. **Identifiant Android** : dans `android/app/build.gradle.kts`, changez `applicationId`. Deux applications ne peuvent pas partager le même sur le Play Store.
4. **Confidentialité** : relisez toute la politique. Elle vous engage, et doit décrire ce que fait votre version.
5. **Photos** : remplacez les deux photos d'Emmanuel Enkirche, « tous droits réservés » (voir [assets/images/LICENCE.md](assets/images/LICENCE.md)).
6. **Licence** : gardez le fichier [LICENSE](LICENSE) et sa ligne de copyright, comme le demande la licence MIT.

## Soutenir

Les soutiens versés via [Buy Me a Coffee](https://buymeacoffee.com/manubarnum) vont à l'auteur, pas à l'association.

## Licences et crédits

- **Code** : licence [MIT](LICENSE). Une partie des outils reprend le code de l'application Spiphoto, sous la même licence.
- **Photos d'illustration** : photos **CC0** (domaine public) du [répertoire Photos de WordPress.org](https://wordpress.org/photos/), et quatre photos des fiches sous [licence Unsplash](https://unsplash.com/license). Leurs auteurs sont crédités sous chaque photo, dans la page « Licences » de l'application et dans [assets/images/LICENCE.md](assets/images/LICENCE.md). Ces photos ne sont pas couvertes par la licence MIT.
- **Image de synthèse** du défi photo : calculée avec Blender par [design/scenes/](design/scenes/), avec des objets et un décor **CC0** de [Poly Haven](https://polyhaven.com), dont les auteurs sont crédités aux mêmes endroits.
- **Villes d'Europe** (`assets/donnees/villes.json`) : données de [GeoNames](https://www.geonames.org), sous licence [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), triées et arrondies par `design/villes/villes.py`.
- **Polices** : Fraunces, Atkinson Hyperlegible Next, Atkinson Hyperlegible Mono et Caveat, ainsi qu'une petite police de signes tirée de Noto Sans Math, sous licence SIL Open Font License ([assets/fonts/licences/](assets/fonts/licences/)).
- **Nom, logo et identité de l'association Spiphoto** : ils ne sont pas couverts par la licence MIT, et leur usage dans un projet dérivé demande l'accord de l'association.
- Les licences des bibliothèques utilisées sont listées dans la page « Licences » de l'application.

Contact : contact@spiphoto.fr
