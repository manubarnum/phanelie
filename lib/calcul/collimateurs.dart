// Collimateurs du viseur (outils 11 et 12). Dart pur : aucun import Flutter.
//
// Conventions :
// - les positions sont des parts du cadre (0 à 1), origine en haut à gauche,
//   y vers le BAS ;
// - un collimateur est désigné par son index dans [collimateurs] ;
// - la disposition est propre à l'appli, pas celle d'un boîtier précis. Les
//   écarts sont les mêmes sur les deux axes : elle sert aussi à un cadre
//   vertical.

/// Un collimateur : sa place dans le cadre et son nom.
class Collimateur {
  const Collimateur(this.x, this.y, this.nom);

  /// Place du centre, en parts de la largeur et de la hauteur du cadre.
  final double x, y;

  /// Nom de la position (« haut gauche »), lu par TalkBack.
  final String nom;
}

/// Les neuf collimateurs, en losange : de haut en bas, puis de gauche à
/// droite.
const List<Collimateur> collimateurs = [
  Collimateur(0.50, 0.27, 'haut'),
  Collimateur(0.385, 0.385, 'haut gauche'),
  Collimateur(0.615, 0.385, 'haut droite'),
  Collimateur(0.27, 0.50, 'gauche'),
  Collimateur(0.50, 0.50, 'centre'),
  Collimateur(0.73, 0.50, 'droite'),
  Collimateur(0.385, 0.615, 'bas gauche'),
  Collimateur(0.615, 0.615, 'bas droite'),
  Collimateur(0.50, 0.73, 'bas'),
];

/// Index du collimateur central.
const int collimateurCentral = 4;

/// Écart entre deux voisins, sur chaque axe.
const double _ecartVoisins = 0.115;

/// Index du collimateur le plus proche du point ([x], [y]), donné en parts du
/// cadre. À égalité, le plus petit index.
///
/// [rapport] = largeur / hauteur du cadre : il ramène les deux axes à la même
/// échelle, pour mesurer la distance telle qu'on la voit.
int collimateurProche(double x, double y, double rapport) {
  var meilleur = 0;
  var distanceMin = double.infinity;
  for (final (i, c) in collimateurs.indexed) {
    final dx = (c.x - x) * rapport;
    final dy = c.y - y;
    final distance = dx * dx + dy * dy;
    if (distance < distanceMin) {
      distanceMin = distance;
      meilleur = i;
    }
  }
  return meilleur;
}

/// Le collimateur [i] et ses voisins directs, en diagonale dans le losange.
Set<int> zoneAutour(int i) {
  final centre = collimateurs[i];
  bool voisin(double a, double b) => (a - b).abs() <= _ecartVoisins + 1e-9;
  return {
    for (final (j, c) in collimateurs.indexed)
      if (voisin(c.x, centre.x) && voisin(c.y, centre.y)) j,
  };
}
