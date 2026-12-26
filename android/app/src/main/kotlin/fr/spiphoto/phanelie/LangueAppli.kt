package fr.spiphoto.phanelie

import android.app.LocaleManager
import android.content.Context
import android.os.Build
import android.os.LocaleList
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Langue de l'appli, gardée par Android 13 et plus : la même que dans les
 * réglages du téléphone (Langues des applis). Avant, les deux méthodes
 * échouent avec le code ANCIEN_ANDROID, et l'appli garde le choix elle-même.
 */
class LangueAppli(private val context: Context) : MethodChannel.MethodCallHandler {

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.error("ANCIEN_ANDROID", "Android 13 ou plus requis", null)
            return
        }
        val gestionnaire = context.getSystemService(LocaleManager::class.java)
        when (call.method) {
            "lire" -> {
                val langues = gestionnaire.applicationLocales
                result.success(if (langues.isEmpty) "" else langues[0].language)
            }
            "choisir" -> {
                gestionnaire.applicationLocales =
                    LocaleList.forLanguageTags(call.argument<String>("code") ?: "")
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    companion object {
        const val CANAL = "fr.spiphoto.phanelie/langue"
    }
}
