import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/commun/lecture_memorisee.dart';

void main() {
  test('lue une seule fois : le même Future à chaque appel', () async {
    var lectures = 0;
    final lecture = LectureMemorisee(() async => ++lectures);
    final premier = lecture();
    expect(identical(lecture(), premier), isTrue);
    expect(await premier, 1);
    expect(await lecture(), 1);
    expect(lectures, 1);
  });

  test('lecture en échec une fois : l’appel suivant relit', () async {
    var lectures = 0;
    final lecture = LectureMemorisee<int>(() async {
      if (++lectures == 1) throw const FormatException('photo illisible');
      return lectures;
    });
    await expectLater(lecture(), throwsFormatException);
    expect(await lecture(), 2);
    expect(await lecture(), 2);
    expect(lectures, 2);
  });

  test('échec levé avant tout Future : oublié aussi', () async {
    var lectures = 0;
    final lecture = LectureMemorisee<int>(() {
      if (++lectures == 1) throw StateError('mémoire pleine');
      return Future.value(lectures);
    });
    await expectLater(lecture(), throwsStateError);
    expect(await lecture(), 2);
  });
}
