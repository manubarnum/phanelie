import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phanelie/calcul/prise_de_vue.dart';
import 'package:phanelie/calcul/traitement_image.dart';
import 'package:phanelie/outils/prise_de_vue/detourage.dart';

/// Canal du plugin de détourage de ML Kit.
const canal = MethodChannel('google_mlkit_subject_segmentation');

/// ML Kit répond à la demande de détourage par une erreur de message
/// [message], comme le plugin Android (`result.error`).
void repondreParErreur(String message) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(canal, (appel) async {
        if (appel.method == 'vision#startSubjectSegmenter') {
          throw PlatformException(
            code: 'Subject segmentation failure!',
            message: message,
          );
        }
        return null;
      });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(canal, null),
  );

  final image = ImageRgb(8, 6, Uint8List(8 * 6 * 3));

  test('ML Kit attend son module : « indisponible »', () async {
    repondreParErreur(
      'Waiting for the subject segmentation optional module to be '
      'downloaded. Please wait.',
    );
    final d = await Detourage.detourer(image);
    expect(d.etat, EtatDetourage.indisponible);
    expect(d.masque, isNull);
  });

  test('autre erreur de ML Kit : « échec »', () async {
    // Par exemple, un constructeur retiré par R8 (APK 1.0.0).
    repondreParErreur(
      'Could not instantiate '
      'com.google.mlkit.common.internal.CommonComponentRegistrar',
    );
    final d = await Detourage.detourer(image);
    expect(d.etat, EtatDetourage.echec);
    expect(d.masque, isNull);
  });
}
