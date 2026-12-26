import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'plateforme.dart';

/// Calculs commencés et pas encore finis : les captures d'écran attendent la
/// fin, qui échappe au temps simulé des tests.
@visibleForTesting
int calculsEnCours = 0;

/// Lance [calcul] sur [demande] dans un isolate.
///
/// Un navigateur n'a pas d'isolate : le calcul y bloque l'écran. On laisse
/// donc d'abord l'écran se dessiner, sinon l'indicateur d'attente ou le
/// curseur déplacé n'apparaîtrait qu'une fois le calcul fini.
Future<R> calculerSansFiger<M, R>(
  ComputeCallback<M, R> calcul,
  M demande, {
  bool web = surLeWeb,
}) async {
  calculsEnCours++;
  try {
    if (web) {
      // Deux images : la première se termine avant que le navigateur
      // l'affiche ; quand la deuxième commence, elle est à l'écran.
      await WidgetsBinding.instance.endOfFrame;
      await WidgetsBinding.instance.endOfFrame;
    }
    return await compute(calcul, demande);
  } finally {
    calculsEnCours--;
  }
}

/// Sur le web, repousse un calcul long à la fin du geste : le curseur se
/// figerait à chaque recalcul. Les calculs courts restent en direct.
///
/// La durée du dernier calcul décide, et non le réglage : elle dépend autant
/// de l'appareil que des réglages cumulés.
class PauseGeste {
  PauseGeste({this.web = surLeWeb});

  final bool web;

  /// Au-delà, le calcul attend la fin du geste.
  static const Duration seuil = Duration(milliseconds: 150);

  /// Sans nouveau réglage pendant ce temps, le geste est fini.
  static const Duration repos = Duration(milliseconds: 150);

  Duration _dernierCalcul = Duration.zero;
  int _reglages = 0;

  /// À appeler à chaque changement de réglage.
  void noterReglage() => _reglages++;

  /// À appeler après chaque calcul, avec sa durée.
  void noterCalcul(Duration duree) => _dernierCalcul = duree;

  /// Attend la fin du geste si le dernier calcul a été long.
  Future<void> attendre() async {
    if (!web || _dernierCalcul <= seuil) return;
    int vus;
    do {
      vus = _reglages;
      await Future<void>.delayed(repos);
    } while (vus != _reglages);
  }
}
