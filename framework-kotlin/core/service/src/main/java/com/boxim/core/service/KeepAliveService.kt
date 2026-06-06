package com.boxim.core.service

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.util.Log
import androidx.core.app.NotificationCompat
import com.boxim.core.network.websocket.WebSocketManager
import com.boxim.core.ui.R as UiR
import dagger.hilt.android.AndroidEntryPoint
import javax.inject.Inject

/**
 /**
  /**
   /**
    /**
     /**
      * 功能：持久通知、WakeLock、在 onStartCommand 中检查 WebSocket 并重连
      * 通知的点击 Intent 与小图标由 [KeepAliveNotificationConfig] 提供
      */
class KeepAliveService : Service() {

    companion object {
        private const val TAG = "KeepAliveService"
        private const val NOTIFICATION_ID = 1001
        private const val CHANNEL_ID = "keep_alive_channel"
        private const val CHANNEL_NAME = "消息服务"
        private const val WAKELOCK_TAG = "BoxIM:KeepAlive"

        fun start(context: Context) {
            Log.i(TAG, "启动保活服务...")
            val intent = Intent(context, KeepAliveService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            Log.i(TAG, "停止保活服务...")
            context.stopService(Intent(context, KeepAliveService::class.java))
        }

        fun isRunning(context: Context): Boolean {
            val manager = context.getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
            @Suppress("DEPRECATION")
            for (service in manager.getRunningServices(Int.MAX_VALUE)) {
                if (KeepAliveService::class.java.name == service.service.className) return true
            }
            return false
        }
    }

    @Inject lateinit var webSocketManager: WebSocketManager
    @Inject lateinit var authProvider: ReconnectAuthProvider
    @Inject lateinit var notificationConfig: KeepAliveNotificationConfig

    private var wakeLock: PowerManager.WakeLock? = null

    override fun onCreate() {
        super.onCreate()
        Log.i(TAG, "服务创建")
        createNotificationChannel()
        startForeground(NOTIFICATION_ID, createNotification())
        acquireWakeLock()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.i(TAG, "服务启动命令")
        ensureWebSocketConnection()
        return START_STICKY
    }

    override fun onDestroy() {
        super.onDestroy()
        Log.i(TAG, "服务销毁")
        releaseWakeLock()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun ensureWebSocketConnection() {
        if (!authProvider.isLoggedIn()) {
            Log.i(TAG, "用户未登录，KeepAliveService 跳过重连")
            return
        }
        if (authProvider.isTokenExpired()) {
            Log.i(TAG, "Token 已过期，KeepAliveService 跳过重连，等待前台自动登录处理")
            return
        }
        webSocketManager.checkAndReconnect()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                CHANNEL_NAME,
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "保持消息服务运行，确保实时接收消息"
                setShowBadge(false)
                enableLights(false)
                enableVibration(false)
                setSound(null, null)
            }
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
    }

    private fun createNotification(): Notification {
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle(getString(UiR.string.app_name))
            .setContentText(getString(UiR.string.keep_alive_notification_text))
            .setSmallIcon(notificationConfig.getSmallIconResId())
            .setContentIntent(notificationConfig.getLaunchPendingIntent(this))
            .setOngoing(true)
            .setSilent(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .build()
    }

    private fun acquireWakeLock() {
        if (wakeLock == null) {
            val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock = powerManager.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, WAKELOCK_TAG).apply {
                setReferenceCounted(false)
            }
        }
        wakeLock?.acquire(10 * 60 * 1000L)
        Log.i(TAG, "WakeLock 已获取")
    }

    private fun releaseWakeLock() {
        wakeLock?.let {
            if (it.isHeld) it.release()
        }
        wakeLock = null
    }

    fun updateNotification(contentText: String) {
        val notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle(getString(UiR.string.app_name))
            .setContentText(contentText)
            .setSmallIcon(notificationConfig.getSmallIconResId())
            .setOngoing(true)
            .setSilent(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
        getSystemService(NotificationManager::class.java).notify(NOTIFICATION_ID, notification)
    }
}
