package vn.linh.app

import android.Manifest
import android.annotation.SuppressLint
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "guard/screen")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "folder" -> result.success(GuardService.folder(this))
                    "running" -> result.success(GuardService.running)
                    "start" -> {
                        if (Build.VERSION.SDK_INT >= 33) {
                            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1)
                        }
                        GuardService.start(this)
                        result.success(null)
                    }
                    "stop" -> {
                        GuardService.quit(this)
                        result.success(null)
                    }
                    "exempt" -> result.success(
                        getSystemService(PowerManager::class.java)
                            .isIgnoringBatteryOptimizations(packageName),
                    )
                    "maker" -> result.success(Build.MANUFACTURER)
                    "appSettings" -> {
                        startActivity(
                            Intent(
                                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                Uri.parse("package:$packageName"),
                            ),
                        )
                        result.success(null)
                    }
                    "askExempt" -> {
                        askExempt()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @SuppressLint("BatteryLife") // sideloaded, not on the Play Store
    private fun askExempt() = startActivity(
        Intent(
            Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
            Uri.parse("package:$packageName"),
        ),
    )
}
