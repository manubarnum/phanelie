package fr.spiphoto.phanelie

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Partage direct vers WhatsApp (outil Prise de vue). Les autres applis
 * passent par la feuille de partage du système (share_plus).
 *
 * Méthodes :
 * - « whatsappInstalle » → Boolean ;
 * - « partagerWhatsapp » {chemin, legende} : l'image, déposée par Dart dans
 *   le dossier « partage » du cache, est transmise par un FileProvider.
 *   Code NON_INSTALLE si WhatsApp manque : Dart se replie alors sur la
 *   feuille de partage.
 */
class Partage(private val activite: () -> Activity?) :
    MethodChannel.MethodCallHandler {

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val activity = activite()
        if (activity == null) {
            result.error("ECHEC", "Aucune activité", null)
            return
        }
        when (call.method) {
            "whatsappInstalle" -> result.success(installe(activity))
            "partagerWhatsapp" -> partager(activity, call, result)
            else -> result.notImplemented()
        }
    }

    private fun installe(activity: Activity): Boolean = try {
        activity.packageManager.getPackageInfo(WHATSAPP, 0)
        true
    } catch (e: PackageManager.NameNotFoundException) {
        false
    }

    private fun partager(
        activity: Activity,
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        val chemin = call.argument<String>("chemin")
        if (chemin == null) {
            result.error("ARGUMENTS", "Chemin manquant", null)
            return
        }
        if (!installe(activity)) {
            result.error("NON_INSTALLE", "WhatsApp absent", null)
            return
        }
        try {
            val uri = FileProvider.getUriForFile(
                activity, "${activity.packageName}.partage", File(chemin)
            )
            val intent = Intent(Intent.ACTION_SEND).apply {
                type = "image/jpeg"
                setPackage(WHATSAPP)
                putExtra(Intent.EXTRA_STREAM, uri)
                call.argument<String>("legende")?.let {
                    putExtra(Intent.EXTRA_TEXT, it)
                }
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            activity.startActivity(intent)
            result.success(null)
        } catch (e: ActivityNotFoundException) {
            result.error("NON_INSTALLE", e.message, null)
        } catch (e: Exception) {
            result.error("ECHEC", e.message, null)
        }
    }

    companion object {
        const val CANAL = "fr.spiphoto.phanelie/partage"
        private const val WHATSAPP = "com.whatsapp"
    }
}
