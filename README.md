# Phanélie – révéler l'image

Application Android gratuite pour **apprendre à se servir de son reflex** : exposition, netteté, lumière, couleur, composition, puis développement des photos. Chaque notion se manipule plutôt qu'elle ne se lit : curseurs, simulations, avant / après, petits défis.

Phanélie est développée bénévolement pour l'association photo [Spiphoto](https://www.spiphoto.fr), sous licence [MIT](LICENSE). Elle fonctionne **hors ligne, sans compte et sans publicité**.

> **État** : en développement. L'application n'est pas encore publiée sur le Play Store.

## Contenu

**Dix outils, en trois rubriques**

| Rubrique | Outils |
|---|---|
| **Comprendre** | Exposition · Profondeur de champ · Capteurs et focales · Balance des blancs · Du capteur à l'image (RAW) |
| **Sur le terrain** | Heure dorée et heure bleue · Cadrage et composition · Prise de vue |
| **Post-production** | Développer un RAW · Retouches élémentaires |

**Par sujet** : neuf fiches (portrait, paysage, sport et action, animaux, macro, nuit et étoiles, architecture, photo de rue, filé et pose longue). Chacune donne les réglages de départ et les pièges à éviter, et ouvre les outils avec ces réglages.

**Premiers pas** : un parcours guidé pour débutant, en étapes et en petits quiz, avec une version pour reflex et une pour téléphone.

L'interface est en français, avec un thème jour et un thème nuit. Elle est pensée pour l'accessibilité : TalkBack, taille de texte du système, zones tactiles d'au moins 48 dp, et aucun état signalé par la seule couleur.

## Vie privée

- Aucun compte, aucune publicité, aucune statistique d'usage collectée par l'application.
- Seules deux fonctions utilisent le réseau :
  - la recherche de commune de l'outil Heure dorée, par la Géoplateforme de l'IGN ;
  - le téléchargement unique, par les services Google Play, du modèle de détourage ML Kit de l'outil Prise de vue. L'analyse se fait sur le téléphone. ML Kit peut toutefois envoyer à Google des données de diagnostic et de performances, sans les photos.
- Autorisations demandées :
  - position **approximative** (Heure dorée) ;
  - appareil photo (Prise de vue) ;
  - accès à Internet.
  
  Les photos prises ne quittent le téléphone que si vous les partagez.

La politique de confidentialité complète est dans l'application (« À propos »).

## Compiler et lancer

Prérequis : [Flutter](https://docs.flutter.dev/get-started/install) (canal stable, Dart 3.13 ou plus) et le SDK Android.

```bash
flutter pub get
flutter run                  # sur un téléphone branché ou un émulateur
flutter build apk --release  # APK dans build/app/outputs/flutter-apk/
```

Ces commandes sont les mêmes sous Linux, macOS et Windows.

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
  outils/     un dossier par outil : écrans et widgets propres
  fiches/     fiches par sujet (données + écran générique)
  commun/     composants partagés (jauge d'IL, curseurs, photos…)
  natif/      canaux vers le code Kotlin (objectifs du téléphone, boussole, galerie)
assets/
  donnees/    tables, fiches et parcours en JSON
  fonts/      polices intégrées et leurs licences
  images/     logo et photos d'illustration (crédits dans images/LICENCE.md)
design/
  icone/      sources de l'icône et script de génération (Linux, bash + Chromium)
test/         un fichier de test par fichier de calcul, plus les tests d'écran
```

Quelques principes :
- Les calculs (exposition, optique, soleil, couleur, traitement d'image) sont en **Dart pur** et sont testés avant d'être branchés sur l'interface.
- Les traitements d'image lourds tournent dans un isolate.
- Chaque outil et chaque fiche a un identifiant fixe (`lib/calcul/identifiants.dart`). L'ordre d'affichage est donné par une seule liste.
- Les nombres sont mis en forme par une seule fonction (`lib/commun/`) : espaces insécables, « f/5.6 », « 1/125 s », « ISO 1 600 ».

## Contribuer

- Une branche par sujet : `feat/…`, `fix/…` ou `docs/…`. Jamais de commit direct sur `main`.
- Commits conventionnels en français : `feat: …`, `fix: …`, `test: …`, `docs: …`, `refactor: …`.
- Chaque branche fait l'objet d'une pull request vers `main`, relue et fusionnée par le mainteneur.
- Pas de nouvelle dépendance sans en discuter d'abord dans une issue.
- Fins de ligne LF (imposées par `.gitattributes`). Chemins avec `/`.

Pour un bug ou une idée, ouvrez une [issue](https://github.com/manubarnum/phanelie/issues).

## Licences et crédits

- **Code** : licence [MIT](LICENSE). Une partie des outils reprend le code de l'application Spiphoto, sous la même licence.
- **Photos d'illustration** : photos **CC0** (domaine public) du [répertoire Photos de WordPress.org](https://wordpress.org/photos/). Leurs auteurs sont crédités sous chaque photo, dans la page « Licences » de l'application et dans [assets/images/LICENCE.md](assets/images/LICENCE.md). Ces photos ne sont pas couvertes par la licence MIT.
- **Polices** : Fraunces, Atkinson Hyperlegible Next, Atkinson Hyperlegible Mono et Caveat, sous licence SIL Open Font License ([assets/fonts/licences/](assets/fonts/licences/)).
- **Nom, logo et identité de l'association Spiphoto** : ils ne sont pas couverts par la licence MIT, et leur usage dans un projet dérivé demande l'accord de l'association.
- Les licences des bibliothèques utilisées sont listées dans la page « Licences » de l'application.

Contact : contact@spiphoto.fr
