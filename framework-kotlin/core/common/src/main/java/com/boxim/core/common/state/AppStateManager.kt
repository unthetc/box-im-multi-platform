package com.boxim.core.common.state

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.util.Log
import com.boxim.core.common.manager.TokenManager
import dagger.hilt.android.qualifiers.ApplicationContext
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import javax.inject.Inject
import javax.inject.Singleton

/**
 /**
  /**
   /**
    /**
     /**
      * 功能
      * 1. 应用初始化流程管理
      * 2. 离线消息加载
      * 3. 新消息提示音播放
      * 4. 应用前后台状态管理
      * 5. 前台恢复时检查 WebSocket 连接状态
      */
class AppStateManager @Inject constructor(
    @ApplicationContext private val context: Context,
    private val globalStateManager: GlobalStateManager,
    private val messageDispatcher: MessageDispatcher,
    private val messageHandlerCoordinator: MessageHandlerCoordinator,
    private val tokenManager: TokenManager
) {
    companion object {
        private const val TAG = "AppStateManager"
        private const val MIN_AUDIO_TIP_INTERVAL = 1000L // 提示音最小间隔 1 秒


        private const val FOREGROUND_CHECK_DELAY = 100L // 减少前台恢复检查延迟


    }

    private val scope = CoroutineScope(Dispatchers.Main + SupervisorJob())
    
    // 应用前后台状态
    private var isInBackground = false

    // 默认 true，实际值由用户资料/设置页
    @Volatile
    private var isAudioTipEnabled: Boolean = true
    @Volatile
    private var isListeningLoginSuccess = false

    init {
        startListeningLoginSuccessFlow()
    }
    
    private fun startListeningLoginSuccessFlow() {
        if (isListeningLoginSuccess) return
        isListeningLoginSuccess = true
        
        scope.launch {
            Log.d(TAG, "[初始化] 开始监听 loginSuccessFlow...")
            messageDispatcher.loginSuccessFlow.collect {
                Log.d(TAG, "[初始化] >>> 收到 loginSuccessFlow！开始执行 onWebSocketConnected()")
                onWebSocketConnected()
            }
        }
    }
    
    private var checkAndReconnectCallback: (() -> Unit)? = null
    
    // 提示音播放器
    private var audioTipPlayer: MediaPlayer? = null
    private var lastPlayAudioTime = 0L

    // 初始化回调
    private var onInitSuccess: (() -> Unit)? = null
    private var onInitFailed: ((Exception) -> Unit)? = null
    
    // 离线消息加载回调
    private var loadOfflineMessagesCallback: (suspend () -> Unit)? = null
    
    // 数据清除回调
    private var clearDataCallback: (suspend () -> Unit)? = null
    
    // 好友
    private var syncFriendsCallback: (suspend () -> Unit)? = null
    
    private var syncGroupsCallback: (suspend () -> Unit)? = null
    
    // 系统配置
    private var loadConfigCallback: (suspend () -> Unit)? = null
    
    private var loadStickersCallback: (suspend () -> Unit)? = null
    
    // 保活服务回调
    private var keepAliveStartCallback: (() -> Unit)? = null
    private var keepAliveStopCallback: (() -> Unit)? = null
    
    // 电池优化回调
    private var batteryOptimizationCheckCallback: (() -> Boolean)? = null
    private var batteryOptimizationRequestCallback: (() -> Unit)? = null

    fun registerOfflineMessagesLoader(callback: suspend () -> Unit) {
        loadOfflineMessagesCallback = callback
    }
    
    fun registerDataCleaner(callback: suspend () -> Unit) {
        clearDataCallback = callback
    }
    
    /**
     /**
      /**
       /**
        /**
         /**
          * 由 FriendRepository 注册实际的
          * friendStore.loadFriends 方法
          */
    fun registerFriendsSyncer(callback: suspend () -> Unit) {
        syncFriendsCallback = callback
    }
    
    fun registerGroupsSyncer(callback: suspend () -> Unit) {
        syncGroupsCallback = callback
    }
    
    /**
     /**
      /**
       /**
        /**
         /**
          * 由 SystemConfigManager 注册实际的加载逻辑
          * configStore.loadConfig 方法
          */
    fun registerConfigLoader(callback: suspend () -> Unit) {
        loadConfigCallback = callback
    }
    
    fun registerStickersLoader(callback: suspend () -> Unit) {
        loadStickersCallback = callback
    }
    
    fun registerKeepAliveCallbacks(onStart: () -> Unit, onStop: () -> Unit) {
        keepAliveStartCallback = onStart
        keepAliveStopCallback = onStop
    }
    
    /**
     /**
      /**
       /**
        /**
         /**
          * 由 BoxImApplication 注册实际的电池优化逻辑
          * @param onCheck 检查是否已在电池优化白名单
          * @param onRequest 请求加入电池优化白名单
          */
    fun registerBatteryOptimizationCallbacks(
        onCheck: () -> Boolean,
        onRequest: () -> Unit
    ) {
        batteryOptimizationCheckCallback = onCheck
        batteryOptimizationRequestCallback = onRequest
    }
    
    fun isIgnoringBatteryOptimizations(): Boolean {
        return batteryOptimizationCheckCallback?.invoke() ?: true
    }
    
    fun requestIgnoreBatteryOptimizations() {
        batteryOptimizationRequestCallback?.invoke()
    }

    /**
     /**
      /**
       /**
        /**
         /**
          * @param onSuccess 初始化成功回调
          * @param onFailed 初始化失败回调
          */
    fun initialize(
        onSuccess: () -> Unit = {},
        onFailed: (Exception) -> Unit = {}
    ) {
        onInitSuccess = onSuccess
        onInitFailed = onFailed

        scope.launch {
            try {
                Log.d(TAG, "[初始化] >>> 开始初始化...")
                
                // 0. 初始化 TokenManager 缓存
                Log.d(TAG, "[初始化] >>> 初始化 TokenManager 缓存...")
                tokenManager.initCache()
                Log.d(TAG, "[初始化] >>> TokenManager 缓存已初始化, userId=${tokenManager.userId}")
                
                // 1. 启动消息处理协调器监听
                Log.d(TAG, "[初始化] >>> 启动消息处理协调器...")
                messageHandlerCoordinator.startListening()

                Log.d(TAG, "[初始化] >>> 初始化设置完成，等待 WebSocket 连接...")
                
            } catch (e: Exception) {
                Log.e(TAG, "[初始化] 初始化失败", e)
                onInitFailed?.invoke(e)
            }
        }
    }

    // 离线消息加载完成后刷新回调注册
    private var refreshCallbackAfterLoad: (() -> Unit)? = null

    fun registerCallbackRefresher(callback: () -> Unit) {
        refreshCallbackAfterLoad = callback
    }

    /**
     /**
      /**
       /**
        /**
         /**
          * 1. 先加载离线消息
          * 2. 然后并行
          * 3. 最后并行加载配置和表情包
          */
    private fun onWebSocketConnected() {
        scope.launch {
            val startTime = System.currentTimeMillis()
            fun elapsed() = System.currentTimeMillis() - startTime
            
            try {
                Log.w(TAG, "╔════════════════════════════════════════════════════════════")
                Log.w(TAG, "║ [初始化] 开始初始化流程...")
                Log.w(TAG, "╚════════════════════════════════════════════════════════════")
                
                // 确保消息处理回调已注册
                Log.w(TAG, "[初始化] [${elapsed()}ms] 调用 refreshCallbackAfterLoad...")
                refreshCallbackAfterLoad?.invoke()
                Log.w(TAG, "[初始化] [${elapsed()}ms] refreshCallbackAfterLoad 完成")
                
                // 加载离线消息
                Log.w(TAG, "────────────────────────────────────────────────────────────")
                Log.w(TAG, "[初始化] [${elapsed()}ms] ▶ Phase 1: 开始加载离线消息...")
                Log.w(TAG, "[初始化] [${elapsed()}ms]   loadOfflineMessagesCallback=${if (loadOfflineMessagesCallback != null) "已注册" else "NULL ❌"}")
                pullOfflineMessages()
                Log.w(TAG, "[初始化] [${elapsed()}ms] ✓ Phase 1 完成: 离线消息加载完毕")
                
                // 首页可用时机前移
                // 离线消息与会话数据完成后即可解除“初始化中”阻塞
                // 好友/群，不影响最终一致性
                if (!globalStateManager.isAppInitialized.value) {
                    globalStateManager.setAppInitialized(true)
                }
                
                // pullOfflineMessages 的 finally 中第一次 flush 时 isAppInitialized 可能仍为 false
                // 此时有消息到达会继续进入 buffer。这里再 flush 一次，确保不遗漏
                messageDispatcher.flushBufferedMessages()
                
                // 并行
                Log.w(TAG, "────────────────────────────────────────────────────────────")
                Log.w(TAG, "[初始化] [${elapsed()}ms] ▶ Phase 2: 开始同步好友和群聊...")
                Log.w(TAG, "[初始化] [${elapsed()}ms]   syncFriendsCallback=${if (syncFriendsCallback != null) "已注册" else "NULL ❌"}")
                Log.w(TAG, "[初始化] [${elapsed()}ms]   syncGroupsCallback=${if (syncGroupsCallback != null) "已注册" else "NULL ❌"}")
                
                kotlinx.coroutines.coroutineScope {
                    val friendsJob = async(Dispatchers.IO) {
                        val jobStart = elapsed()
                        try {
                            Log.w(TAG, "[初始化] [${elapsed()}ms]   → 开始同步好友列表...")
                            syncFriendsCallback?.invoke()
                            Log.w(TAG, "[初始化] [${elapsed()}ms]   ✓ 好友同步完成 (耗时 ${elapsed() - jobStart}ms)")
                        } catch (e: Exception) {
                            Log.e(TAG, "[初始化] [${elapsed()}ms]   ✗ 好友同步失败: ${e.message}", e)
                        }
                    }
                    val groupsJob = async(Dispatchers.IO) {
                        val jobStart = elapsed()
                        try {
                            Log.w(TAG, "[初始化] [${elapsed()}ms]   → 开始同步群聊列表...")
                            syncGroupsCallback?.invoke()
                            Log.w(TAG, "[初始化] [${elapsed()}ms]   ✓ 群聊同步完成 (耗时 ${elapsed() - jobStart}ms)")
                        } catch (e: Exception) {
                            Log.e(TAG, "[初始化] [${elapsed()}ms]   ✗ 群聊同步失败: ${e.message}", e)
                        }
                    }
                    awaitAll(friendsJob, groupsJob)
                }
                Log.w(TAG, "[初始化] [${elapsed()}ms] ✓ Phase 2 完成: 好友和群聊同步完毕")
                // 统一在设置 isAppInitialized=true 后刷新
                kotlinx.coroutines.coroutineScope {
                    val configJob = async(Dispatchers.IO) {
                        val jobStart = elapsed()
                        try {
                            Log.w(TAG, "[初始化] [${elapsed()}ms]   → 开始加载系统配置...")
                            loadConfigCallback?.invoke()
                            Log.w(TAG, "[初始化] [${elapsed()}ms]   ✓ 系统配置加载完成 (耗时 ${elapsed() - jobStart}ms)")
                        } catch (e: Exception) {
                            Log.e(TAG, "[初始化] [${elapsed()}ms]   ✗ 系统配置加载失败: ${e.message}", e)
                        }
                    }
                    val stickersJob = async(Dispatchers.IO) {
                        val jobStart = elapsed()
                        try {
                            Log.w(TAG, "[初始化] [${elapsed()}ms]   → 开始加载表情包...")
                            loadStickersCallback?.invoke()
                            Log.w(TAG, "[初始化] [${elapsed()}ms]   ✓ 表情包加载完成 (耗时 ${elapsed() - jobStart}ms)")
                        } catch (e: Exception) {
                            Log.e(TAG, "[初始化] [${elapsed()}ms]   ✗ 表情包加载失败: ${e.message}", e)
                        }
                    }
                    awaitAll(configJob, stickersJob)
                }
                Log.w(TAG, "[初始化] [${elapsed()}ms] ✓ Phase 3 完成: 配置和表情包加载完毕")
                
                // 初始化后续阶段完成
                Log.w(TAG, "────────────────────────────────────────────────────────────")
                Log.w(TAG, "[初始化] [${elapsed()}ms] 后续阶段完成（isAppInitialized 已在 Phase1 后设置）")
                
                // 最终刷新所有列表
                globalStateManager.notifyRefreshChats(force = true)
                globalStateManager.notifyRefreshFriends()
                globalStateManager.notifyRefreshGroups()
                
                Log.w(TAG, "╔════════════════════════════════════════════════════════════")
                Log.w(TAG, "║ [初始化] ✓ 初始化完成! 总耗时: ${elapsed()}ms")
                Log.w(TAG, "╚════════════════════════════════════════════════════════════")
                
                // 启动保活服务
                Log.w(TAG, "[初始化] 启动保活服务...")
                keepAliveStartCallback?.invoke()
                
                onInitSuccess?.invoke()
                
            } catch (e: Exception) {
                globalStateManager.setAppInitialized(true)
                globalStateManager.setLoadingOfflineMessages(false)
                onInitFailed?.invoke(e)
            }
        }
    }

    private suspend fun pullOfflineMessages() {
        val startTime = System.currentTimeMillis()
        fun elapsed() = System.currentTimeMillis() - startTime
        
        Log.w(TAG, "[离线消息] [${elapsed()}ms] >>> 开始拉取离线消息, userId=${tokenManager.userId}")
        globalStateManager.setLoadingOfflineMessages(true)
        
        try {
            // 调用注册的离线消息加载回调
            if (loadOfflineMessagesCallback == null) {
                Log.e(TAG, "[离线消息] [${elapsed()}ms] ✗ loadOfflineMessagesCallback is NULL!")
                Log.e(TAG, "[离线消息] 这通常表示 ChatRepositoryImpl 未正确初始化")
            } else {
                Log.w(TAG, "[离线消息] [${elapsed()}ms] 调用 loadOfflineMessagesCallback...")
                withContext(Dispatchers.IO) {
                    loadOfflineMessagesCallback?.invoke()
                }
                Log.w(TAG, "[离线消息] [${elapsed()}ms] loadOfflineMessagesCallback 返回")
            }
            
            Log.w(TAG, "[离线消息] [${elapsed()}ms] <<< 离线消息加载完成")
            
        } catch (e: Exception) {
            Log.e(TAG, "[离线消息] [${elapsed()}ms] ✗ 加载失败: ${e.message}", e)
            throw e
        } finally {
            globalStateManager.setLoadingOfflineMessages(false)
            
            // 刷新缓冲区中的实时消息
            Log.w(TAG, "[离线消息] [${elapsed()}ms] 刷新缓冲区消息...")
            messageDispatcher.flushBufferedMessages()
            
            // 刷新会话列表
            Log.w(TAG, "[离线消息] [${elapsed()}ms] 通知刷新会话列表")
            globalStateManager.notifyRefreshChats()
        }
    }

    fun playAudioTip() {
        val now = System.currentTimeMillis()

        // 检查用户是否开启了提示音设置
        if (!isAudioTipEnabled) {
            return
        }

        // 检查播放间隔
        if (now - lastPlayAudioTime < MIN_AUDIO_TIP_INTERVAL) {
            return
        }

        lastPlayAudioTime = now

        try {
            val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            when (audioManager.ringerMode) {
                AudioManager.RINGER_MODE_SILENT -> {
                    // 系统静音模式下不提示
                    return
                }
                AudioManager.RINGER_MODE_VIBRATE -> {
                    // 系统为震动模式：走震动提示，不播放声音
                    vibrate()
                    return
                }
                AudioManager.RINGER_MODE_NORMAL -> {
                    // 正常铃声模式：播放系统通知音
                    if (audioTipPlayer == null) {
                        audioTipPlayer = MediaPlayer().apply {
                            setAudioAttributes(
                                AudioAttributes.Builder()
                                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                                    .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                                    .build()
                            )
                            // 使用系统默认通知音
                            val uri = android.provider.Settings.System.DEFAULT_NOTIFICATION_URI
                            setDataSource(context, uri)
                            prepare()
                        }
                    }
                    audioTipPlayer?.start()
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Play audio tip failed", e)
        }
    }

    fun vibrate(duration: Long = 100L) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vibratorManager = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                vibratorManager.defaultVibrator.vibrate(
                    VibrationEffect.createOneShot(duration, VibrationEffect.DEFAULT_AMPLITUDE)
                )
            } else {
                @Suppress("DEPRECATION")
                val vibrator = context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    vibrator.vibrate(VibrationEffect.createOneShot(duration, VibrationEffect.DEFAULT_AMPLITUDE))
                } else {
                    @Suppress("DEPRECATION")
                    vibrator.vibrate(duration)
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Vibrate failed", e)
        }
    }

    fun registerConnectionChecker(callback: () -> Unit) {
        checkAndReconnectCallback = callback
    }

    fun onForeground() {
        isInBackground = false
        val isLoggedIn = tokenManager.isLoggedIn
        val isInitialized = globalStateManager.isAppInitialized.value
        
        Log.w(TAG, "[前台恢复] App 进入前台, isLoggedIn=$isLoggedIn, isInitialized=$isInitialized")
        
        // 只有在用户已登录的情况下才检查
        if (!isLoggedIn) {
            Log.w(TAG, "[前台恢复] 用户未登录，跳过连接检查")
            return
        }
        
        // 短暂延迟后检查连接状态
        scope.launch {
            Log.w(TAG, "[前台恢复] 等待 ${FOREGROUND_CHECK_DELAY}ms 后检查连接...")
            delay(FOREGROUND_CHECK_DELAY)
            Log.w(TAG, "[前台恢复] 开始检查 WebSocket 连接状态...")
            checkAndReconnectCallback?.invoke()

            // 覆盖：后台期间连接不断但漏消息/推送到达但 WS 未及时补齐等场景
            requestOfflineSync(reason = "foreground")
        }
    }


    @Volatile
    private var offlineSyncJobRunning = false

    fun requestOfflineSync(reason: String) {
        if (!tokenManager.isLoggedIn) return
        if (offlineSyncJobRunning) return
        if (globalStateManager.isLoadingOfflineMessages.value) return

        offlineSyncJobRunning = true
        scope.launch {
            try {
                Log.w(TAG, "[离线消息] [兜底补拉] reason=$reason")

                var attempt = 0
                val delays = listOf(0L, 2_000L, 5_000L, 10_000L)
                while (attempt < delays.size) {
                    val d = delays[attempt]
                    if (d > 0) delay(d)
                    attempt++
                    try {
                        pullOfflineMessages()
                        Log.w(TAG, "[离线消息] [兜底补拉] success at attempt=$attempt reason=$reason")
                        break
                    } catch (e: Exception) {
                        Log.e(TAG, "[离线消息] [兜底补拉] failed attempt=$attempt reason=$reason msg=${e.message}", e)
                        if (attempt >= delays.size) {
                            break
                        }
                    }
                }
            } finally {
                offlineSyncJobRunning = false
            }
        }
    }

    fun onBackground() {
        isInBackground = true
        Log.d(TAG, "App entered background")
    }

    fun isInBackground(): Boolean = isInBackground

    fun logout(clearLocalData: Boolean = false) {
        Log.d(TAG, "Logout - 开始清除用户数据, clearLocalData=$clearLocalData")
        
        // 清除消息处理回调
        messageHandlerCoordinator.unregisterCallback()
        
        // 清除状态
        globalStateManager.clear()
        
        // 清除缓冲区
        messageDispatcher.clearBuffers()
        
        // 清除数据库数据
        if (clearLocalData) {
            scope.launch {
                try {
                    clearDataCallback?.invoke()
                    Log.d(TAG, "Logout - 已按用户选择清空数据库数据")
                } catch (e: Exception) {
                    Log.e(TAG, "Logout - 清除数据库数据失败", e)
                }
            }
        } else {
            Log.d(TAG, "Logout - 保留本地数据库数据（仅清除内存状态和登录态）")
        }
        
        // 停止保活服务
        Log.d(TAG, "Logout - 停止保活服务")
        keepAliveStopCallback?.invoke()
        
        // 释放资源
        audioTipPlayer?.release()
        audioTipPlayer = null
        
        Log.d(TAG, "Logout - 完成")
    }

    fun release() {
        audioTipPlayer?.release()
        audioTipPlayer = null
    }
    
    fun setAudioTipEnabled(enabled: Boolean) {
        isAudioTipEnabled = enabled
    }
}

