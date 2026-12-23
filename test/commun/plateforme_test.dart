import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/plateforme.dart';

void main() {
  // Vaut aussi dans Chrome : `flutter test --platform chrome`.
  test('même valeur que kIsWeb de Flutter', () => expect(surLeWeb, kIsWeb));
}
