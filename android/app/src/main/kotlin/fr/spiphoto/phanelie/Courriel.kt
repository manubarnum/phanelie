package fr.spiphoto.phanelie

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Ouvre l'application d'e-mail sur un message déjà rempli (adresse `mailto:`) :
 * l'utilisateur le relit et l'envoie lui-même. Échoue avec le code
 * AUCUNE_APPLICATION si le téléphone n'en a pas.
 */
class Courriel(private val activite: Activity) : MethodChannel.MethodCallHandler {

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "ecrire") {
            result.notImplemented()
            return
        }
        val adresse = Uri.parse(call.argument<String>("adresse") ?: "")
        if (adresse.scheme != "mailto") {
            result.error("ADRESSE", "Adresse mailto: attendue", null)
            return
        }
        try {
            activite.startActivity(Intent(Intent.ACTION_SENDTO, adresse))
            result.success(null)
        } catch (e: ActivityNotFoundException) {
            result.error("AUCUNE_APPLICATION", e.message, null)
        }
    }

    companion object {
        const val CANAL = "fr.spiphoto.phanelie/courriel"
    }
}
