// Tous les écrans de l'appli, dans chacun de leurs modes, pour les captures et
// le contrôle des langues.

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/format_nombres.dart';
import 'package:phanelie/app/ecran_a_propos.dart';
import 'package:phanelie/app/ecran_accueil.dart';
import 'package:phanelie/app/ecran_confidentialite.dart';
import 'package:phanelie/app/ecran_demarrage.dart';
import 'package:phanelie/app/langue_appli.dart';
import 'package:phanelie/app/licences.dart';
import 'package:phanelie/app/navigation.dart';
import 'package:phanelie/app/preferences_appli.dart';
import 'package:phanelie/app/signalement.dart';
import 'package:phanelie/calcul/balance_blancs.dart';
import 'package:phanelie/calcul/capteurs.dart';
import 'package:phanelie/calcul/developpement.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/fiches.dart';
import 'package:phanelie/calcul/identifiants.dart';
import 'package:phanelie/calcul/mesure_lumiere.dart';
import 'package:phanelie/calcul/mise_au_point.dart';
import 'package:phanelie/calcul/prereglage.dart';
import 'package:phanelie/calcul/prise_de_vue.dart';
import 'package:phanelie/calcul/raw.dart';
import 'package:phanelie/calcul/scenes_3d.dart';
import 'package:phanelie/commun/calcul_lourd.dart';
import 'package:phanelie/fiches/donnees_fiches.dart';
import 'package:phanelie/fiches/ecran_fiche_sujet.dart';
import 'package:phanelie/fiches/ecran_liste_fiches.dart';
import 'package:phanelie/calcul/boussole.dart';
import 'package:phanelie/outils/balance_blancs/ecran_balance_blancs.dart';
import 'package:phanelie/outils/balance_blancs/photo_balance_blancs.dart';
import 'package:phanelie/outils/balance_blancs/preferences_balance_blancs.dart';
import 'package:phanelie/outils/compression_jpeg/images_compression_jpeg.dart';
import 'package:phanelie/outils/developpement/photos_developpement.dart';
import 'package:phanelie/outils/mesure_lumiere/photo_mesure.dart';
import 'package:phanelie/outils/raw/extraits_raw.dart';
import 'package:phanelie/outils/retouche/photo_retouche.dart';
import 'package:phanelie/outils/exposition/preferences_exposition.dart';
import 'package:phanelie/outils/heure_doree/ecran_heure_doree.dart';
import 'package:phanelie/outils/heure_doree/service_lieu.dart';
import 'package:phanelie/outils/parcours/depot_progression.dart';
import 'package:phanelie/outils/parcours/donnees_parcours.dart';
import 'package:phanelie/outils/parcours/ecran_bilan_parcours.dart';
import 'package:phanelie/outils/parcours/ecran_decouverte.dart';
import 'package:phanelie/outils/parcours/ecran_etape_parcours.dart';
import 'package:phanelie/outils/parcours/ecran_parcours.dart';
import 'package:phanelie/outils/prise_de_vue/ecran_prise_de_vue.dart';
import 'package:phanelie/outils/profondeur_champ/preferences_profondeur_champ.dart';
import 'package:phanelie/outils/scenes_3d/ecran_scene.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'aide_widgets.dart';
import '../outils/prise_de_vue/ecran_prise_de_vue_test.dart'
    show FauxAtelier, FauxService, jpeg, reel;

import 'package:phanelie/outils/prise_de_vue/service_prise_de_vue.dart';

Stream<LectureBoussole> _sansBoussole({
  required double latitude,
  required double longitude,
}) => Stream.value(LectureBoussole.indisponible);

/// Chaque écran, dans chacun de ses modes.
Map<String, Widget Function()> ecrans(
  List<FicheSujet> fiches,
  DonneesParcours parcours,
) => {
  'accueil': () => const EcranAccueil(),
  'accueil-web': () => const EcranAccueil(web: true),
  'portes': () => EcranPortes(onDebuter: () {}, onExplorer: () {}),
  'a-propos': () => const EcranAPropos(),
  'a-propos-web': () => const EcranAPropos(web: true),
  'confidentialite': () => const EcranConfidentialite(),
  'confidentialite-web': () => const EcranConfidentialite(web: true),
  'licences': () => const LicensePage(),
  'fiches': () => EcranListeFiches(fiches: fiches),
  for (final f in fiches)
    'fiche-${f.id.name}': () => EcranFicheSujet(fiche: f, fiches: fiches),
  'parcours': () => EcranParcours(donnees: parcours, alea: Random(1)),
  'parcours-bilan': () => EcranBilanParcours(donnees: parcours),
  for (final e in parcours.etapes) ...{
    'parcours-${e.id.name}': () =>
        EcranEtapeParcours(donnees: parcours, etape: e, alea: Random(1)),
    for (var i = 0; i < e.decouvrir.length; i++)
      // Sans appareil photo, lumières tirées au hasard ni heure réelle : ces
      // trois outils sont relevés plus bas.
      if (!const {
        OutilId.priseDeVue,
        OutilId.balanceBlancs,
        OutilId.heureDoree,
      }.contains(e.decouvrir[i].outil))
        'parcours-${e.id.name}-$i': () => EcranDecouverte(etape: e, index: i),
  },
  for (final o in OutilId.values)
    if (!{
      OutilId.balanceBlancs,
      OutilId.heureDoree,
      OutilId.priseDeVue,
    }.contains(o))
      'outil-${o.name}': () => ecranOutil(o)!,
  for (final m in ModeExposition.values)
    'outil-exposition-${m.name}': () =>
        ecranOutil(OutilId.exposition, prereglage: Prereglage(mode: m))!,
  'outil-profondeurChamp-macro': () => ecranOutil(
    OutilId.profondeurChamp,
    prereglage: const Prereglage(grossissement: 1, focaleEqMm: 100),
  )!,
  for (final c in CapteurId.values)
    'outil-capteurs-${c.name}': () =>
        ecranOutil(OutilId.capteurs, prereglage: Prereglage(capteur: c))!,
  for (final m in ModeBalanceBlancs.values)
    'outil-balanceBlancs-${m.name}': () => EcranBalanceBlancs(
      prereglage: Prereglage(modeBalanceBlancs: m),
      hasard: Random(1),
    ),
  for (final e in EtapeRaw.values)
    'outil-raw-${e.name}': () =>
        ecranOutil(OutilId.raw, prereglage: Prereglage(etapeRaw: e))!,
  for (final m in ModeCollimateurs.values)
    'outil-collimateurs-${m.name}': () => ecranOutil(
      OutilId.collimateurs,
      prereglage: Prereglage(modeCollimateurs: m),
    )!,
  for (final s in SceneMesureId.values)
    'outil-mesureLumiere-${s.name}': () => ecranOutil(
      OutilId.mesureLumiere,
      prereglage: Prereglage(
        modeMesureLumiere: ModeMesureLumiere.defi,
        sceneMesure: s,
      ),
    )!,
  for (final e in EtapeDeveloppement.values)
    'outil-developpement-${e.name}': () => ecranOutil(
      OutilId.developpement,
      prereglage: Prereglage(etapeDeveloppement: e),
    )!,
  for (final s in SceneId.values) 'scene-${s.name}': () => EcranScene(scene: s),
  'signalement': () => const FenetreSignalement(ecran: 'ƒ/8'),
  for (final web in [false, true])
    'outil-heureDoree${web ? '-web' : ''}': () => EcranHeureDoree(
      horloge: () => DateTime(2026, 6, 21, 10),
      lectures: _sansBoussole,
      web: web,
    ),
  for (final e in EtatPriseDeVue.values)
    'outil-priseDeVue-${e.name}': () => EcranPriseDeVue(
      service: FauxService(
        e,
        photo: PhotoPrise(jpeg: jpeg(), reglages: reel()),
      ),
      atelier: FauxAtelier.new,
    ),
};

/// Sabliers restés affichés depuis le début de la capture.
int sabliers = 0;

/// Laisse finir les lectures, les calculs et les animations.
Future<void> stabiliser(WidgetTester tester) async {
  final attente = find.byWidgetPredicate(
    (w) => w is ProgressIndicator && w.value == null,
  );
  // Tours sans calcul ni sablier : le résultat s'affiche peu après la fin du
  // calcul, et peut en lancer un autre.
  var calmes = 0;
  for (var i = 0; ; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 150));
    final calme = calculsEnCours == 0 && attente.evaluate().isEmpty;
    calmes = calme ? calmes + 1 : 0;
    if (calmes == 5) break;
    if (i == 150) {
      sabliers++;
      break;
    }
  }
}

/// Lues ici une fois pour toutes : commencées dans le temps simulé d'une
/// capture, ces lectures gardées en mémoire n'aboutiraient plus dans les
/// suivantes.
Future<void> chargerDonnees({Langue langue = Langue.fr}) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await Future.wait<void>([
    chargerFiches(langue),
    chargerEtapes(langue),
    chargerScenes(),
    chargerPhotoMesure(),
    chargerPhotoBalanceBlancs(),
    chargerPhotoRetouche(),
    chargerPhotoDeveloppement(),
    chargerPhotoDeveloppement(grande: true),
    chargerImagesCompression(),
  ]);
}

/// Remet à zéro tout ce qu'un écran garde en mémoire.
void reinitialiser() {
  sabliers = 0;
  rootBundle.clear();
  SharedPreferences.setMockInitialValues({});
  PreferencesAppli.instance.reinitialiser();
  LangueAppli.instance.reinitialiser();
  telephoneEnFrancais();
  PreferencesBalanceBlancs.instance.reinitialiser();
  PreferencesExposition.instance.reinitialiser();
  PreferencesProfondeurChamp.instance.reinitialiser();
  ServiceLieu.instance.reinitialiser();
  DepotProgression.instance.reinitialiser();
  LicenseRegistry.reset();
  declarerLicenceAppli();
  declarerLicencesPhotos();
  declarerCreditsScenes();
  declarerLicenceVilles();
}
