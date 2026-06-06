package com.boxim.core.service

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.util.Log
import dagger.hilt.android.qualifiers.ApplicationContext
import javax.inject.Inject
import javax.inject.Singleton

/**
 /**
  /**
   /**
    /**
     /**
      * 统一管理：前台服务、WorkManager 定时重连、电池优化白名单引导
      * 登录成功后调用 start，退出登录时调用 stop
      */
class KeepAliveManager @Inject constructor(
    @ApplicationContext private val context: Context
) {
    companion object {
        private const val TAG = "KeepAliveManager"
    }

    fun start() {
        Log.i(TAG, "启动保活机制...")
        try { KeepAliveService.start(context) } catch (e: Exception) { Log.e(TAG, "启动前台服务失败", e) }
        try { ReconnectWorker.schedule(context) } catch (e: Exception) { Log.e(TAG, "注册定时任务失败", e) }
        Log.i(TAG, "保活机制已启动 (电池优化白名单: ${isIgnoringBatteryOptimizations()})")
    }

    fun stop() {
        Log.i(TAG, "停止保活机制...")
        try { KeepAliveService.stop(context) } catch (e: Exception) { Log.e(TAG, "停止前台服务失败", e) }
        try { ReconnectWorker.cancel(context) } catch (e: Exception) { Log.e(TAG, "取消定时任务失败", e) }
        Log.i(TAG, "保活机制已停止")
    }

    fun isIgnoringBatteryOptimizations(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
            return pm.isIgnoringBatteryOptimizations(context.packageName)
        }
        return true
    }

    fun requestIgnoreBatteryOptimizations(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        return if (!pm.isIgnoringBatteryOptimizations(context.packageName)) {
            try {
                val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                    data = Uri.parse("package:${context.packageName}")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                context.startActivity(intent)
                Log.i(TAG, "已发起电池优化白名单请求")
                true
            } catch (e: Exception) {
                Log.e(TAG, "请求电池优化白名单失败", e)
                openBatteryOptimizationSettings()
                true
            }
        } else {
            openBatteryOptimizationSettings()
            true
        }
    }

    fun openBatteryOptimizationSettings() {
        try {
            context.startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            })
        } catch (e: Exception) {
            Log.e(TAG, "打开电池优化设置失败", e)
            openAppSettings()
        }
    }

    fun openAppSettings() {
        try {
            context.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:${context.packageName}")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            })
        } catch (e: Exception) {
            Log.e(TAG, "打开应用设置失败", e)
        }
    }

    fun isForegroundServiceRunning(): Boolean = KeepAliveService.isRunning(context)
    fun triggerReconnect() = ReconnectWorker.runOnce(context)
    fun getStatusInfo(): String = buildString {
        appendLine("=== 保活状态 ===")
        appendLine("前台服务运行中: ${isForegroundServiceRunning()}")
        appendLine("电池优化白名单: ${isIgnoringBatteryOptimizations()}")
    }
}
