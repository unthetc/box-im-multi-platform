package com.boxim.core.network.websocket

import android.util.Log
import com.boxim.core.common.manager.TokenManager
import com.boxim.core.common.state.GlobalStateManager
import com.boxim.core.common.state.MessageDispatcher
import com.boxim.core.common.util.DeviceUtils
import com.boxim.core.network.BuildConfig
import com.squareup.moshi.Moshi
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.Response
import okhttp3.WebSocket
import okhttp3.WebSocketListener
import android.util.Base64
import java.util.concurrent.TimeUnit
import javax.inject.Inject
import javax.inject.Singleton
import kotlin.random.Random

data object Disconnected : ConnectionState()
    data object Connecting : ConnectionState()
    data object Connected : ConnectionState()
    data class Error(val message: String) : ConnectionState()
}

/**
 /**
  /**
   /**
    /**
     /**
      * 负责 WebSocket 连接、消息收发、心跳、重连
      * /common/wssocket.js 实现
      */
class WebSocketManager @Inject constructor(
    private val tokenManager: TokenManager,
    private val moshi: Moshi,
    private val globalStateManager: GlobalStateManager,
    private val messageDispatcher: MessageDispatcher
) {
    companion object {
        private const val TAG = "WebSocketManager"
        private const val HEARTBEAT_INTERVAL = 20_000L // 20秒心跳


        private const val RECONNECT_DELAY = 2_000L // 2秒重连

        private const val CLOSE_CODE_LOGOUT = 3099 // 主动登出


    }

    private var webSocket: WebSocket? = null
    private var isManualDisconnect = false
    private var isReconnecting = false

    private val scope = CoroutineScope(Dispatchers.IO + SupervisorJob())
    private var heartbeatJob: Job? = null
    private var reconnectJob: Job? = null

    // 连接状态
    private val _connectionState = MutableStateFlow<ConnectionState>(ConnectionState.Disconnected)
    val connectionState: StateFlow<ConnectionState> = _connectionState.asStateFlow()

    // 原始消息流
    private val _rawMessageFlow = MutableSharedFlow<String>(replay = 0)
    val rawMessageFlow: SharedFlow<String> = _rawMessageFlow.asSharedFlow()

    private val okHttpClient = OkHttpClient.Builder()
        .readTimeout(0, TimeUnit.MILLISECONDS)
        .pingInterval(20, TimeUnit.SECONDS)
        .build()

    // 重连计数器，用于追踪重连次数
    private var reconnectAttempts = 0
    private val sessionDevId: Int = Random.nextInt(1_000_000)
    
    fun connect() {
        val currentState = _connectionState.value
        Log.w(TAG, "[连接] connect() 被调用, 当前状态=$currentState, isManualDisconnect=$isManualDisconnect")
        
        if (currentState == ConnectionState.Connected ||
            currentState == ConnectionState.Connecting) {
            Log.w(TAG, "[连接] 跳过连接: 已经是 $currentState 状态")
            return
        }

        val accessToken = tokenManager.accessToken
        if (accessToken.isNullOrEmpty()) {
            Log.e(TAG, "[连接] 无 accessToken，无法连接")
            return
        }
        logTokenDiagnostics(accessToken)
        Log.w(TAG, "[连接] WS_URL=${BuildConfig.WS_URL}")

        isManualDisconnect = false
        _connectionState.value = ConnectionState.Connecting
        reconnectAttempts++
        Log.w(TAG, "[连接] 开始连接 WebSocket (第 $reconnectAttempts 次尝试)...")

        val request = Request.Builder()
            .url(BuildConfig.WS_URL)
            .build()

        webSocket = okHttpClient.newWebSocket(request, object : WebSocketListener() {
            override fun onOpen(webSocket: WebSocket, response: Response) {
                Log.w(
                    TAG,
                    "[连接] ✓ WebSocket 连接成功! (第 $reconnectAttempts 次尝试), " +
                        "httpCode=${response.code}, message=${response.message}"
                )
                reconnectAttempts = 0 // 重置计数器


                sendLoginCommand()
            }

            override fun onMessage(webSocket: WebSocket, text: String) {
                Log.w(TAG, "[WebSocket] 📨 收到消息: length=${text.length}, preview=${text.take(200)}")
                handleMessage(text)
            }

            override fun onClosed(webSocket: WebSocket, code: Int, reason: String) {
                Log.w(TAG, "[连接] WebSocket 关闭: code=$code, reason=$reason")
                _connectionState.value = ConnectionState.Disconnected
                stopHeartbeat()

                if (code != CLOSE_CODE_LOGOUT && !isManualDisconnect) {
                    Log.w(TAG, "[连接] 非正常关闭，准备重连...")
                    scheduleReconnect()
                }
            }

            override fun onClosing(webSocket: WebSocket, code: Int, reason: String) {
                Log.w(TAG, "[连接] WebSocket 正在关闭: code=$code, reason=$reason")
            }

            override fun onFailure(webSocket: WebSocket, t: Throwable, response: Response?) {
                val responseCode = response?.code ?: -1
                val responseMsg = response?.message ?: "null"
                Log.e(
                    TAG,
                    "[连接] ✗ WebSocket 连接失败 (第 $reconnectAttempts 次): ${t.message}, " +
                        "responseCode=$responseCode, responseMsg=$responseMsg",
                    t
                )
                _connectionState.value = ConnectionState.Error(t.message ?: "Unknown error")
                stopHeartbeat()

                if (!isManualDisconnect) {
                    Log.w(TAG, "[连接] 准备 ${RECONNECT_DELAY/1000} 秒后重连...")
                    scheduleReconnect()
                }
            }
        })
    }

    fun disconnect() {
        isManualDisconnect = true
        isReconnecting = false
        stopHeartbeat()
        reconnectJob?.cancel()
        webSocket?.close(CLOSE_CODE_LOGOUT, "User logout")
        webSocket = null
        _connectionState.value = ConnectionState.Disconnected
        globalStateManager.setAppInitialized(false)
        
        Log.i(TAG, "WebSocket disconnected")
    }

    fun sendRaw(json: String): Boolean {
        val ws = webSocket ?: return false
        val sent = ws.send(json)
        Log.v(TAG, "Sent: $json, success: $sent")
        return sent
    }

    fun <T> send(message: T, adapter: com.squareup.moshi.JsonAdapter<T>): Boolean {
        val json = adapter.toJson(message)
        return sendRaw(json)
    }

    private fun sendLoginCommand() {
        val accessToken = tokenManager.accessToken ?: return
        val devId = sessionDevId

        val loginData = mapOf(
            "cmd" to 0,
            "data" to mapOf(
                "accessToken" to accessToken,
                "devId" to devId
            )
        )

        val json = moshi.adapter(Any::class.java).toJson(loginData)
        Log.w(
            TAG,
            "[登录指令] cmd=0, token=${maskToken(accessToken)}, devId=$devId, payloadSize=${json.length}"
        )
        webSocket?.send(json)
    }

    private fun handleMessage(text: String) {
        // 发射原始消息
        scope.launch {
            _rawMessageFlow.emit(text)
        }

        // 使用 MessageDispatcher 分发消息
        try {
            // 快速解析 cmd 判断是否为登录响应
            val cmdMatch = """"cmd"\s*:\s*(\d+)""".toRegex().find(text)
            val cmd = cmdMatch?.groupValues?.get(1)?.toIntOrNull() ?: -1

            when (cmd) {
                MessageDispatcher.CMD_LOGIN -> {
                    // 登录成功，启动心跳
                    _connectionState.value = ConnectionState.Connected
                    startHeartbeat()
                    
                    // 如果是重连成功
                    if (isReconnecting) {
                        isReconnecting = false
                        Log.i(TAG, "WebSocket reconnected successfully")
                    } else {
                        Log.i(TAG, "WebSocket login success")
                    }
                }
                MessageDispatcher.CMD_HEARTBEAT -> {
                    Log.v(TAG, "Heartbeat response")
                }
                MessageDispatcher.CMD_FORCE_LOGOUT -> {
                    // 强制下线，断开连接
                    disconnect()
                }
            }

            // 分发给 MessageDispatcher 进行进一步处理
            Log.w(TAG, "[WebSocket] 分发消息到 MessageDispatcher...")
            messageDispatcher.dispatch(text)
            Log.w(TAG, "[WebSocket] ✅ 消息已分发")

        } catch (e: Exception) {
            Log.e(TAG, "Handle message error", e)
        }
    }

    private fun startHeartbeat() {
        stopHeartbeat()
        heartbeatJob = scope.launch {
            while (true) {
                delay(HEARTBEAT_INTERVAL)
                sendHeartbeat()
            }
        }
    }

    private fun stopHeartbeat() {
        heartbeatJob?.cancel()
        heartbeatJob = null
    }

    private fun sendHeartbeat() {
        val heartbeat = mapOf("cmd" to 1)
        val json = moshi.adapter(Any::class.java).toJson(heartbeat)
        val sent = webSocket?.send(json) ?: false
        if (!sent) {
            Log.w(TAG, "Heartbeat send failed")
        }
    }

    private fun scheduleReconnect() {
        if (isManualDisconnect) {
            Log.w(TAG, "[重连] 跳过重连: isManualDisconnect=true")
            return
        }

        reconnectJob?.cancel()
        Log.w(TAG, "[重连] 计划 ${RECONNECT_DELAY/1000} 秒后重连...")
        
        reconnectJob = scope.launch {
            isReconnecting = true
            globalStateManager.setAppInitialized(false)
            
            Log.w(TAG, "[重连] 等待 ${RECONNECT_DELAY/1000} 秒...")
            delay(RECONNECT_DELAY)
            Log.w(TAG, "[重连] 延迟结束，开始重连...")
            connect()
        }
    }

    fun isConnected(): Boolean {
        return _connectionState.value == ConnectionState.Connected
    }

    private fun logTokenDiagnostics(accessToken: String) {
        val nowSec = System.currentTimeMillis() / 1000
        val exp = parseJwtExp(accessToken)
        val expiresInSec = exp?.minus(nowSec)
        val expired = expiresInSec?.let { it <= 0 } ?: false
        Log.w(
            TAG,
            "[Token] token=${maskToken(accessToken)}, exp=$exp, now=$nowSec, " +
                "expiresInSec=$expiresInSec, expired=$expired"
        )
    }

    private fun parseJwtExp(token: String): Long? {
        val parts = token.split(".")
        if (parts.size != 3) return null
        val payloadBytes = Base64.decode(parts[1], Base64.URL_SAFE or Base64.NO_WRAP)
        val payload = String(payloadBytes)
        val expMatch = """"exp"\s*:\s*(\d+)""".toRegex().find(payload)
        return expMatch?.groupValues?.get(1)?.toLongOrNull()
    }

    private fun maskToken(token: String): String {
        if (token.length <= 16) return "***"
        return "${token.take(8)}...${token.takeLast(8)}"
    }

    /**
     /**
      /**
       /**
        /**
         /**
          * 用于应用从后台恢复时调用，解决
          * 1. 后台期间 WebSocket 断开但重连失败
          * 2. 结束 App 再进时连接已断开
          * 3. 已连接但初始化流程未完成
          */
    fun checkAndReconnect() {
        val currentState = _connectionState.value
        val isInitialized = globalStateManager.isAppInitialized.value
        val reconnectJobActive = reconnectJob?.isActive == true
        
        Log.w(TAG, "[前台恢复] checkAndReconnect: state=$currentState, isInitialized=$isInitialized, reconnectJobActive=$reconnectJobActive")
        
        when (currentState) {
            is ConnectionState.Connected -> {
                // 已连接，检查是否需要重新触发初始化流程
                if (!isInitialized) {
                    Log.w(TAG, "[前台恢复] 已连接但未初始化，触发 loginSuccessFlow")
                    scope.launch {
                        messageDispatcher.triggerLoginSuccess()
                    }
                } else {
                    Log.w(TAG, "[前台恢复] 已连接且已初始化，无需操作")
                }
            }
            is ConnectionState.Connecting -> {
                Log.w(TAG, "[前台恢复] 正在连接中，跳过")
            }
            is ConnectionState.Disconnected, is ConnectionState.Error -> {
                // 断开或错误状态，尝试重连
                Log.w(TAG, "[前台恢复] 未连接 (state=$currentState)，立即尝试重连...")
                // 取消可能存在的延迟重连任务，立即重连
                reconnectJob?.cancel()
                isManualDisconnect = false
                connect()
            }
        }
    }
}
