package fr.spiphoto.phanelie

import android.content.ContentValues
import android.content.Context
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Enregistrement d'une image de l'outil Prise de vue dans la galerie, par
 * MediaStore (dossier Images/Phanelie) : aucune permission de stockage à
 * partir d'Android 10. Avant, l'enregistrement est refusé avec le code
 * ANCIEN_ANDROID (le partage reste possible).
 */
class Galerie(private val context: Context) : MethodChannel.MethodCallHandler {

    private val principal = Handler(Looper.getMainLooper())

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "enregistrer") {
            result.notImplemented()
            return
        }
        val octets = call.argument<ByteArray>("octets")
        val nom = call.argument<String>("nom")
        if (octets == null || nom == null) {
            result.error("ARGUMENTS", "Octets ou nom manquants", null)
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            result.error("ANCIEN_ANDROID", "Android 10 ou plus requis", null)
            return
        }
        // Écriture hors du fil principal ; réponse sur le fil principal.
        Thread {
            try {
                enregistrer(octets, nom)
                principal.post { result.success(null) }
            } catch (e: Exception) {
                principal.post { result.error("ECHEC", e.message, null) }
            }
        }.start()
    }

    private fun enregistrer(octets: ByteArray, nom: String) {
        val resolver = context.contentResolver
        val valeurs = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, nom)
            put(MediaStore.Images.Media.MIME_TYPE, "image/jpeg")
            put(
                MediaStore.Images.Media.RELATIVE_PATH,
                "${Environment.DIRECTORY_PICTURES}/$DOSSIER",
            )
            // Invisible des autres applis tant que l'écriture n'est pas finie.
            put(MediaStore.Images.Media.IS_PENDING, 1)
        }
        val uri = resolver.insert(
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI, valeurs
        ) ?: throw IllegalStateException("Insertion refusée")
        try {
            resolver.openOutputStream(uri)?.use { it.write(octets) }
                ?: throw IllegalStateException("Écriture impossible")
            valeurs.clear()
            valeurs.put(MediaStore.Images.Media.IS_PENDING, 0)
            resolver.update(uri, valeurs, null, null)
        } catch (e: Exception) {
            resolver.delete(uri, null, null)
            throw e
        }
    }

    companion object {
        const val CANAL = "fr.spiphoto.phanelie/galerie"
        const val DOSSIER = "Phanelie"
    }
}
