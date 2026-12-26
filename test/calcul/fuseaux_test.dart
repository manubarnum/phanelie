import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/fuseaux.dart';
import 'package:phanelie/calcul/soleil.dart';

void main() {
  int heures(String fuseau, DateTime instant) =>
      fuseaux[fuseau]!.decalage(instant).inHours;

  test('heure d’été : 1 h UTC, derniers dimanches de mars et d’octobre', () {
    // 2026 : 29 mars et 25 octobre. 2027 : 28 mars et 31 octobre.
    for (final (avant, h1, h2) in [
      (DateTime.utc(2026, 3, 29, 0, 59), 1, 2),
      (DateTime.utc(2026, 10, 25, 0, 59), 2, 1),
      (DateTime.utc(2027, 3, 28, 0, 59), 1, 2),
      (DateTime.utc(2027, 10, 31, 0, 59), 2, 1),
    ]) {
      expect(heures('Europe/Paris', avant), h1);
      expect(heures('Europe/Paris', avant.add(const Duration(minutes: 1))), h2);
    }
  });

  test('pays sans heure d’été', () {
    for (final (f, h) in [
      ('Atlantic/Reykjavik', 0),
      ('Europe/Istanbul', 3),
      ('Europe/Moscow', 3),
    ]) {
      expect(heures(f, DateTime.utc(2027)), h);
      expect(heures(f, DateTime.utc(2027, 7)), h);
    }
  });

  group('écart avec le téléphone', () {
    Lieu ville(String fuseau) => Lieu('X', 50, 0, pays: 'XX', fuseau: fuseau);
    int? ecart(Lieu l, DateTime midi, int telephone) => ecartHeure(
      l,
      midi,
      decalageTelephone: Duration(hours: telephone),
    )?.inHours;
    final hiver = DateTime.utc(2027, 1, 10, 11);
    final ete = DateTime.utc(2027, 7, 10, 10);

    test('depuis Paris : Londres, Lisbonne, Athènes, que la longitude ne '
        'signalait pas', () {
      for (final (f, longitude, attendu) in [
        ('Europe/London', -0.13, -1),
        ('Europe/Lisbon', -9.13, -1),
        ('Europe/Athens', 23.73, 1),
        ('Europe/Madrid', -3.70, 0),
      ]) {
        expect(ecart(ville(f), hiver, 1), attendu, reason: f);
        expect(ecart(ville(f), ete, 2), attendu, reason: f);
        expect(
          autreFuseauProbable(longitude, const Duration(hours: 1)),
          isFalse,
        );
      }
      // Sans heure d'été, l'écart change avec la saison.
      expect(ecart(ville('Atlantic/Reykjavik'), hiver, 1), -1);
      expect(ecart(ville('Atlantic/Reykjavik'), ete, 2), -2);
    });

    test('commune de métropole : heure de Paris ; outre-mer et position : '
        'inconnu', () {
      expect(ecart(lieuParDefaut, hiver, 1), 0);
      expect(ecart(lieuParDefaut, hiver, 0), 1);
      const saintDenis = Lieu('Saint-Denis', -20.9, 55.4, codePostal: '97400');
      expect(ecart(saintDenis, hiver, 1), isNull);
      expect(ecart(Lieu.position(48.8, 2.3), hiver, 1), isNull);
      expect(ecart(ville('Inconnu/Inconnu'), hiver, 1), isNull);
    });
  });
}
