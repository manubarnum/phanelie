// Lecture faite une seule fois, sauf en cas d'échec. Dart pur.

/// Résultat d'une lecture (photo, données) gardé en mémoire. Un échec est
/// oublié : l'appel suivant relit, ce qui permet de « Réessayer ».
class LectureMemorisee<T> {
  LectureMemorisee(this._lire);

  final Future<T> Function() _lire;
  Future<T>? _lecture;

  /// Le même `Future` à chaque appel, tant que la lecture n'a pas échoué.
  Future<T> call() =>
      _lecture ??= Future.sync(_lire).catchError((Object e, StackTrace s) {
        _lecture = null;
        Error.throwWithStackTrace(e, s);
      });
}
