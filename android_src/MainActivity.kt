// build_apk.sh bu faylni flutter create yaratgan MainActivity.kt o'rniga qo'yadi
// (package qatori avtomatik qo'shiladi)

import android.content.Context
import android.content.Intent
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "maktab/system")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "sdk" -> result.success(Build.VERSION.SDK_INT)
                    "locationOn" -> result.success(locationOn())
                    "openLocation" -> result.success(open(Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS)))
                    "openApp" -> result.success(
                        open(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", packageName, null)))
                    )
                    else -> result.notImplemented()
                }
            }
    }

    private fun open(i: Intent): Boolean = try {
        startActivity(i)
        true
    } catch (e: Exception) {
        false
    }

    // Android 12+ da Bluetooth qidiruvi uchun joylashuv shart emas
    @Suppress("DEPRECATION")
    private fun locationOn(): Boolean {
        if (Build.VERSION.SDK_INT >= 31) return true
        if (Build.VERSION.SDK_INT >= 28) {
            val lm = getSystemService(Context.LOCATION_SERVICE) as? LocationManager
            return lm?.isLocationEnabled == true
        }
        return try {
            Settings.Secure.getInt(contentResolver, Settings.Secure.LOCATION_MODE) != Settings.Secure.LOCATION_MODE_OFF
        } catch (e: Exception) {
            true
        }
    }
}
