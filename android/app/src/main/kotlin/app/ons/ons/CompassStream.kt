package app.ons.ons

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.SystemClock
import android.view.Surface
import android.view.WindowManager
import io.flutter.plugin.common.EventChannel

/**
 * بوصلة القبلة: تقرأ حساس دوران الجهاز المدمج (مقياس المغناطيسية + التسارع
 * + الجيروسكوب) وتحوّل الاتجاه المغناطيسي إلى الشمال الجغرافي الحقيقي
 * بإضافة الانحراف المغناطيسي لموقع المستخدم (نموذج المغناطيسية العالمي).
 *
 * وتقرأ مقياس المغناطيسية نفسه للحكم على صحة الاتجاه: حساس الدوران المدمج
 * لا يبلّغ في أكثر الأجهزة عن حاجته إلى المعايرة، ولا عن غطاء مغناطيسي أو معدن قريب.
 */
class CompassStream(private val context: Context) : EventChannel.StreamHandler, SensorEventListener {
    private val sm = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private var sink: EventChannel.EventSink? = null
    private var sensor: Sensor? = null
    private var declination = 0f
    // ‎-١ ما لم يبلّغ الجهاز عن حالة المعايرة.
    private var status = -1
    // شدة المجال المقيسة (بعد التنعيم) والمتوقعة في موقع المستخدم، بالميكروتسلا.
    private var field = -1.0
    private var expectedField = -1.0
    private var lastSent = 0L
    private val rot = FloatArray(9)
    private val out = FloatArray(9)
    private val orient = FloatArray(3)

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        sink = events
        val args = arguments as? Map<*, *>
        val lat = (args?.get("lat") as? Number)?.toFloat()
        val lng = (args?.get("lng") as? Number)?.toFloat()
        if (lat != null && lng != null) {
            val g = GeomagneticField(lat, lng, 0f, System.currentTimeMillis())
            declination = g.declination
            expectedField = g.fieldStrength / 1000.0
        }
        sensor = sm.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
            ?: sm.getDefaultSensor(Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR)
        if (sensor == null) {
            events?.error("no_sensor", "لا يوجد حساس بوصلة في هذا الجهاز", null)
            return
        }
        status = -1
        field = -1.0
        sm.registerListener(this, sensor, SensorManager.SENSOR_DELAY_GAME)
        sm.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)?.let {
            sm.registerListener(this, it, SensorManager.SENSOR_DELAY_UI)
        }
    }

    override fun onCancel(arguments: Any?) {
        sm.unregisterListener(this)
        sink = null
    }

    override fun onAccuracyChanged(s: Sensor?, accuracy: Int) {
        if (s?.type == Sensor.TYPE_MAGNETIC_FIELD) status = accuracy
    }

    @Suppress("DEPRECATION")
    private fun displayRotation(): Int =
        (context.getSystemService(Context.WINDOW_SERVICE) as WindowManager).defaultDisplay.rotation

    override fun onSensorChanged(e: SensorEvent) {
        if (e.sensor.type == Sensor.TYPE_MAGNETIC_FIELD) {
            status = e.accuracy
            val (x, y, z) = e.values
            val f = Math.sqrt((x * x + y * y + z * z).toDouble())
            field = if (field < 0) f else field + (f - field) * 0.1
            return
        }
        val now = SystemClock.elapsedRealtime()
        if (now - lastSent < 33) return // نحو ٣٠ قراءة في الثانية تكفي لحركة ناعمة
        lastSent = now

        SensorManager.getRotationMatrixFromVector(rot, e.values)
        // الجوال قائم (شبه عمودي): نأخذ اتجاه ظهر الجوال بدل أعلاه.
        val upright = Math.abs(rot[8]) < 0.5f
        if (upright) {
            SensorManager.remapCoordinateSystem(rot, SensorManager.AXIS_X, SensorManager.AXIS_Z, out)
        } else {
            when (displayRotation()) {
                Surface.ROTATION_90 -> SensorManager.remapCoordinateSystem(rot, SensorManager.AXIS_Y, SensorManager.AXIS_MINUS_X, out)
                Surface.ROTATION_180 -> SensorManager.remapCoordinateSystem(rot, SensorManager.AXIS_MINUS_X, SensorManager.AXIS_MINUS_Y, out)
                Surface.ROTATION_270 -> SensorManager.remapCoordinateSystem(rot, SensorManager.AXIS_MINUS_Y, SensorManager.AXIS_X, out)
                else -> System.arraycopy(rot, 0, out, 0, 9)
            }
        }
        SensorManager.getOrientation(out, orient)
        var heading = Math.toDegrees(orient[0].toDouble()) + declination
        heading = ((heading % 360) + 360) % 360

        // تقدير الخطأ بالدرجات إن وفّره الحساس.
        val accDeg = if (e.values.size > 4 && e.values[4] >= 0) Math.toDegrees(e.values[4].toDouble()) else -1.0

        sink?.success(
            mapOf(
                "heading" to heading,
                "accuracy" to accDeg,
                "status" to status,
                "declination" to declination.toDouble(),
                "upright" to upright,
                "field" to field,
                "expectedField" to expectedField,
            )
        )
    }
}
