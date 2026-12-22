package fr.spiphoto.phanelie

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.SystemClock
import android.view.Surface
import io.flutter.plugin.common.EventChannel
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.sin

/**
 * Boussole de l'outil Heure dorée : cap du téléphone (degrés depuis le nord
 * géographique, vers l'est) envoyé à Flutter par l'EventChannel [CANAL].
 *
 * Le capteur donne le nord magnétique. Flutter passe le lieu choisi en
 * arguments de l'écoute ({"latitude", "longitude"}) ; sa déclinaison
 * magnétique ([GeomagneticField], modèle mondial fourni par Android) est
 * ajoutée au cap. Sans lieu, le cap reste magnétique.
 *
 * Capteur TYPE_ROTATION_VECTOR (fusion accéléromètre, gyroscope,
 * magnétomètre) ; le magnétomètre est aussi écouté pour sa seule précision
 * (étalonnage). Les capteurs ne tournent que pendant l'écoute côté Flutter :
 * l'écran l'arrête quand il n'est pas affiché.
 *
 * Cap : direction du haut de l'écran quand le téléphone est à plat, du dos
 * (objectif) quand il est tenu debout ; les deux projections horizontales
 * pointent dans la même direction, le passage de l'une à l'autre est donc
 * continu. L'orientation de l'écran (paysage) est prise en compte.
 *
 * Événements : {"disponible": false} sans capteur, sinon
 * {"disponible": true, "cap": Double, "precision": Int (0 à 3)}.
 */
class Boussole(
    context: Context,
    private val rotationEcran: () -> Int,
) : EventChannel.StreamHandler, SensorEventListener {

    private val capteurs =
        context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private val rotation: Sensor? =
        capteurs.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
    private val magnetometre: Sensor? =
        capteurs.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)

    private var sortie: EventChannel.EventSink? = null
    private val matrice = FloatArray(9)

    // Lissage sur le cercle : moyenne glissante du sinus et du cosinus.
    private var sinLisse = 0.0
    private var cosLisse = 0.0
    private var premiere = true

    private var precision = SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM
    private var dernierePrecision = -1
    private var dernierEnvoi = 0L
    private var dernierCap = Double.NaN

    // Déclinaison magnétique du lieu, en degrés, positive vers l'est.
    private var declinaison = 0.0

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sortie = events
        if (rotation == null || magnetometre == null) {
            events.success(mapOf("disponible" to false))
            return
        }
        declinaison = declinaisonDuLieu(arguments)
        premiere = true
        dernierCap = Double.NaN
        dernierePrecision = -1
        // Capteur qui ne démarre pas : signalé, sinon la carte attendrait
        // sans fin (« Lecture de la boussole… »).
        if (!capteurs.registerListener(
                this, rotation, SensorManager.SENSOR_DELAY_UI
            )
        ) {
            events.success(mapOf("disponible" to false))
            return
        }
        // Le magnétomètre ne sert qu'à la précision : sans lui, elle reste
        // « moyenne ».
        capteurs.registerListener(
            this, magnetometre, SensorManager.SENSOR_DELAY_NORMAL
        )
    }

    override fun onCancel(arguments: Any?) = arreter()

    /** Déclinaison au lieu passé par Flutter ; 0 sans lieu lisible. */
    private fun declinaisonDuLieu(arguments: Any?): Double {
        val lieu = arguments as? Map<*, *> ?: return 0.0
        val latitude = (lieu["latitude"] as? Number)?.toFloat() ?: return 0.0
        val longitude = (lieu["longitude"] as? Number)?.toFloat() ?: return 0.0
        return GeomagneticField(
            latitude, longitude, 0f, System.currentTimeMillis()
        ).declination.toDouble()
    }

    /** Coupe les capteurs (fin d'écoute ou moteur détruit). */
    fun arreter() {
        capteurs.unregisterListener(this)
        sortie = null
    }

    override fun onAccuracyChanged(sensor: Sensor, accuracy: Int) {
        if (sensor.type == Sensor.TYPE_MAGNETIC_FIELD) precision = accuracy
    }

    override fun onSensorChanged(event: SensorEvent) {
        when (event.sensor.type) {
            Sensor.TYPE_MAGNETIC_FIELD -> {
                precision = event.accuracy
                return
            }
            Sensor.TYPE_ROTATION_VECTOR -> Unit
            else -> return
        }

        SensorManager.getRotationMatrixFromVector(matrice, event.values)
        // Colonnes de la matrice : axes du téléphone (X droite, Y haut,
        // Z vers l'utilisateur) dans le repère (est, nord, ciel). Haut de
        // l'écran selon sa rotation : en ROTATION_90, l'appareil est tourné
        // d'un quart de tour à gauche et son bord droit (+X) est en haut.
        val (hautX, hautY) = when (rotationEcran()) {
            Surface.ROTATION_90 -> Pair(matrice[0], matrice[3])
            Surface.ROTATION_180 -> Pair(-matrice[1], -matrice[4])
            Surface.ROTATION_270 -> Pair(-matrice[0], -matrice[3])
            else -> Pair(matrice[1], matrice[4])
        }
        // Dos du téléphone (−Z).
        val dosX = -matrice[2]
        val dosY = -matrice[5]
        val (est, nord) =
            if (hypot(hautX.toDouble(), hautY.toDouble()) >=
                hypot(dosX.toDouble(), dosY.toDouble())
            ) Pair(hautX, hautY) else Pair(dosX, dosY)
        val angle = atan2(est.toDouble(), nord.toDouble())

        if (premiere) {
            sinLisse = sin(angle)
            cosLisse = cos(angle)
            premiere = false
        } else {
            sinLisse += LISSAGE * (sin(angle) - sinLisse)
            cosLisse += LISSAGE * (cos(angle) - cosLisse)
        }
        val cap = (
            Math.toDegrees(atan2(sinLisse, cosLisse)) + declinaison + 360.0
        ) % 360.0

        // Au plus 20 envois par seconde, et seulement si le cap a bougé ou
        // si la précision a changé (fin d'étalonnage, même immobile).
        val maintenant = SystemClock.elapsedRealtime()
        val ecart = if (dernierCap.isNaN()) 360.0
        else abs(((cap - dernierCap + 540.0) % 360.0) - 180.0)
        val precisionChangee = precision != dernierePrecision
        if (maintenant - dernierEnvoi < 50) return
        if (ecart < 0.3 && !precisionChangee) return
        dernierEnvoi = maintenant
        dernierCap = cap
        dernierePrecision = precision
        sortie?.success(
            mapOf("disponible" to true, "cap" to cap, "precision" to precision)
        )
    }

    companion object {
        const val CANAL = "fr.spiphoto.phanelie/boussole"
        private const val LISSAGE = 0.15
    }
}
