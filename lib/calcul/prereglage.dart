import 'balance_blancs.dart' show ModeBalanceBlancs;
import 'capteurs.dart' show CapteurId;
import 'developpement.dart' show EtapeDeveloppement;
import 'exposition.dart' show Exposition, ModeExposition, Reglage;
import 'mesure_lumiere.dart' show ModeMesureLumiere, SceneMesureId;
import 'mise_au_point.dart' show ModeCollimateurs;
import 'raw.dart' show EtapeRaw;

/// État d'ouverture d'un outil, demandé par une fiche ou une étape du
/// parcours. Tous les champs sont facultatifs : un champ absent laisse à
/// l'outil sa valeur habituelle.
class Prereglage {
  const Prereglage({
    this.ouverture,
    this.vitesse,
    this.iso,
    this.filtreNd,
    this.mode,
    this.verrouille,
    this.reference,
    this.capteur,
    this.focaleEqMm,
    this.distanceM,
    this.grossissement,
    this.faireLePointHyperfocale,
    this.sceneK,
    this.reglageK,
    this.modeBalanceBlancs,
    this.manches,
    this.etapeRaw,
    this.etapeDeveloppement,
    this.modeCollimateurs,
    this.modeMesureLumiere,
    this.sceneMesure,
  });

  /// Lit un préréglage ; les enums sont désignés par leur nom.
  ///
  /// Lève une [FormatException] si une valeur est d'un mauvais type ou si un
  /// nom est inconnu. Les bornes ne sont pas contrôlées ici.
  factory Prereglage.depuisJson(Map<String, dynamic> j) {
    final reference = _lire<Map<String, dynamic>>(j, 'reference');
    return Prereglage(
      ouverture: _lire(j, 'ouverture'),
      vitesse: _lire(j, 'vitesse'),
      iso: _lire(j, 'iso'),
      filtreNd: _lire(j, 'filtreNd'),
      mode: _lireEnum(j, 'mode', ModeExposition.values),
      verrouille: _lireEnum(j, 'verrouille', Reglage.values),
      reference: reference == null ? null : _exposition(reference),
      capteur: _lireEnum(j, 'capteur', CapteurId.values),
      focaleEqMm: _lire<num>(j, 'focaleEqMm')?.toDouble(),
      distanceM: _lire<num>(j, 'distanceM')?.toDouble(),
      grossissement: _lire<num>(j, 'grossissement')?.toDouble(),
      faireLePointHyperfocale: _lire(j, 'faireLePointHyperfocale'),
      sceneK: _lire(j, 'sceneK'),
      reglageK: _lire(j, 'reglageK'),
      modeBalanceBlancs: _lireEnum(
        j,
        'modeBalanceBlancs',
        ModeBalanceBlancs.values,
      ),
      manches: _lire(j, 'manches'),
      etapeRaw: _lireEnum(j, 'etapeRaw', EtapeRaw.values),
      etapeDeveloppement: _lireEnum(
        j,
        'etapeDeveloppement',
        EtapeDeveloppement.values,
      ),
      modeCollimateurs: _lireEnum(
        j,
        'modeCollimateurs',
        ModeCollimateurs.values,
      ),
      modeMesureLumiere: _lireEnum(
        j,
        'modeMesureLumiere',
        ModeMesureLumiere.values,
      ),
      sceneMesure: _lireEnum(j, 'sceneMesure', SceneMesureId.values),
    );
  }

  /// Index en tiers d'IL dans les tables de `exposition.dart`.
  final int? ouverture, vitesse, iso;

  /// Densité du filtre ND, en tiers d'IL.
  final int? filtreNd;

  final ModeExposition? mode;

  /// Réglage verrouillé en mode Équivalence.
  final Reglage? verrouille;

  /// Exposition de référence, si elle diffère des réglages de départ
  /// (mode Libre).
  final Exposition? reference;

  final CapteurId? capteur;

  /// Focale en mm, équivalent plein format.
  final double? focaleEqMm;

  /// Distance de mise au point, en mètres.
  final double? distanceM;

  /// Rapport image / sujet (mode macro) : 1 pour 1:1.
  final double? grossissement;

  /// Vrai pour faire le point à l'hyperfocale.
  final bool? faireLePointHyperfocale;

  /// Températures de couleur de la scène et du réglage, en kelvins.
  final int? sceneK, reglageK;

  final ModeBalanceBlancs? modeBalanceBlancs;

  /// Nombre de manches d'une partie du Défi (3 depuis le parcours).
  final int? manches;

  final EtapeRaw? etapeRaw;

  /// Étape d'ouverture de l'outil Développement.
  final EtapeDeveloppement? etapeDeveloppement;

  /// Mode d'ouverture de l'outil Collimateurs et mise au point.
  final ModeCollimateurs? modeCollimateurs;

  /// Mode d'ouverture de l'outil Mesure de la lumière.
  final ModeMesureLumiere? modeMesureLumiere;

  /// Première photo du Défi du même outil.
  final SceneMesureId? sceneMesure;
}

T? _lire<T extends Object>(Map<String, dynamic> j, String cle) {
  final Object? valeur = j[cle];
  if (valeur is T?) return valeur;
  throw FormatException('Préréglage : type inattendu pour « $cle »');
}

T? _lireEnum<T extends Enum>(
  Map<String, dynamic> j,
  String cle,
  List<T> valeurs,
) {
  final nom = _lire<String>(j, cle);
  if (nom == null) return null;
  for (final v in valeurs) {
    if (v.name == nom) return v;
  }
  throw FormatException('Préréglage : « $nom » inconnu pour « $cle »');
}

Exposition _exposition(Map<String, dynamic> j) {
  int requis(String cle) =>
      _lire<int>(j, cle) ??
      (throw FormatException('Préréglage : « $cle » absent de « reference »'));
  return Exposition(
    requis('ouverture'),
    requis('vitesse'),
    requis('iso'),
    _lire(j, 'filtreNd') ?? 0,
  );
}
