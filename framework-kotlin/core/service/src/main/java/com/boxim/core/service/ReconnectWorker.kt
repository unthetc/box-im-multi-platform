package com.boxim.core.service

import android.content.Context
import android.util.Log
import androidx.hilt.work.HiltWorker
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import com.boxim.core.common.manager.TokenManager
import com.boxim.core.common.result.Result as CoreResult
import com.boxim.core.network.websocket.WebSocketManager
import dagger.assisted.Assisted
import dagger.assisted.AssistedInject
import java.util.concurrent.TimeUnit

@HiltWorker
class ReconnectWorker @AssistedInject constructor(
    @Assisted context: Context,
    @Assisted params: WorkerParameters,
    private val webSocketManager: WebSocketManager,
    private val tokenManager: TokenManager,
    private val authProvider: ReconnectAuthProvider
) : CoroutineWorker(context, params) {

    companion object {
        private const val TAG = "ReconnectWorker"
        private const val WORK_NAME = "websocket_reconnect_work"
        private const val INTERVAL_MINUTES = 15L

        fun schedule(context: Context) {
            Log.i(TAG, "注册定时重连任务...")
            val constraints = Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build()
            val request = PeriodicWorkRequestBuilder<ReconnectWorker>(INTERVAL_MINUTES, TimeUnit.MINUTES)
                .setConstraints(constraints)
                .addTag(WORK_NAME)
                .build()
            WorkManager.getInstance(context).enqueueUniquePeriodicWork(
                WORK_NAME,
                ExistingPeriodicWorkPolicy.KEEP,
                request
            )
        }

        fun cancel(context: Context) {
            WorkManager.getInstance(context).cancelUniqueWork(WORK_NAME)
        }

        fun runOnce(context: Context) {
            val constraints = Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build()
            WorkManager.getInstance(context).enqueue(
                androidx.work.OneTimeWorkRequestBuilder<ReconnectWorker>()
                    .setConstraints(constraints)
                    .build()
            )
        }
    }

    override suspend fun doWork(): Result {
        Log.i(TAG, "执行重连检查任务...")
        if (!tokenManager.isLoggedIn) {
            Log.i(TAG, "用户未登录，跳过重连检查")
            return Result.success()
        }
        return try {
            if (authProvider.isTokenExpired()) {
                Log.i(TAG, "Token 已过期，尝试刷新...")
                when (authProvider.refreshToken()) {
                    is CoreResult.Error -> {
                        Log.w(TAG, "Token 刷新失败，跳过本次重连检查")
                        return Result.success()
                    }
                    else -> { }
                }
            }
            Log.i(TAG, "检查 WebSocket 连接状态...")
            webSocketManager.checkAndReconnect()
            Log.i(TAG, "重连检查完成")
            Result.success()
        } catch (e: Exception) {
            Log.e(TAG, "重连检查失败", e)
            Result.retry()
        }
    }
}
