import 'genere/textes.dart';

/// Où en est la traduction d'une langue, noté avec ses textes
/// (`langueEtat`).
enum EtatLangue {
  /// Le français, dont les autres langues sont traduites.
  origine('origine'),

  /// Traduction complète, pas encore relue par une personne dont c'est la
  /// langue : l'appli le dit.
  aRelire('a_relire'),

  relue('relue');

  const EtatLangue(this.code);

  /// Valeur de `langueEtat`.
  final String code;
}

extension EtatTextes on Textes {
  EtatLangue get etat => EtatLangue.values.firstWhere(
    (e) => e.code == langueEtat,
    // Valeur inconnue (refusée par les tests) : la plus prudente.
    orElse: () => EtatLangue.aRelire,
  );

  /// Vrai pour une traduction : ses erreurs se signalent depuis chaque écran.
  bool get signalable => etat != EtatLangue.origine;
}
