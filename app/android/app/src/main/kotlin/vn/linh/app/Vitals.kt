package vn.linh.app

import android.app.ActivityManager
import android.app.ApplicationExitInfo
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.BatteryManager
import android.os.Build
import android.os.Debug
import android.os.PowerManager

object Vitals {
    private const val SEEN = "exitsSeen"

    fun read(context: Context): Map<String, Any?> {
        val battery = context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val level = battery?.getIntExtra(BatteryManager.EXTRA_LEVEL, 0) ?: 0
        val scale = battery?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
        val power = context.getSystemService(PowerManager::class.java)
        return mapOf(
            "at" to System.currentTimeMillis(),
            "battery" to level * 100 / maxOf(scale, 1),
            "charging" to ((battery?.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) ?: 0) != 0),
            "heat" to battery?.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, 0)?.div(10.0),
            "net" to net(context),
            "saver" to power.isPowerSaveMode,
            "dozing" to power.isDeviceIdleMode,
            "exempt" to power.isIgnoringBatteryOptimizations(context.packageName),
            "memory" to (Debug.getPss() / 1024).toInt(),
            "starts" to GuardService.starts(context),
            "exits" to exits(context),
        )
    }

    private fun net(context: Context): String {
        val manager = context.getSystemService(ConnectivityManager::class.java)
        val now = manager.getNetworkCapabilities(manager.activeNetwork) ?: return "none"
        return when {
            now.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "wifi"
            now.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "mobile"
            else -> "other"
        }
    }

    private fun exits(context: Context): List<Map<String, Any?>> {
        if (Build.VERSION.SDK_INT < 30) return emptyList()
        val memory = GuardService.memory(context)
        val seen = memory.getLong(SEEN, 0)
        val fresh = context.getSystemService(ActivityManager::class.java)
            .getHistoricalProcessExitReasons(context.packageName, 0, 10)
            .filter { it.timestamp > seen }
            .sortedBy { it.timestamp }
        if (fresh.isEmpty()) return emptyList()
        memory.edit().putLong(SEEN, fresh.last().timestamp).apply()
        return fresh.map {
            mapOf("at" to it.timestamp, "reason" to listOfNotNull(name(it.reason), it.description).joinToString(": "))
        }
    }

    private fun name(reason: Int): String = when (reason) {
        ApplicationExitInfo.REASON_LOW_MEMORY -> "hết bộ nhớ"
        ApplicationExitInfo.REASON_USER_REQUESTED -> "người dùng tắt"
        ApplicationExitInfo.REASON_USER_STOPPED -> "buộc dừng"
        ApplicationExitInfo.REASON_EXCESSIVE_RESOURCE_USAGE -> "dùng quá nhiều pin"
        ApplicationExitInfo.REASON_CRASH -> "app lỗi"
        ApplicationExitInfo.REASON_CRASH_NATIVE -> "app lỗi (native)"
        ApplicationExitInfo.REASON_ANR -> "app treo"
        ApplicationExitInfo.REASON_SIGNALED -> "bị hệ thống cắt"
        ApplicationExitInfo.REASON_PERMISSION_CHANGE -> "đổi quyền"
        ApplicationExitInfo.REASON_EXIT_SELF -> "tự thoát"
        else -> "lý do $reason"
    }
}
