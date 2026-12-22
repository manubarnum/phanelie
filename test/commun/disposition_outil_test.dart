import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/disposition_outil.dart';
import 'package:phanelie/theme/theme.dart';

import 'aide_widgets.dart';

Widget bloc(String nom) => SizedBox(height: 300, child: Text(nom));

Widget ecran({ThemeData? theme, double echelle = 1}) => MaterialApp(
  theme: theme ?? themeJour,
  builder: (context, enfant) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(echelle)),
    child: enfant!,
  ),
  home: Scaffold(
    body: DispositionOutil(
      gauche: [bloc('Jauge')],
      droite: [bloc('Ouverture'), bloc('Vitesse'), bloc('ISO')],
    ),
  ),
);

/// Photo carrée qui rétrécit si la hauteur manque, suivie de son crédit,
/// comme dans les outils.
Widget photo({VoidCallback? onCreation}) => Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    Flexible(
      child: Center(
        heightFactor: 1,
        child: AspectRatio(
          aspectRatio: 1,
          child: _Sonde(key: const Key('photo'), onCreation: onCreation),
        ),
      ),
    ),
    const Text('Crédit'),
  ],
);

Widget ecranFixe({int placeFixe = 0, Object? page, double echelle = 1}) =>
    MaterialApp(
      theme: themeJour,
      builder: (context, enfant) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(echelle)),
        child: enfant!,
      ),
      home: Scaffold(
        body: DispositionOutil(
          fixe: photo(),
          placeFixe: placeFixe,
          page: page,
          gauche: [bloc('Titre'), bloc('Légende')],
          droite: [bloc('Ouverture'), bloc('Vitesse'), bloc('ISO')],
        ),
      ),
    );

/// Dans la liste qui défile (la première sur deux colonnes).
bool dansLaListe(Finder f) => find
    .descendant(of: find.byType(ListView).first, matching: f)
    .evaluate()
    .isNotEmpty;

void taille(WidgetTester tester, Size s) {
  tester.view.physicalSize = s;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  for (final MapEntry(key: nom, value: theme) in themes.entries) {
    testWidgets('thème $nom : portrait, une seule colonne qui défile', (
      tester,
    ) async {
      taille(tester, const Size(360, 640));
      await tester.pumpWidget(ecran(theme: theme));
      expect(find.byType(ListView), findsOneWidget);
      // Les réglages suivent la jauge, en dessous.
      expect(
        tester.getTopLeft(find.text('Ouverture')).dy,
        greaterThan(tester.getTopLeft(find.text('Jauge')).dy),
      );
      await tester.scrollUntilVisible(find.text('ISO'), 200);
      expect(find.text('ISO'), findsOneWidget);
    });
  }

  testWidgets('paysage large : deux colonnes côte à côte', (tester) async {
    taille(tester, const Size(900, 400));
    await tester.pumpWidget(ecran());
    expect(find.byType(ListView), findsNWidgets(2));
    expect(
      tester.getTopLeft(find.text('Ouverture')).dx,
      greaterThanOrEqualTo(450),
    );
    expect(tester.getTopLeft(find.text('Jauge')).dx, lessThan(450));
  });

  testWidgets('tablette en portrait (largeur ≥ 600) : une colonne', (
    tester,
  ) async {
    taille(tester, const Size(800, 1200));
    await tester.pumpWidget(ecran());
    expect(find.byType(ListView), findsOneWidget);
  });

  testWidgets('paysage étroit (< 600) : une colonne', (tester) async {
    taille(tester, const Size(560, 320));
    await tester.pumpWidget(ecran());
    expect(find.byType(ListView), findsOneWidget);
  });

  group('image gardée en haut (fixe)', () {
    testWidgets('une colonne : hors de la liste, immobile au défilement', (
      tester,
    ) async {
      taille(tester, const Size(360, 780));
      await tester.pumpWidget(ecranFixe(placeFixe: 1));
      final image = find.byKey(const Key('photo'));
      expect(dansLaListe(image), isFalse);
      final avant = tester.getRect(image);
      // Les éléments de gauche défilent sous l'image, dans l'ordre.
      expect(
        tester.getTopLeft(find.text('Titre')).dy,
        greaterThan(avant.bottom),
      );
      await tester.scrollUntilVisible(find.text('ISO'), 200);
      await tester.pumpAndSettle();
      expect(find.text('ISO'), findsOneWidget);
      expect(tester.getRect(image), avant);
      expect(find.text('Crédit'), findsOneWidget);
    });

    testWidgets('55 % de la hauteur au plus : la photo rétrécit', (
      tester,
    ) async {
      // Une colonne (plus haut que large) ; photo carrée de 800 dp voulue.
      taille(tester, const Size(800, 1000));
      await tester.pumpWidget(ecranFixe());
      final image = tester.getRect(find.byKey(const Key('photo')));
      final credit = tester.getRect(find.text('Crédit'));
      expect(credit.bottom, lessThanOrEqualTo(1000 * partMaxFixe));
      expect(image.width, image.height);
      expect(image.height, lessThan(1000 * partMaxFixe));
      expect(image.center.dx, closeTo(400, 0.5));
      expect(
        tester.getTopLeft(find.byType(ListView)).dy,
        greaterThanOrEqualTo(credit.bottom),
      );
    });

    testWidgets('deux colonnes : dans celle de gauche, à sa place', (
      tester,
    ) async {
      taille(tester, const Size(900, 400));
      await tester.pumpWidget(ecranFixe(placeFixe: 1));
      final image = find.byKey(const Key('photo'));
      expect(find.byType(ListView), findsNWidgets(2));
      expect(dansLaListe(image), isTrue);
      expect(tester.getRect(image).right, lessThanOrEqualTo(450));
      expect(
        tester.getTopLeft(image).dy,
        greaterThan(tester.getTopLeft(find.text('Titre')).dy),
      );
      await tester.scrollUntilVisible(
        find.text('Légende'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        tester.getTopLeft(find.text('Légende')).dy,
        greaterThan(tester.getTopLeft(image).dy),
      );
    });

    testWidgets('hauteur de 350 dp : tout défile', (tester) async {
      taille(tester, const Size(360, 350));
      await tester.pumpWidget(ecranFixe());
      expect(find.byType(ListView), findsOneWidget);
      expect(dansLaListe(find.byKey(const Key('photo'))), isTrue);
    });

    testWidgets('nouvelle page : la liste revient en haut, l’image reste', (
      tester,
    ) async {
      taille(tester, const Size(360, 780));
      var creations = 0;
      Widget ecranPage(int page) => MaterialApp(
        home: Scaffold(
          body: DispositionOutil(
            page: page,
            fixe: photo(onCreation: () => creations++),
            gauche: [bloc('Titre $page')],
            droite: [bloc('Ouverture'), bloc('Vitesse'), bloc('ISO')],
          ),
        ),
      );
      double defilement() => tester
          .state<ScrollableState>(find.byType(Scrollable))
          .position
          .pixels;
      await tester.pumpWidget(ecranPage(1));
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(defilement(), greaterThan(0));
      await tester.pumpWidget(ecranPage(2));
      expect(defilement(), 0);
      expect(find.text('Titre 2'), findsOneWidget);
      expect(creations, 1);
    });

    testWidgets('petit écran, texte ×2 : aucun débordement', (tester) async {
      petitEcran(tester);
      await tester.pumpWidget(ecranFixe(echelle: 2));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('texte agrandi ×2 sur petit écran : aucun débordement', (
    tester,
  ) async {
    petitEcran(tester);
    await tester.pumpWidget(ecran(echelle: 2));
    expect(tester.takeException(), isNull);
  });
}

/// Contenu de la photo ; compte ses créations.
class _Sonde extends StatefulWidget {
  const _Sonde({super.key, this.onCreation});

  final VoidCallback? onCreation;

  @override
  State<_Sonde> createState() => _SondeState();
}

class _SondeState extends State<_Sonde> {
  @override
  void initState() {
    super.initState();
    widget.onCreation?.call();
  }

  @override
  Widget build(BuildContext context) => const ColoredBox(color: Colors.grey);
}
