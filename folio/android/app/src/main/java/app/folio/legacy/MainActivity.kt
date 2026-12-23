package app.zan1456.folio

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.DocumentsContract
import android.util.Log
import com.google.android.gms.wearable.MessageClient
import com.google.android.gms.wearable.MessageEvent
import com.google.android.gms.wearable.Wearable
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import app.zan1456.folio.live_activity.LiveLessonNotificationManager
import app.zan1456.folio.live_activity.LiveLessonScheduler
import app.zan1456.folio.wear.WearSyncManager
import app.zan1456.folio.widget.TimetableWidget
import app.zan1456.folio.appicon.AppIconSwitcher
import app.zan1456.folio.backup.AutoBackupFile

class MainActivity : FlutterActivity(), MessageClient.OnMessageReceivedListener {
    private val PICK_BACKUP = 4711
    private var pickResult: MethodChannel.Result? = null

    private fun pickBackup(result: MethodChannel.Result) {
        pickResult?.success(null)
        pickResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or
                Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                putExtra(DocumentsContract.EXTRA_INITIAL_URI,
                    DocumentsContract.buildDocumentUri(
                        "com.android.externalstorage.documents", "primary:Documents/Tinta"))
            }
        }
        try {
            startActivityForResult(intent, PICK_BACKUP)
        } catch (e: Exception) {
            pickResult = null
            result.success(null)
        }
    }

    @Deprecated("FlutterActivity still routes results here")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PICK_BACKUP) return
        val result = pickResult ?: return
        pickResult = null
        val uri: Uri? = if (resultCode == RESULT_OK) data?.data else null
        if (uri == null) {
            result.success(null)
            return
        }
        Thread {
            val text = try {
                contentResolver.openInputStream(uri)?.use {
                    it.readBytes().toString(Charsets.UTF_8)
                }
            } catch (e: Exception) {
                null
            }
            runOnUiThread {
                result.success(if (text == null) null else mapOf("text" to text, "uri" to uri.toString()))
            }
        }.start()
    }


    private val LIVE_ACTIVITY_CHANNEL = "app.zan1456.folio/android_live_activity"
    private val WEAR_CHANNEL = "app.zan1456.folio/wear_sync"
    private val WIDGET_CHANNEL = "app.zan1456.folio/home_widget"
    private val SYSTEM_UI_CHANNEL = "app.zan1456.folio/system_ui"
    private val APP_ICON_CHANNEL = "app.zan1456.folio/app_icon"
    private val AUTO_BACKUP_CHANNEL = "app.zan1456.folio/auto_backup"
    private val TAG = "FolioPhone.MainActivity"

    private var wearSync: WearSyncManager? = null
    private var widgetChannel: MethodChannel? = null

    companion object {
        var wearChannel: MethodChannel? = null
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val manager = LiveLessonNotificationManager(this)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, LIVE_ACTIVITY_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "showOrUpdateNative" -> {
                        val title = call.argument<String>("title") ?: ""
                        val body = call.argument<String>("body") ?: ""
                        val subText = call.argument<String>("subText")
                        manager.showOrUpdateNative(title, body, subText)
                        result.success(null)
                    }
                    "showOrUpdateLive" -> {
                        manager.showOrUpdateLive(
                            title = call.argument<String>("title") ?: "",
                            compact = call.argument<String>("compact") ?: "",
                            body = call.argument<String>("body") ?: "",
                            next = call.argument<String>("next") ?: "",
                            startMs = call.argument<Number>("startMs")?.toLong() ?: 0L,
                            endMs = call.argument<Number>("endMs")?.toLong() ?: 0L,
                            timerFormat = call.argument<String>("timerFormat") ?: "%s",
                            mode = call.argument<String>("mode") ?: "auto",
                        )
                        result.success(null)
                    }
                    "showOrUpdateHyperOs" -> {
                        val title = call.argument<String>("title") ?: ""
                        val body = call.argument<String>("body") ?: ""
                        val subText = call.argument<String>("subText")
                        val remainingSeconds = call.argument<Int>("remainingSeconds") ?: 0
                        manager.showOrUpdateHyperOs(title, body, subText, remainingSeconds)
                        result.success(null)
                    }
                    "scheduleDay" -> {
                        LiveLessonScheduler.schedule(
                            this,
                            call.argument<String>("plan") ?: "[]",
                            call.argument<String>("mode") ?: "auto",
                        )
                        result.success(null)
                    }
                    "cancelSchedule" -> {
                        LiveLessonScheduler.cancel(this)
                        result.success(null)
                    }
                    "cancel" -> {
                        manager.cancel()
                        result.success(null)
                    }
                    "getCookies" -> {
                        val url = call.argument<String>("url") ?: ""
                        val cookieManager = android.webkit.CookieManager.getInstance()
                        val cookies = cookieManager.getCookie(url) ?: ""
                        result.success(cookies)
                    }
                    else -> result.notImplemented()
                }
            }

        // Üveg theme: HyperOS gets its own frosted sheet material. Read the
        // property with getprop (public, no hidden-API reflection) off the UI
        // thread; null when the property is missing (not HyperOS).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SYSTEM_UI_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method != "hyperOsVersion") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                Thread {
                    val v = try {
                        val p = Runtime.getRuntime()
                            .exec(arrayOf("getprop", "ro.mi.os.version.name"))
                        p.inputStream.bufferedReader().use { it.readText() }.trim()
                    } catch (e: Exception) {
                        ""
                    }
                    runOnUiThread { result.success(v.ifEmpty { null }) }
                }.start()
            }

        // Automatikus beállításmentés (lib/helpers/auto_backup.dart)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUTO_BACKUP_CHANNEL)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "supported" -> result.success(AutoBackupFile.supported())
                        // the key derivation takes a moment: off the UI thread
                        "write", "decrypt" -> {
                            val text = call.argument<String>("json")
                                ?: call.argument<String>("text") ?: ""
                            val pass = call.argument<String>("pass") ?: ""
                            Thread {
                                val out: Any? = try {
                                    if (call.method == "write") {
                                        AutoBackupFile.write(this, text, pass)
                                    } else {
                                        AutoBackupFile.decrypt(text, pass)
                                    }
                                } catch (e: Exception) {
                                    Log.w(TAG, "auto backup failed", e)
                                    if (call.method == "write") false else null
                                }
                                runOnUiThread { result.success(out) }
                            }.start()
                        }
                        "delete" -> result.success(AutoBackupFile.delete(this))
                        // reinstall: the user picks the old file, opened in
                        // Documents/Tinta; read + write access is kept
                        "pick" -> pickBackup(result)
                        "adopt" -> result.success(
                            AutoBackupFile.adopt(this, call.argument<String>("uri") ?: "")
                        )
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    Log.w(TAG, "auto backup failed", e)
                    result.success(false)
                }
            }

        // Ünnepi ikonok (lib/helpers/seasonal_icon.dart)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, APP_ICON_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "current" -> result.success(AppIconSwitcher.current(this))
                    "set" -> {
                        val name = call.argument<String>("name") ?: "alap"
                        try {
                            result.success(AppIconSwitcher.set(this, name))
                        } catch (e: Exception) {
                            Log.w(TAG, "app icon switch failed", e)
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        widgetChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WIDGET_CHANNEL)
        widgetChannel!!.setMethodCallHandler { call, result ->
                when (call.method) {
                    "save" -> {
                        TimetableWidget.save(
                            this, call.argument<String>("json") ?: "[]", call.argument<String>("breaks")
                        )
                        result.success(null)
                    }
                    "colors" -> {
                        TimetableWidget.saveColors(this, call.argument<String>("json") ?: "")
                        result.success(null)
                    }
                    "clear" -> {
                        TimetableWidget.clear(this)
                        result.success(null)
                    }
                    // Hidegindításkor a Dart kérdezi meg, widgetről nyitották-e meg.
                    "takeLaunchTap" -> {
                        val target = intent?.getStringExtra(TimetableWidget.EXTRA_OPEN)
                        intent?.removeExtra(TimetableWidget.EXTRA_OPEN)
                        result.success(target)
                    }
                    else -> result.notImplemented()
                }
            }

        // ── Wear OS sync channel ──────────────────────────────────────────
        val wearMethodChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            WEAR_CHANNEL
        )
        wearChannel = wearMethodChannel
        val sync = WearSyncManager(this, wearMethodChannel)
        wearSync = sync

        wearMethodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "sendTimetable" -> {
                    val json = call.argument<String>("json") ?: ""
                    sync.sendTimetable(json)
                    result.success(null)
                }
                "sendNotifications" -> {
                    val json = call.argument<String>("json") ?: ""
                    sync.sendNotifications(json)
                    result.success(null)
                }
                "sendExtras" -> {
                    val json = call.argument<String>("json") ?: ""
                    sync.sendExtras(json)
                    result.success(null)
                }
                "isWatchConnected" -> {
                    sync.checkConnection()
                    result.success(sync.isConnected())
                }
                "scheduleMorningSync" -> {
                    sync.scheduleMorningSync()
                    result.success(null)
                }
                "getSyncEnabled" -> {
                    result.success(sync.getSyncEnabled())
                }
                "setSyncEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: true
                    sync.setSyncEnabled(enabled)
                    result.success(null)
                }
                "sendCachedToWatch" -> {
                    sync.sendCachedData()
                    result.success(null)
                }
                "sendLogout" -> {
                    sync.sendLogout()
                    result.success(null)
                }
                "requestWatchVersion" -> {
                    sync.requestWatchVersion()
                    result.success(null)
                }
                "sendWearUpdate" -> {
                    val path = call.argument<String>("path") ?: ""
                    sync.sendUpdateFile(path) { ok -> result.success(ok) }
                }
                "sendPairConfirm" -> {
                    val code = call.argument<String>("code") ?: ""
                    sync.sendPairConfirm(code)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        sync.checkConnection()
    }

    // A widget koppintása, amikor az app már fut (singleTop).
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val target = intent.getStringExtra(TimetableWidget.EXTRA_OPEN) ?: return
        intent.removeExtra(TimetableWidget.EXTRA_OPEN)
        widgetChannel?.invokeMethod("open", target)
    }

    override fun onResume() {
        super.onResume()
        if (WearSyncManager.wearUnavailable) return
        Log.d(TAG, "onResume: registering MessageClient listener")
        Wearable.getMessageClient(this).addListener(this)
            .addOnSuccessListener { Log.d(TAG, "MessageClient listener registered OK") }
            .addOnFailureListener { e -> WearSyncManager.logFailure(TAG, "MessageClient addListener", e) }
    }

    override fun onPause() {
        Log.d(TAG, "onPause: unregistering MessageClient listener")
        Wearable.getMessageClient(this).removeListener(this)
        super.onPause()
    }

    // Receives messages from the watch when the phone app is in the foreground.
    // Complements PhoneWearListenerService which handles background delivery.
    override fun onMessageReceived(messageEvent: MessageEvent) {
        val path = messageEvent.path
        Log.d(TAG, "onMessageReceived: path=$path from=${messageEvent.sourceNodeId}")
        when (path) {
            "/folio/sync-request" -> {
                Log.d(TAG, "sync-request: pushing cached data to watch")
                wearSync?.sendCachedData()
                android.os.Handler(android.os.Looper.getMainLooper()).post {
                    wearChannel?.invokeMethod("onSyncRequested", null)
                }
            }
            "/folio/pair-request" -> {
                val code = messageEvent.data.toString(Charsets.UTF_8)
                Log.d(TAG, "pair-request from watch: code=$code")
                android.os.Handler(android.os.Looper.getMainLooper()).post {
                    wearChannel?.invokeMethod("onPairRequest", code)
                }
            }
        }
    }

    override fun onDestroy() {
        wearChannel = null
        wearSync = null
        super.onDestroy()
    }
}
