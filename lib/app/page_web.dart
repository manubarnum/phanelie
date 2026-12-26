// Page web qui contient l'appli. Même API que `page_io.dart`.

import 'dart:js_interop';

const String _parametre = 'langue';

/// Langue demandée par l'adresse de la page (`?langue=de`).
String? langueDeLAdresse() => Uri.base.queryParameters[_parametre];

/// Retire la langue de l'adresse : un choix fait dans l'appli la remplace,
/// aussi quand la page est rechargée.
void retirerLangueDeLAdresse() {
  final adresse = Uri.base;
  if (!adresse.queryParameters.containsKey(_parametre)) return;
  final autres = {...adresse.queryParameters}..remove(_parametre);
  // `?` seul si plus rien ne reste : `Uri` ne sait pas l'enlever.
  final nouvelle = '${adresse.replace(queryParameters: autres)}'.replaceFirst(
    RegExp(r'\?(?=#|$)'),
    '',
  );
  // L'état de l'historique est celui de Flutter : le garder.
  _historique.replaceState(_historique.state, '', nouvelle);
}

@JS('history')
external _Historique get _historique;

extension type _Historique(JSObject _) implements JSObject {
  external JSAny? get state;
  external void replaceState(JSAny? etat, String titre, String adresse);
}
