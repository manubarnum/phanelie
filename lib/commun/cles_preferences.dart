/// Clés des préférences enregistrées sur le téléphone (`shared_preferences`).
///
/// Convention : `<domaine>.<champ>`. Ne jamais renommer une clé publiée : la
/// valeur enregistrée serait perdue.
abstract final class ClesPreferences {
  /// `String` : nom d'une valeur de `Pas` (`unIL` par défaut).
  static const expositionPas = 'exposition.pas';

  /// `String` : nom d'un `CapteurId` (`apscNikon` par défaut).
  static const profondeurChampCapteur = 'profondeurChamp.capteur';

  /// `int` : meilleur score du Défi, en mireds (le plus bas).
  static const balanceBlancsMeilleurScoreDefi =
      'balanceBlancs.meilleurScoreDefi';

  /// `String` (JSON) : liste des lieux enregistrés.
  static const heureDoreeLieux = 'heureDoree.lieux';

  /// `String` (JSON) : dernier lieu utilisé.
  static const heureDoreeDernierLieu = 'heureDoree.dernierLieu';

  /// `String` (JSON) : progression du parcours, profil compris.
  static const parcoursProgression = 'parcours.progression';

  /// `bool` : les deux portes de l'accueil ont déjà été montrées.
  static const accueilPremierLancementFait = 'accueil.premierLancementFait';

  /// `String` : nom d'une valeur de `ChoixTheme` (`systeme` par défaut).
  static const themeChoix = 'theme.choix';

  /// `String` : code de la langue choisie (« de ») ; absente : comme le
  /// téléphone. Lue aussi par `web/index.html`. Android 13 et plus garde ce
  /// choix lui-même.
  static const langueChoix = 'langue.choix';

  /// `List<String>` : langues dont la mention « Traduction à relire » a été
  /// fermée sur l'accueil.
  static const langueMentionsFermees = 'langue.mentionsFermees';

  /// Toutes les clés, pour vérifier qu'elles restent distinctes.
  static const toutes = [
    expositionPas,
    profondeurChampCapteur,
    balanceBlancsMeilleurScoreDefi,
    heureDoreeLieux,
    heureDoreeDernierLieu,
    parcoursProgression,
    accueilPremierLancementFait,
    themeChoix,
    langueChoix,
    langueMentionsFermees,
  ];
}
