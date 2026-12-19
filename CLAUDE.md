# CLAUDE.md — Phanélie

## Le projet
- **Phanélie – révéler l'image** : appli Flutter pour **apprendre à se servir de son reflex** (exposition, netteté, lumière).
- Développée **bénévolement pour l'association Spiphoto** (décision du 14/12/2026), dépôt **public**, licence **MIT**. Appli gratuite, sans monétisation.
- Le temps passé est compté dans le journal de bénévolat (skill `journal-temps-spiphoto` : ajouter ce dépôt à ses sources).
- Publication sur le **compte Play Store de l'association** (décision du 15/12/2026, avec le soutien du bureau).
- Android d'abord (téléphone). Pas de version TV.
- **Hors ligne, sans compte, sans Firebase.** Seules exceptions réseau : la recherche de commune de l'outil Heure dorée (Géoplateforme IGN, `data.geopf.fr`) et le téléchargement unique, par les services Google Play, du modèle ML Kit de détourage (outil Prise de vue).

## Documents de référence — dépôt privé `spiphoto-site`, dossier `docs-appli/phanelie/`
Les documents de travail sont rédigés dans le projet Claude « Appli Photo » (chat), puis déposés dans le **dépôt privé `manubarnum/spiphoto-site`, sous-dossier `docs-appli/phanelie/`** (le dossier `docs-appli/` lui-même contient les documents de l'appli Spiphoto). Ils ne sont **pas copiés** dans ce dépôt public.
- Accès : clone de `spiphoto-site` placé à côté de ce dépôt → `../spiphoto-site/docs-appli/phanelie/` (chemin relatif, à adapter au poste). Si le dossier est introuvable, le demander plutôt que de deviner.
- **Mise à jour autorisée** : Claude Code peut modifier les documents de `docs-appli/phanelie/` pour les garder à jour (décisions, état d'avancement). Dans `spiphoto-site`, suivre aussi la skill `workflow-git-collaboratif` (branche `docs/…`, commit conventionnel, jamais de push sur `main`) ; ne toucher à rien d'autre que `docs-appli/phanelie/` (les documents de l'appli Spiphoto, directement dans `docs-appli/`, restent en lecture seule).
- Après une mise à jour, la **signaler** à Emmanuel pour qu'il reporte le changement dans le projet Claude « Appli Photo ».
- Les documents des étapes **déjà codées dans `spiphoto_app`** sont directement dans `docs-appli/` (onglet Outils : Exposition, Profondeur de champ, Heure dorée, Prise de vue…) : les lire avant de reprendre le code correspondant.
- Ne pas recopier le contenu de ces documents dans ce dépôt public (commentaires et documentation compris), sauf accord.
- `docs-appli/phanelie/outils-reference.md` : les 10 outils en trois rubriques (*Comprendre*, *Sur le terrain*, *Post-production*), leurs calculs, tests et écrans, et les évolutions validées (filtre ND, mode macro). Principe : interactivité autant que possible.
- `docs-appli/phanelie/fiches-sujets.md` : rubrique « Par sujet », 9 fiches (avec la section « Sur votre boîtier » pour les modes scène) et leur modèle de données.
- `docs-appli/phanelie/charte-graphique.md` : nom, thèmes jour et nuit, palette, polices, composants (dont histogramme, avant/après, grille), icône.
- `docs-appli/phanelie/parcours-guide.md` : parcours « Premiers pas » pour débutant (12 étapes, 3 niveaux, version reflex ou téléphone).
- `docs-appli/phanelie/quiz-parcours.md` : les 37 questions du parcours (brouillon à valider).
- Lire le document concerné **avant** de commencer un outil, une fiche ou une étape du parcours.
- En cas de doute ou de contradiction entre ce fichier et ces documents : **demander**.
- Une décision prise pendant le développement se reporte dans ce `CLAUDE.md` (règles de travail) ou dans le document concerné de `docs-appli/phanelie/` (contenu des outils), et se signale à Emmanuel.

## Préparation du codage — `docs-appli/phanelie/impl/`
Produite en amont par l'API Claude (script `docs-appli/phanelie/preparation/`), pour économiser les tokens de Claude Code :
- `impl/glossaire.md` : noms des enums, classes, fichiers, widgets, clés JSON. **À respecter.**
- `impl/plans/outil-NN-*.md` : plan d'implémentation de chaque outil (fichiers, API, étapes, tests avec valeurs attendues, critères d'acceptation).
- `impl/donnees/*.json` : tables partagées, fiches sujets, parcours et quiz, déjà convertis (emplacement dans l'appli : `assets/donnees/` ou constantes Dart, À DÉCIDER à l'étape 0).
- `impl/code/` : **brouillons** du code de calcul et de ses tests. Les relire, les copier dans `lib/calcul/` et `test/calcul/`, puis `flutter analyze` et `flutter test` ; corriger plutôt que réécrire.
- `impl/controles/<fichier>/rapport.md` : contrôle croisé de chaque brouillon. **Appliquer ses corrections** (éléments remplaçants complets) au brouillon avant `flutter test`.
- `impl/plans/fiches-sujets.md` et `impl/plans/parcours-guide.md` : plans de la rubrique « Par sujet » et du parcours.
- `impl/reprise-spiphoto-app.md` : à produire plus tard ; servira à l'étape 4 (écrans, natif, Prise de vue).
- `impl/revue-spiphoto-app.md` : points à corriger lors de la reprise du code Spiphoto.
- `impl/relecture.md` : remarques de relecture des documents.

Règles d'économie :
- Pour un outil, lire **son plan** (et le glossaire) ; n'ouvrir le document de référence que pour un point que le plan ne couvre pas.
- Ne pas relire tout le projet à chaque session ; ne pas recalculer des valeurs déjà fournies dans un plan (les vérifier par les tests).
- Si un plan ou un brouillon contient `À DÉCIDER`, demander avant de coder ce point.

## Façon de travailler
- **Étape par étape** : à la fin de chaque étape, résumer puis attendre validation.
- Modifications minimales et ciblées ; expliquer brièvement le « pourquoi » d'un changement non évident.
- **Aucune nouvelle dépendance sans accord.**
- Réseau avec `HttpClient` de `dart:io` (pas le paquet `http`) ; fichiers temporaires dans `Directory.systemTemp` (pas `path_provider`).
- Demander avant toute action irréversible (suppression, push, migration).
- La logique de calcul s'écrit en **Dart pur** (aucun import Flutter), avec ses tests, **avant** l'interface.

## Git
- Branches `feat/…` et `fix/…` : une branche = un sujet.
- Commits conventionnels en français (`feat: …`, `fix: …`, `test: …`, `docs: …`, `refactor: …`).
- Suivre la skill `workflow-git-collaboratif` : jamais de push sur `main`, jamais de force-push, une branche = un sujet, PR validée et fusionnée par Emmanuel (pas de second collaborateur sur ce projet, décision du 16/12/2026).

## Commandes
```bash
flutter pub get
dart format .
flutter analyze        # aucun avertissement nouveau
flutter test           # vert avant chaque commit
flutter run
```
- Signaler toute commande propre à un OS (bash ou PowerShell) : Emmanuel travaille sous Linux et Windows.

## Multi-plateforme
- Fins de ligne : LF dans le dépôt, imposé par `.gitattributes`.
- Chemins avec `/`, jamais de chemin absolu dans le code.

## Structure proposée (à valider à l'étape 0)
```
lib/
  main.dart
  app/            # MaterialApp, routes, choix du thème
  theme/          # couleurs, polices, ThemeData jour/nuit, ThemeExtension
  calcul/         # Dart pur : exposition, profondeur_champ, capteurs, soleil, balance_blancs, raw, composition, developpement, retouche, parcours
  outils/         # un dossier par outil : écrans et widgets propres à l'outil
  fiches/         # données des fiches sujets + écran générique
  commun/         # composants partagés : jauge d'IL, curseur gradué, cartes, annotation
  natif/          # canaux Kotlin (MethodChannel / EventChannel)
test/
  calcul/         # un fichier de test par fichier de calcul
assets/
  fonts/          # polices intégrées
  images/         # photos de référence (droits à vérifier : photos d'Emmanuel ou du club avec accord)
```
- Identifiants : chaque outil a un **identifiant fixe** (enum) ; l'ordre et les rubriques d'affichage sont dans **une seule liste**.
- Identifiant d'application : `fr.spiphoto.phanelie` (domaine de l'association `phanelie.spiphoto.fr`, décision du 15/12/2026) ; `flutter create --org fr.spiphoto --project-name phanelie`.
- **Photos intégrées** (outils 3, 4, 5, 7, 9, 10) : pendant le développement, images de substitution générées par le code (dégradés, mires, formes simples) dans les tests et les écrans. Avant publication : liste des photos définitives (photos d'Emmanuel ou du club, avec l'accord des auteurs) et saisie des coordonnées propres à chaque photo (point d'intérêt, développement de référence).

## Décisions techniques clés
- **Exposition en index de tiers d'IL**, jamais à partir des valeurs affichées (3 crans = 1 IL). Tables et conventions de signe dans `outils-reference.md`.
- **Filtre ND** compté en tiers d'IL dans le calcul d'exposition.
- **Profondeur de champ** : formules de l'optique mince, N exact (√2 par IL), cercle de confusion 0,030 mm ÷ coefficient du capteur ; **mode macro** par grossissement.
- **Une seule table de capteurs** partagée par les outils 2 et 3.
- **Fiches sujets = données** (constantes Dart ou JSON) affichées par un écran générique ; leurs préréglages réutilisent les index de l'outil Exposition et sont testés.
- Traitements d'image lourds dans un isolate (`compute`).
- Permissions au strict minimum : localisation approximative (outil 6), appareil photo (outil 8, Prise de vue), `INTERNET` (recherche de commune, modèle ML Kit).

## Charte graphique (résumé)
- Couleurs de Spiphoto (19/12/2026) : thème jour « carnet » (papier `#F7F3EC`, encre `#1C1E0F`, accent mauve `#7A5579`) ; thème nuit « chambre noire » (fond `#0D0E09`, texte `#F2EFE8`, accent mauve clair `#B08AB0`) ; boutons principaux olive `#4B5A22`, texte crème. Bascule selon le réglage du téléphone.
- Polices intégrées en assets (pas de téléchargement au lancement) : Fraunces (titres), Atkinson Hyperlegible Next (textes), Atkinson Hyperlegible Mono (valeurs), Caveat (annotations).
- Un état n'est jamais signalé par la couleur seule ; zones tactiles ≥ 48 dp ; libellés pour TalkBack ; respecter la taille de texte du système.

## Textes
- Interface en français ; accents et espaces insécables (« 1/3 d'IL », « f/8 », « 1/125 s »).
- Nombres : séparateur des milliers = espace fine insécable (U+202F) dès 1 000 (« ISO 1 600 », « 1 000 K ») ; ouverture avec un point, notation des objectifs (« f/1.8 », « f/5.6 ») ; une seule fonction de mise en forme, dans `lib/commun/`, utilisée partout.

## Licence
- Licence du dépôt : **MIT**, comme `spiphoto_app` dont les outils sont repris : son `LICENSE` reprend la mention de copyright d'origine.
- Licences des dépendances et des polices (SIL OFL) listées dans la page « Licences » de l'appli (`LicenseRegistry`).
- Usage du nom, du logo et des photos de l'association : à convenir avec le bureau.

## Ordre de travail
0. Repérage, accès à `../spiphoto-site/docs-appli/phanelie/` et validation de la structure.
1. Squelette Flutter, thèmes jour/nuit, polices, `LICENSE` MIT.
2. Intégration du code de calcul à partir des brouillons de `impl/code/` et de leurs rapports de contrôle.
3. Composants partagés (jauge d'IL, curseur gradué, cartes).
4. Portage des outils faits (Exposition, Profondeur de champ, Heure dorée, Prise de vue), puis outils 3, 4 et 5.
5. Rubrique « Par sujet », outil 7 (Cadrage et composition, placé avant la Prise de vue).
5 bis. Rubrique « Post-production » (outils 9 et 10).
5 ter. Parcours guidé « Premiers pas » (`parcours.dart` : étapes en données, conditions de réussite testées, progression locale).
6. Accueil, « À propos », licences, politique de confidentialité.
7. Publication sur le compte Play Store de l'association (tests avec les adhérents), puis production.
