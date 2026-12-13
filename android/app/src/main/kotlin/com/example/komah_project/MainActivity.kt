package com.example.komah_project

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val OLD_CHANNEL_ID = "komah_high_importance_channel"
        private const val SOUND_CHANNEL_ID = "komah_fcm_sound_channel"
        private const val METHOD_CHANNEL = "com.example.komah_project/notification_sound"
        private const val EXTRA_PAYLOAD = "komah_notif_payload"
    }

    private var methodChannel: MethodChannel? = null
    private var pendingTapPayload: HashMap<String, String>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createSoundNotificationChannel()
        pendingTapPayload = bundleToMap(intent?.getBundleExtra(EXTRA_PAYLOAD))
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val payload = bundleToMap(intent.getBundleExtra(EXTRA_PAYLOAD))
        if (payload != null) {
            if (methodChannel != null) {
                methodChannel?.invokeMethod("onNativeNotificationTap", payload)
            } else {
                pendingTapPayload = payload
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        methodChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            METHOD_CHANNEL,
        )
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "playDefaultSound" -> {
                    try {
                        val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                        if (uri != null) {
                            RingtoneManager.getRingtone(applicationContext, uri)?.play()
                        }
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("SOUND_ERROR", e.message, null)
                    }
                }
                "isScreenInteractive" -> {
                    val powerManager = getSystemService(Context.POWER_SERVICE) as? PowerManager
                    result.success(powerManager?.isInteractive ?: true)
                }
                "consumePendingTapPayload" -> {
                    val payload = pendingTapPayload
                    pendingTapPayload = null
                    result.success(payload)
                }
                "showSystemNotification" -> {
                    try {
                        val args = call.arguments as? Map<*, *>
                        val title = (args?.get("title") as? String)?.takeIf { it.isNotBlank() }
                            ?: "Notifikasi baru KOMAH"
                        val body = (args?.get("body") as? String) ?: ""
                        val rawData = args?.get("data") as? Map<*, *>
                        showNativeNotification(title, body, rawData)
                        wakeScreenBriefly()
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("NOTIF_ERROR", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun bundleToMap(bundle: Bundle?): HashMap<String, String>? {
        if (bundle == null) return null
        val map = HashMap<String, String>()
        for (key in bundle.keySet()) {
            val value = bundle.getString(key)
            if (value != null) {
                map[key] = value
            }
        }
        return if (map.isEmpty()) null else map
    }

    private fun showNativeNotification(
        title: String,
        body: String,
        rawData: Map<*, *>?,
    ) {
        val payloadBundle = Bundle().apply {
            putString("title", title)
            putString("body", body)
            rawData?.forEach { (key, value) ->
                val k = key?.toString()
                val v = value?.toString()
                if (!k.isNullOrBlank() && v != null) {
                    putString(k, v)
                }
            }
        }
        val launchIntent = Intent(applicationContext, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(EXTRA_PAYLOAD, payloadBundle)
        }
        val requestCode = (System.currentTimeMillis() and 0x7FFFFFFF).toInt()
        val pendingIntent = PendingIntent.getActivity(
            applicationContext,
            requestCode,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(applicationContext, SOUND_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(applicationContext)
                .setSound(RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION))
                .setPriority(Notification.PRIORITY_HIGH)
        }

        val notification = builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setAutoCancel(true)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setCategory(Notification.CATEGORY_MESSAGE)
            .setContentIntent(pendingIntent)
            .build()

        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        try {
            manager?.notify(requestCode, notification)
        } catch (_: SecurityException) {
        }
    }

    private fun wakeScreenBriefly() {
        try {
            val powerManager = getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
            if (!powerManager.isInteractive) {
                @Suppress("DEPRECATION")
                val wakeLock = powerManager.newWakeLock(
                    PowerManager.SCREEN_BRIGHT_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP,
                    "komah:fcm_wake",
                )
                wakeLock.acquire(3000L)
            }
        } catch (_: Exception) {
        }
    }

    private fun createSoundNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(NotificationManager::class.java) ?: return
            manager.deleteNotificationChannel(OLD_CHANNEL_ID)
            val soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            val audioAttributes = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            val channel = NotificationChannel(
                SOUND_CHANNEL_ID,
                "Notifikasi KOMAH",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "Pemberitahuan pesanan, rute, dan estimasi tarif KOMAH."
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                setSound(soundUri, audioAttributes)
                enableVibration(true)
                vibrationPattern = longArrayOf(0L, 300L, 200L, 300L)
                enableLights(true)
                setShowBadge(true)
            }
            manager.createNotificationChannel(channel)
        }
    }
}
