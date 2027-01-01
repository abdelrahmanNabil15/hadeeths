package com.example.mynewapp

import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.os.Build
import android.os.Bundle
import com.example.mynewapp.widget.KhatmaWidget
import com.example.mynewapp.widget.NextPrayerWidget
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * The Flutter host. It also carries the `hadeeths/home_widget` channel: the app sends the widget's
 * snapshot, switches the widget on or off with the prayer section, and learns which page a tap on the
 * widget asked for. A second channel, `hadeeths/adhan_sound`, lists a downloaded adhan recording in
 * the shared notification sounds so a notification channel can play it (see [AdhanSounds]). A third,
 * `hadeeths/app_info`, answers the installed version (`name+code`) for the rating prompt's
 * once-per-version rule. A fourth, `hadeeths/device`, says whether the connection is metered and names a
 * folder left out of backups, for downloaded recitations. A fifth, `hadeeths/video`, makes verse films
 * (see [VideoChannel]).
 */
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var launchRoute: String? = null
    private var video: VideoChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Opened again from the recent apps, the intent is the old one: not asked for anew.
        val again = (intent?.flags ?: 0) and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (savedInstanceState == null && !again) launchRoute = routeOf(intent)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, APP_INFO_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "version" -> result.success(installedVersion())
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DEVICE_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "metered" -> result.success(
                    getSystemService(ConnectivityManager::class.java)?.isActiveNetworkMetered
                )
                "unbackedFolder" -> result.success(noBackupFilesDir.path)
                else -> result.notImplemented()
            }
        }
        video?.close()
        video = VideoChannel(flutterEngine.dartExecutor.binaryMessenger, FilmGallery(applicationContext))
        val adhan = AdhanSounds(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ADHAN_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "isSupported" -> result.success(adhan.supported)
                "register" -> {
                    val path = call.argument<String>("path")
                    val name = call.argument<String>("name")
                    if (path == null || name == null) {
                        result.error("bad_arguments", "path and name are required", null)
                    } else {
                        result.success(adhan.register(path, name))
                    }
                }
                "unregister" -> {
                    call.argument<String>("name")?.let { adhan.unregister(it) }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "update" -> {
                        NextPrayerWidget.save(this@MainActivity, call.arguments as? String)
                        result.success(null)
                    }
                    "clear" -> {
                        NextPrayerWidget.save(this@MainActivity, null)
                        result.success(null)
                    }
                    "updateKhatma" -> {
                        val snapshot = call.arguments as? String
                        setWidgetEnabled(KhatmaWidget::class.java, snapshot != null)
                        KhatmaWidget.save(this@MainActivity, snapshot)
                        result.success(null)
                    }
                    "setEnabled" -> {
                        setWidgetEnabled(NextPrayerWidget::class.java, call.arguments == true)
                        result.success(null)
                    }
                    "takeLaunchRoute" -> {
                        result.success(launchRoute)
                        launchRoute = null
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        video?.close()
        video = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        routeOf(intent)?.let { channel?.invokeMethod("openRoute", it) }
    }

    /** The page an intent asks for: a widget's tap names a section, a `sakina://` link is passed whole. */
    private fun routeOf(intent: Intent?): String? = intent?.getStringExtra(EXTRA_ROUTE)
        ?: intent?.data?.takeIf { it.scheme == LINK_SCHEME }?.let { "$LINK_SCHEME://${it.host}" }

    /** The installed version as `name+code`, or null when the system cannot say. */
    @Suppress("DEPRECATION")
    private fun installedVersion(): String? = try {
        val info = packageManager.getPackageInfo(packageName, 0)
        val code = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) info.longVersionCode else info.versionCode.toLong()
        "${info.versionName}+$code"
    } catch (e: PackageManager.NameNotFoundException) {
        null
    }

    /** A widget is listed in the launcher only while its section is on. */
    private fun setWidgetEnabled(widget: Class<*>, enabled: Boolean) {
        packageManager.setComponentEnabledSetting(
            ComponentName(this, widget),
            if (enabled) {
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            } else {
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED
            },
            PackageManager.DONT_KILL_APP,
        )
    }

    companion object {
        const val CHANNEL = "hadeeths/home_widget"
        const val ADHAN_CHANNEL = "hadeeths/adhan_sound"
        const val APP_INFO_CHANNEL = "hadeeths/app_info"
        const val DEVICE_CHANNEL = "hadeeths/device"
        const val EXTRA_ROUTE = "hadeeths.route"
        const val LINK_SCHEME = "sakina"
        const val ROUTE_PRAYER = "prayer"
        const val ROUTE_KHATMA = "khatma"
    }
}
