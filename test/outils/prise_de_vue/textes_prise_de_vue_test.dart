import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/exposition.dart';
import 'package:phanelie/calcul/prise_de_vue.dart';
import 'package:phanelie/outils/prise_de_vue/textes_prise_de_vue.dart';

import '../../commun/aide_widgets.dart';

const ins = '\u00A0';
const fine = '\u202F';
const moins = '\u2212';

/// Gluon après la barre de « f/8 » : pas de retour à la ligne.
const gluon = '\u2060';
const zonesBrulees =
    'Les zones déjà brûlées sur la photo restent sans détail$ins: une vraie '
    'photo moins exposée les garderait.';
const traineesVives =
    'Une vraie pose longue garde des traînées de lumière plus vives '
    '(phares, lampadaires)$ins: les images du viseur écrêtent les lumières '
    'fortes.';

ParametresSimulation parametres({
  int ecart = 0,
  int images = 1,
  bool plafonnee = false,
  bool nonSimulable = false,
  double flou = 0,
  double dureeImageS = dureeImageFluxS,
}) => ParametresSimulation(
  ecartEnTiers: ecart,
  images: images,
  rafalePlafonnee: plafonnee,
  vitesseNonSimulable: nonSimulable,
  rayonFlou: flou,
  grain: 0,
  dureeImageS: dureeImageS,
);

void main() {
  final reel = ReglagesPhoto(ouverture: 1.8, dureeS: 1 / 50, iso: 1250);
  const choisie = Exposition(15, 15, 6);

  test('réglages réels : « f/1.8 », milliers, virgule', () {
    expect(ouvertureReelle(1.8), 'f/1.8');
    expect(ouvertureReelle(8), 'f/8');
    expect(dureeReelle(textes, 1 / 4000), '1/4000${ins}s');
    expect(dureeReelle(textes, 0.5), '0,5${ins}s');
    expect(dureeReelle(textes, 2), '2${ins}s');
    expect(isoReel(textes, 1250), 'ISO${ins}1${fine}250');
    expect(
      libelleReglagesPhoto(textes, reel),
      'f/${gluon}1.8 · 1/50${ins}s · ISO${ins}1${fine}250',
    );
  });

  test('écart avec la photo', () {
    expect(
      libelleEcartPhoto(textes, 3),
      '+1${ins}IL$ins: plus claire que la photo',
    );
    expect(
      libelleEcartPhoto(textes, -2),
      '${moins}2/3${ins}IL$ins: plus sombre que la photo',
    );
    expect(libelleEcartPhoto(textes, 0), 'Même exposition que la photo');
  });

  test('aucune remarque pour une simulation sans effet', () {
    expect(
      remarquesSimulation(
        textes,
        parametres(),
        reel: reel,
        choisie: choisie,
        images: 1,
      ),
      isEmpty,
    );
  });

  test('exposition baissée : les zones brûlées restent sans détail', () {
    List<String> pour(int ecart) => remarquesSimulation(
      textes,
      parametres(ecart: ecart),
      reel: reel,
      choisie: choisie,
      images: 1,
    );
    expect(pour(-2), [zonesBrulees]);
    expect(pour(0), isEmpty);
    expect(pour(2), isEmpty);
  });

  test('ISO en butée', () {
    final haut = remarquesSimulation(
      textes,
      parametres(ecart: -4),
      reel: reel,
      choisie: Exposition(15, 15, Reglage.iso.indexMax),
      images: 1,
    );
    expect(haut, hasLength(2));
    expect(haut.first, startsWith('ISO au maximum$ins: il manque 1${ins}IL'));
    expect(haut.last, zonesBrulees);
    final bas = remarquesSimulation(
      textes,
      parametres(ecart: 3),
      reel: reel,
      choisie: const Exposition(15, 15, 0),
      images: 1,
    );
    expect(bas.single, startsWith('ISO au minimum$ins: 1${ins}IL de lumière'));
  });

  test('détourage', () {
    List<String> avec(EtatDetourage? e) => remarquesSimulation(
      textes,
      parametres(flou: 0.01),
      reel: reel,
      choisie: choisie,
      images: 1,
      detourage: e,
    );
    expect(avec(null).single, 'Détourage du sujet…');
    expect(
      avec(EtatDetourage.sujet).single,
      'Flou de l’arrière-plan simulé comme sur un appareil plein format, en '
      'portrait serré. Un reflex APS-C en donne un peu moins, et le '
      'téléphone presque pas.',
    );
    expect(avec(EtatDetourage.aucunSujet).single, startsWith('Aucun sujet'));
    // Le module à télécharger n'est cité que si ML Kit l'attend.
    expect(
      avec(EtatDetourage.indisponible).single,
      'Détourage indisponible pour l’instant (module Google téléchargé à la '
      'première utilisation, réseau requis)$ins: le flou de l’arrière-plan '
      'n’est pas simulé.',
    );
    expect(
      avec(EtatDetourage.echec).single,
      'Le détourage n’a pas fonctionné$ins: le flou de l’arrière-plan n’est '
      'pas simulé.',
    );
  });

  test('vitesse et pose longue', () {
    expect(
      remarquesSimulation(
        textes,
        parametres(nonSimulable: true),
        reel: reel,
        choisie: choisie,
        images: 1,
      ).single,
      startsWith('Plus rapide que la photo (1/50${ins}s)'),
    );
    expect(
      remarquesSimulation(
        textes,
        parametres(images: 16),
        reel: reel,
        choisie: choisie,
        images: 1,
      ).single,
      contains('ne fournit pas les images du viseur'),
    );
    expect(
      remarquesSimulation(
        textes,
        parametres(images: 16, plafonnee: true),
        reel: reel,
        choisie: choisie,
        images: 16,
      ),
      [
        'Pose longue simulée sur 0,5${ins}s au plus (16 images du viseur).',
        traineesVives,
      ],
    );
    // Pose choisie (1/30 s) plus longue que la photo (1/50 s), mais d'une
    // seule image du viseur : rien ne change, l'écran le dit (E7).
    expect(
      remarquesSimulation(
        textes,
        parametres(),
        reel: reel,
        choisie: const Exposition(2, 21, 9),
        images: 1,
      ),
      ['Trop court pour être simulé$ins: essayez 1/15${ins}s ou plus long.'],
    );
    // Même vitesse que la photo : aucune remarque.
    expect(
      remarquesSimulation(
        textes,
        parametres(),
        reel: reel,
        choisie: const Exposition(2, 19, 9),
        images: 1,
      ),
      isEmpty,
    );
    // Téléphone lent, 0,1 s par image mesurée : 16 images couvrent 1,6 s.
    expect(
      remarquesSimulation(
        textes,
        parametres(images: 16, plafonnee: true, dureeImageS: 0.1),
        reel: reel,
        choisie: choisie,
        images: 16,
      ).first,
      'Pose longue simulée sur 1,6${ins}s au plus (16 images du viseur).',
    );
    // Pose longue simulée sans plafond : seule la remarque des traînées.
    expect(
      remarquesSimulation(
        textes,
        parametres(images: 8),
        reel: reel,
        choisie: choisie,
        images: 8,
      ).single,
      traineesVives,
    );
    // Pas de pose longue : pas de remarque sur les traînées.
    expect(
      remarquesSimulation(
        textes,
        parametres(images: 1),
        reel: reel,
        choisie: choisie,
        images: 1,
      ),
      isEmpty,
    );
  });

  test('filtre ND repris du calculateur', () {
    expect(texteFiltreNd(textes, 9), contains('ND8'));
    expect(texteFiltreNd(textes, 9), contains('repris du calculateur'));
  });

  test('origine des réglages', () {
    expect(
      texteOrigine(textes, OrigineReglages.calculateur),
      contains('calculateur'),
    );
    expect(
      texteOrigine(textes, OrigineReglages.profondeur),
      contains('profondeur de champ'),
    );
    expect(
      texteOrigine(textes, OrigineReglages.fiche),
      'Réglage repris de la fiche, ISO ajusté à l’exposition de la photo.',
    );
  });

  test('aucun « SPIPHOTO » ni « f/1,8 » dans les textes', () {
    final tous = [
      textes.pdvReglagesInconnus,
      ...remarquesSimulation(
        textes,
        parametres(ecart: -4, nonSimulable: true, flou: 0.01, images: 16),
        reel: reel,
        choisie: Exposition(15, 15, Reglage.iso.indexMax),
        images: 4,
        detourage: EtatDetourage.indisponible,
      ),
      for (final o in OrigineReglages.values) texteOrigine(textes, o),
    ];
    for (final t in tous) {
      expect(t, isNot(contains('SPIPHOTO')));
      expect(t, isNot(contains('f/1,8')));
    }
  });

  test('états de l’appareil photo', () {
    expect(messageEtatPriseDeVue(textes, EtatPriseDeVue.prete), isNull);
    expect(messageEtatPriseDeVue(textes, EtatPriseDeVue.ouverture), isNull);
    expect(messageEtatPriseDeVue(textes, EtatPriseDeVue.fermee), isNull);
    expect(
      messageEtatPriseDeVue(textes, EtatPriseDeVue.refusee),
      contains('Applications › Phanélie › Autorisations'),
    );
    expect(
      messageEtatPriseDeVue(textes, EtatPriseDeVue.aucuneCamera),
      isNotNull,
    );
    expect(messageEtatPriseDeVue(textes, EtatPriseDeVue.erreur), isNotNull);
  });

  test('enregistrement', () {
    expect(
      messageEnregistrement(textes, ResultatEnregistrement.enregistre),
      'Simulation enregistrée dans la galerie (Images › Phanelie).',
    );
    expect(
      messageEnregistrement(
        textes,
        ResultatEnregistrement.enregistre,
        photo: true,
      ),
      'Photo enregistrée dans la galerie (Images › Phanelie).',
    );
    expect(
      messageEnregistrement(textes, ResultatEnregistrement.enregistre),
      contains('Images › Phanelie'),
    );
    expect(
      messageEnregistrement(textes, ResultatEnregistrement.ancienAndroid),
      contains('Android 10'),
    );
    expect(
      messageEnregistrement(textes, ResultatEnregistrement.echec),
      contains('Réessayez'),
    );
    expect(textes.pdvRemarqueCadre, contains('\u00A0:'));
  });
}
