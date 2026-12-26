package fr.spiphoto.phanelie

import android.os.Build
import android.view.Surface
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private var boussole: Boussole? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        boussole = Boussole(applicationContext) { rotationEcran() }.also {
            EventChannel(
                flutterEngine.dartExecutor.binaryMessenger,
                Boussole.CANAL,
            ).setStreamHandler(it)
        }
        val messager = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messager, Galerie.CANAL)
            .setMethodCallHandler(Galerie(applicationContext))
        MethodChannel(messager, Objectifs.CANAL)
            .setMethodCallHandler(Objectifs(applicationContext))
        MethodChannel(messager, LangueAppli.CANAL)
            .setMethodCallHandler(LangueAppli(applicationContext))
        MethodChannel(messager, Courriel.CANAL)
            .setMethodCallHandler(Courriel(this))
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        boussole?.arreter()
        boussole = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    /** Orientation de l'écran, lue par la boussole à chaque mesure. */
    private fun rotationEcran(): Int =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            display?.rotation ?: Surface.ROTATION_0
        } else {
            @Suppress("DEPRECATION")
            windowManager.defaultDisplay.rotation
        }
}
