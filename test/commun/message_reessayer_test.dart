import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/message_reessayer.dart';

import 'aide_widgets.dart';

void main() {
  testWidgets('message annoncé seul, bouton « Réessayer » à part', (
    tester,
  ) async {
    final semantique = tester.ensureSemantics();
    var essais = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: themes['jour'],
        home: Scaffold(
          body: MessageReessayer(
            message: messagePhotoIllisible,
            onReessayer: () => essais++,
          ),
        ),
      ),
    );
    expect(
      tester.getSemantics(find.text(messagePhotoIllisible)),
      isSemantics(label: messagePhotoIllisible, isLiveRegion: true),
    );
    expect(
      tester.getSemantics(find.text('Réessayer')),
      isSemantics(isButton: true, hasTapAction: true, isLiveRegion: false),
    );
    await tester.tap(find.text('Réessayer'));
    expect(essais, 1);
    semantique.dispose();
  });
}
