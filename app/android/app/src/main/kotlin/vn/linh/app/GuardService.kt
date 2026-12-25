package vn.linh.app

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

class GuardService : Service() {
    companion object {
        private const val LASTING = "guard"
        private const val ALARM = "alarm"
        private const val LASTING_ID = 1
        private const val QUIT = "quit"
        private const val QUIT_WITHIN_MS = 20_000L
        private const val STARTS = "starts"
        private const val CHECK_MS = 5 * 60_000L
        private const val SOON_MS = 5_000L
        private const val STUCK_MS = 12 * 60_000L
        private const val REVIVE_ID = 2

        @Volatile
        var running = false

        @Volatile
        private var aliveAt = 0L

        fun folder(context: Context): String = context.filesDir.path

        fun memory(context: Context) =
            context.getSharedPreferences("guard", MODE_PRIVATE)

        fun wanted(context: Context) = memory(context).getBoolean("on", false)

        fun starts(context: Context) = memory(context).getInt(STARTS, 0)

        private fun stuck() = SystemClock.elapsedRealtime() - aliveAt > STUCK_MS

        fun watchdog(context: Context, afterMs: Long = CHECK_MS) {
            val check = PendingIntent.getBroadcast(
                context,
                0,
                Intent(context, BootReceiver::class.java),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            val alarms = context.getSystemService(AlarmManager::class.java)
            val at = SystemClock.elapsedRealtime() + afterMs
            val clock = AlarmManager.ELAPSED_REALTIME_WAKEUP
            if (Build.VERSION.SDK_INT < 31 || alarms.canScheduleExactAlarms()) {
                alarms.setExactAndAllowWhileIdle(clock, at, check)
            } else {
                alarms.setAndAllowWhileIdle(clock, at, check)
            }
        }

        fun revive(context: Context) {
            watchdog(context)
            if (running && !stuck()) return
            try {
                start(context)
            } catch (e: IllegalStateException) {
                // Android refused a start from the background
                tell(context)
            }
        }

        private fun notification(
            context: Context,
            channel: String,
            title: String,
            text: String,
        ): Notification.Builder {
            val builder = if (Build.VERSION.SDK_INT >= 26) {
                val level = if (channel == ALARM) {
                    NotificationManager.IMPORTANCE_HIGH
                } else {
                    NotificationManager.IMPORTANCE_LOW
                }
                val name = if (channel == ALARM) "Cảnh báo" else "Canh thành"
                context.getSystemService(NotificationManager::class.java)
                    .createNotificationChannel(NotificationChannel(channel, name, level))
                Notification.Builder(context, channel)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(context)
            }
            val open = PendingIntent.getActivity(
                context,
                0,
                Intent(context, MainActivity::class.java),
                PendingIntent.FLAG_IMMUTABLE,
            )
            return builder
                .setContentTitle(title)
                .setContentText(text)
                .setStyle(Notification.BigTextStyle().bigText(text))
                .setSmallIcon(R.drawable.ic_guard)
                .setContentIntent(open)
        }

        private fun tell(context: Context) {
            val shown = notification(
                context,
                ALARM,
                "Canh thành đã bị tắt",
                "Android không cho app tự chạy lại: bấm vào đây để mở lại app.",
            ).setAutoCancel(true).build()
            context.getSystemService(NotificationManager::class.java).notify(REVIVE_ID, shown)
        }

        fun start(context: Context) {
            memory(context).edit().putBoolean("on", true).apply()
            val intent = Intent(context, GuardService::class.java)
            if (Build.VERSION.SDK_INT >= 26) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun quit(context: Context) {
            memory(context).edit().putBoolean("on", false).apply()
            if (!running) return
            context.startService(Intent(context, GuardService::class.java).setAction(QUIT))
        }
    }

    private val main = Handler(Looper.getMainLooper())
    private var engine: FlutterEngine? = null
    private var channel: MethodChannel? = null
    private var awake: PowerManager.WakeLock? = null
    private var wifi: WifiManager.WifiLock? = null
    private var alarms = REVIVE_ID

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == QUIT) {
            channel?.invokeMethod("quit", null) ?: stopSelf()
            main.postDelayed({ stopSelf() }, QUIT_WITHIN_MS)
            return START_NOT_STICKY
        }
        main.removeCallbacksAndMessages(null)
        hold("Đang hỏi laptop")
        watchdog(this)
        if (engine != null && stuck()) end()
        if (engine == null) begin()
        return START_STICKY
    }

    private fun begin() {
        running = true
        aliveAt = SystemClock.elapsedRealtime()
        memory(this).edit().putInt(STARTS, starts(this) + 1).apply()
        awake = getSystemService(PowerManager::class.java)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "app:guard")
            .also { it.acquire() }
        val started = FlutterEngine(this)
        engine = started
        channel = MethodChannel(started.dartExecutor.binaryMessenger, "guard/service").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "show" -> {
                        aliveAt = SystemClock.elapsedRealtime()
                        hold(call.arguments as String)
                    }
                    "duty" -> keepWifi(call.arguments as Boolean)
                    "vitals" -> return@setMethodCallHandler result.success(Vitals.read(this@GuardService))
                    "alarm" -> alarm(call.arguments as String)
                    "finished" -> main.post { stopSelf() }
                    else -> return@setMethodCallHandler result.notImplemented()
                }
                result.success(null)
            }
        }
        val bundle = FlutterInjector.instance().flutterLoader().findAppBundlePath()
        started.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(bundle, "guardMain"),
            listOf(folder(this)),
        )
    }

    private fun keepWifi(on: Boolean) {
        val lock = wifi ?: run {
            @Suppress("DEPRECATION")
            applicationContext.getSystemService(WifiManager::class.java)
                .createWifiLock(WifiManager.WIFI_MODE_FULL_HIGH_PERF, "app:guard")
                .also {
                    it.setReferenceCounted(false)
                    wifi = it
                }
        }
        if (on) lock.acquire() else lock.release()
    }

    private fun notification(channel: String, title: String, text: String) =
        notification(this, channel, title, text)

    private fun hold(text: String) {
        val shown = notification(LASTING, "Canh thành", text).setOngoing(true).build()
        if (Build.VERSION.SDK_INT >= 34) {
            startForeground(LASTING_ID, shown, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(LASTING_ID, shown)
        }
    }

    private fun alarm(text: String) {
        val shown = notification(ALARM, "Cảnh báo", text).setAutoCancel(true).build()
        getSystemService(NotificationManager::class.java).notify(++alarms, shown)
    }

    private fun end() {
        running = false
        channel = null
        engine?.destroy()
        engine = null
        awake?.release()
        awake = null
        wifi?.release()
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        if (wanted(this)) watchdog(this, SOON_MS)
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        main.removeCallbacksAndMessages(null)
        end()
        if (wanted(this)) watchdog(this, SOON_MS)
        super.onDestroy()
    }
}
