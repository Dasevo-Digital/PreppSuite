package de.dasevo.preppsuite

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.hardware.display.DisplayManager
import android.view.Display
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.math.sqrt

/**
 * Which way the phone is turned, for the arrow to a place (#532).
 *
 * The rotation vector, which the system fuses from the gyroscope, the
 * accelerometer and the magnetometer. It points to magnetic north and
 * knows nothing of a turned screen, so both go along with it: the
 * declination at the place, worked out on the device, and the display's
 * rotation. What is made of them is in `lib/core/compass.dart`, where it
 * can be tested.
 *
 * The magnetometer is asked beside it, for how well it is calibrated and
 * how strong the field around it is: in a car or beside steel that is what
 * gives a wrong direction away.
 *
 * The sensors run between `start` and `stop` and at no other time. No
 * permission is needed for them.
 */
class Compass(private val context: Context, messenger: BinaryMessenger) : SensorEventListener {
    private companion object {
        const val CHANNEL = "de.dasevo.preppsuite/compass"

        /**
         * Twenty readings a second. The rate asked for is only a wish: the
         * fused sensor of the emulator answers a hundred times a second,
         * whatever it is asked for.
         */
        const val INTERVAL_NANOS = 50_000_000L
    }

    private val channel = MethodChannel(messenger, CHANNEL)
    private val sensors = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private val displays = context.getSystemService(Context.DISPLAY_SERVICE) as DisplayManager

    /** The earth's field where the phone is, by the system's model. */
    private var earth: GeomagneticField? = null

    /** What the magnetometer said last: its status, and microtesla. */
    private var status: Int? = null
    private var field = 0.0

    /** When the last reading went out, on the sensor's clock. */
    private var sentAt = 0L

    init {
        channel.setMethodCallHandler { call, result -> handle(call, result) }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        stop()
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> {
                val latitude = call.argument<Double>("latitude")
                val longitude = call.argument<Double>("longitude")
                result.success(
                    latitude != null && longitude != null && start(latitude, longitude),
                )
            }
            "stop" -> {
                stop()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    /** False where the phone has no compass. */
    private fun start(latitude: Double, longitude: Double): Boolean {
        stop()
        val rotation = sensors.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR) ?: return false
        val magnetometer = sensors.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD) ?: return false
        earth =
            GeomagneticField(
                latitude.toFloat(),
                longitude.toFloat(),
                0f,
                System.currentTimeMillis(),
            )
        val runs =
            sensors.registerListener(this, magnetometer, SensorManager.SENSOR_DELAY_UI) &&
                sensors.registerListener(this, rotation, SensorManager.SENSOR_DELAY_UI)
        if (!runs) stop()
        return runs
    }

    private fun stop() {
        sensors.unregisterListener(this)
        earth = null
        status = null
        sentAt = 0L
    }

    override fun onSensorChanged(event: SensorEvent) {
        val values = event.values
        if (event.sensor.type == Sensor.TYPE_MAGNETIC_FIELD) {
            status = event.accuracy
            field = sqrt((0..2).sumOf { values[it].toDouble() * values[it] })
            return
        }
        val earth = earth ?: return
        val status = status ?: return
        if (event.timestamp - sentAt < INTERVAL_NANOS) return
        sentAt = event.timestamp
        // The fifth value is how far off the heading may be, and some
        // phones refuse a vector that still has it.
        val matrix = FloatArray(9)
        SensorManager.getRotationMatrixFromVector(matrix, values.copyOf(4))
        channel.invokeMethod(
            "heading",
            mapOf(
                "matrix" to matrix.map { it.toDouble() },
                "accuracy" to (values.getOrNull(4)?.toDouble() ?: -1.0),
                "declination" to earth.declination.toDouble(),
                "expectedField" to earth.fieldStrength / 1000.0,
                "field" to field,
                "status" to status,
                "rotation" to (displays.getDisplay(Display.DEFAULT_DISPLAY)?.rotation ?: 0),
            ),
        )
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
}
