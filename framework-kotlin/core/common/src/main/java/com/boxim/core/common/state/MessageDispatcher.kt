package com.boxim.core.common.state

import android.util.Log
import com.boxim.core.common.constants.MessageType
import com.squareup.moshi.JsonAdapter
import com.squareup.moshi.Moshi
import com.squareup.moshi.Types
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.coroutines.flow.receiveAsFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import javax.inject.Inject
import javax.inject.Singleton

/**
 /**
  /**
   /**
    /**
     /**
      * 功能
      * 1. 解析 WebSocket 消息
      * 2. 根据 cmd 类型分发到对应处理器
      * 3. 缓冲区管理
      * cmd 类型
      * - 0: 登录响应
      * - 1: 心跳响应
      * - 2: 强制下线
      * - 3: 私聊消息
      * - 4: 群聊消息
      * - 5: 系统消息
      */
class MessageDispatcher @Inject constructor(
    private val moshi: Moshi,
    private val globalStateManager: GlobalStateManager
) {
    companion object {
        private const val TAG = "MessageDispatcher"
        
        // WebSocket 命令类型
        const val CMD_LOGIN = 0
        const val CMD_HEARTBEAT = 1
        const val CMD_FORCE_LOGOUT = 2
        const val CMD_PRIVATE_MESSAGE = 3
        const val CMD_GROUP_MESSAGE = 4
        const val CMD_SYSTEM_MESSAGE = 5
    }

    private val scope = CoroutineScope(Dispatchers.Default + SupervisorJob())

    private val singleThreadDispatcher = Dispatchers.Default.limitedParallelism(1)

    // 消息缓冲区
    private val privateMessageBuffer = mutableListOf<WsMessageData>()
    private val groupMessageBuffer = mutableListOf<WsMessageData>()
    private val systemMessageBuffer = mutableListOf<WsMessageData>()
    private val bufferMutex = Mutex()

    // 使用 Channel 替代 SharedFlow
    // 确保无订阅者时消息在 Channel 内部排队而不会丢失
    // 每种消息类型由且仅由一个协程消费

    private val _privateMessageChannel = Channel<WsMessageData>(Channel.UNLIMITED)
    val privateMessageFlow: Flow<WsMessageData> = _privateMessageChannel.receiveAsFlow()

    private val _groupMessageChannel = Channel<WsMessageData>(Channel.UNLIMITED)
    val groupMessageFlow: Flow<WsMessageData> = _groupMessageChannel.receiveAsFlow()

    private val _systemMessageChannel = Channel<WsMessageData>(Channel.UNLIMITED)
    val systemMessageFlow: Flow<WsMessageData> = _systemMessageChannel.receiveAsFlow()

    private val _loginSuccessFlow = MutableSharedFlow<Unit>(replay = 1)
    val loginSuccessFlow: SharedFlow<Unit> = _loginSuccessFlow.asSharedFlow()

    // JSON 解析适配器
    private val wsMessageAdapter: JsonAdapter<WsRawMessage> by lazy {
        moshi.adapter(WsRawMessage::class.java)
    }

    private val mapAdapter: JsonAdapter<Map<String, Any?>> by lazy {
        moshi.adapter(Types.newParameterizedType(Map::class.java, String::class.java, Any::class.java))
    }

    fun dispatch(jsonText: String) {
        scope.launch(singleThreadDispatcher) {
            try {
                val rawMessage = wsMessageAdapter.fromJson(jsonText)
                if (rawMessage == null) {
                    Log.e(TAG, "Failed to parse message: $jsonText")
                    return@launch
                }

                Log.w(TAG, "[MessageDispatcher] 收到 WebSocket 消息: cmd=${rawMessage.cmd}")
                
                when (rawMessage.cmd) {
                    CMD_LOGIN -> handleLoginSuccess()
                    CMD_HEARTBEAT -> handleHeartbeat()
                    CMD_FORCE_LOGOUT -> handleForceLogout()
                    CMD_PRIVATE_MESSAGE -> {
                        val dataMap = rawMessage.data as? Map<*, *>
                        val msgType = (dataMap?.get("type") as? Number)?.toInt()
                        val sendId = (dataMap?.get("sendId") as? Number)?.toLong()
                        val content = dataMap?.get("content") as? String
                        Log.w(TAG, "[MessageDispatcher] ========================================")
                        Log.w(TAG, "[MessageDispatcher] 处理私聊消息: type=$msgType, sendId=$sendId")
                        if (msgType != null && msgType >= 100 && msgType < 200) {
                            Log.w(TAG, "[MessageDispatcher] ⚠️⚠️⚠️ 这是 RTC 私聊消息！type=$msgType")
                            if (msgType == MessageType.RTC_OFFER) {
                                Log.w(TAG, "[MessageDispatcher] ⚠️⚠️⚠️ 这是 RTC_OFFER (107) 消息！content=${content?.take(100)}")
                            }
                        }
                        handlePrivateMessage(rawMessage.data)
                        Log.w(TAG, "[MessageDispatcher] ✅ 私聊消息已处理")
                    }
                    CMD_GROUP_MESSAGE -> {
                        val dataMap = rawMessage.data as? Map<*, *>
                        val msgType = (dataMap?.get("type") as? Number)?.toInt()
                        val sendId = (dataMap?.get("sendId") as? Number)?.toLong()
                        Log.w(TAG, "[MessageDispatcher] 处理群聊消息: type=$msgType, sendId=$sendId")
                        if (msgType != null && msgType >= 200 && msgType < 300) {
                            Log.w(TAG, "[MessageDispatcher] ⚠️ 这是 RTC 群聊消息！type=$msgType")
                        }
                        handleGroupMessage(rawMessage.data)
                    }
                    CMD_SYSTEM_MESSAGE -> handleSystemMessage(rawMessage.data)
                    else -> Log.w(TAG, "Unknown cmd: ${rawMessage.cmd}")
                }
            } catch (e: Exception) {
                Log.e(TAG, "Dispatch error: ${e.message}", e)
            }
        }
    }

    private suspend fun handleLoginSuccess() {
        Log.i(TAG, "Login success received from WebSocket")
        _loginSuccessFlow.emit(Unit)
    }

    suspend fun triggerLoginSuccess() {
        Log.i(TAG, "Manually triggering login success flow (for re-initialization)")
        _loginSuccessFlow.emit(Unit)
    }

    private fun handleHeartbeat() {
        Log.v(TAG, "Heartbeat received")
    }

    private fun handleForceLogout() {
        Log.w(TAG, "Force logout")
        globalStateManager.notifyForceLogout()
    }

    private suspend fun handlePrivateMessage(data: Any?) {
        val msgData = parseMessageData(data) ?: return
        
        // 检查是否正在加载离线消息，如果是则缓存
        if (!globalStateManager.isAppInitialized.value || 
            globalStateManager.isLoadingOfflineMessages.value) {
            bufferMutex.withLock {
                privateMessageBuffer.add(msgData)
            }
            return
        }

        emitPrivateMessage(msgData)
    }

    private suspend fun handleGroupMessage(data: Any?) {
        val msgData = parseMessageData(data) ?: return

        // 检查是否正在加载离线消息
        if (!globalStateManager.isAppInitialized.value || 
            globalStateManager.isLoadingOfflineMessages.value) {
            bufferMutex.withLock {
                groupMessageBuffer.add(msgData)
            }
            return
        }

        emitGroupMessage(msgData)
    }

    private suspend fun handleSystemMessage(data: Any?) {
        val msgData = parseMessageData(data) ?: return

        // 检查是否正在加载离线消息
        if (!globalStateManager.isAppInitialized.value || 
            globalStateManager.isLoadingOfflineMessages.value) {
            bufferMutex.withLock {
                systemMessageBuffer.add(msgData)
            }
            return
        }

        emitSystemMessage(msgData)
    }

    suspend fun flushBufferedMessages() {
        bufferMutex.withLock {
            // 处理私聊消息缓冲
            privateMessageBuffer.forEach { emitPrivateMessage(it) }
            privateMessageBuffer.clear()

            // 处理群聊消息缓冲
            groupMessageBuffer.forEach { emitGroupMessage(it) }
            groupMessageBuffer.clear()

            // 处理系统消息缓冲
            systemMessageBuffer.forEach { emitSystemMessage(it) }
            systemMessageBuffer.clear()
        }
    }

    fun clearBuffers() {
        scope.launch {
            bufferMutex.withLock {
                privateMessageBuffer.clear()
                groupMessageBuffer.clear()
                systemMessageBuffer.clear()
            }
        }
    }

    private fun emitPrivateMessage(msgData: WsMessageData) {
        _privateMessageChannel.trySend(msgData)
        Log.i(TAG, "Private message received: type=${msgData.type}, id=${msgData.id}")
    }

    private fun emitGroupMessage(msgData: WsMessageData) {
        _groupMessageChannel.trySend(msgData)
        Log.i(TAG, "Group message received: type=${msgData.type}, id=${msgData.id}")
    }

    private fun emitSystemMessage(msgData: WsMessageData) {
        _systemMessageChannel.trySend(msgData)
        Log.i(TAG, "System message received: type=${msgData.type}, id=${msgData.id}")
    }

@Suppress("UNCHECKED_CAST")
    private fun parseMessageData(data: Any?): WsMessageData? {
        if (data == null) return null

        return try {
            val map = when (data) {
                is Map<*, *> -> data as Map<String, Any?>
                is String -> mapAdapter.fromJson(data)
                else -> null
            } ?: return null

            WsMessageData(
                id = parseLong(map["id"]) ?: 0L,
                sendId = parseLong(map["sendId"]) ?: 0L,
                recvId = parseLong(map["recvId"]),
                groupId = parseLong(map["groupId"]),
                type = parseInt(map["type"]) ?: MessageType.TEXT,
                content = map["content"] as? String ?: "",
                sendTime = parseLong(map["sendTime"]) ?: System.currentTimeMillis(),
                status = parseInt(map["status"]) ?: 0,
                sendNickName = map["sendNickName"] as? String,
                sendHeadImage = map["sendHeadImage"] as? String,
                atUserIds = parseAtUserIds(map["atUserIds"]),
                quoteMessageId = parseLong(map["quoteMessageId"]),
                quoteMessage = parseQuoteMessage(map["quoteMessage"]), // 解析完整的引用消息对象


                receipt = parseBoolean(map["receipt"]) ?: false, // 是否回执消息


                readedCount = parseInt(map["readedCount"]) ?: 0,
                receiptOk = parseBoolean(map["receiptOk"]) ?: false,
                seqNo = parseLong(map["seqNo"]),
                title = map["title"] as? String,
                coverUrl = map["coverUrl"] as? String, // 系统消息封面


                intro = map["intro"] as? String // 系统消息简介


            )
        } catch (e: Exception) {
            Log.e(TAG, "Parse message data error", e)
            null
        }
    }

    @Suppress("UNCHECKED_CAST")
    private fun parseAtUserIds(data: Any?): List<Long>? {
        return try {
            when (data) {
                is List<*> -> (data as List<Number>).map { it.toLong() }
                is String -> data.split(",").mapNotNull { it.trim().toLongOrNull() }
                else -> null
            }
        } catch (e: Exception) {
            null
        }
    }

    private fun parseLong(value: Any?): Long? {
        return when (value) {
            is Number -> value.toLong()
            is String -> value.toLongOrNull()
            else -> null
        }
    }

    private fun parseInt(value: Any?): Int? {
        return when (value) {
            is Number -> value.toInt()
            is String -> value.toIntOrNull()
            else -> null
        }
    }

    private fun parseBoolean(value: Any?): Boolean? {
        return when (value) {
            is Boolean -> value
            is Number -> value.toInt() != 0
            is String -> when (value.lowercase()) {
                "1", "true" -> true
                "0", "false" -> false
                else -> null
            }
            else -> null
        }
    }
    
@Suppress("UNCHECKED_CAST")
    private fun parseQuoteMessage(data: Any?): WsQuoteMessage? {
        if (data == null) return null
        
        return try {
            val map = when (data) {
                is Map<*, *> -> data as Map<String, Any?>
                else -> null
            } ?: return null
            
            WsQuoteMessage(
                id = (map["id"] as? Number)?.toLong() ?: 0L,
                sendId = (map["sendId"] as? Number)?.toLong() ?: 0L,
                type = (map["type"] as? Number)?.toInt() ?: 0,
                content = map["content"] as? String ?: "",
                status = (map["status"] as? Number)?.toInt() ?: 0,
                sendNickName = map["sendNickName"] as? String,
                sendHeadImage = map["sendHeadImage"] as? String
            )
        } catch (e: Exception) {
            Log.e(TAG, "Parse quote message error", e)
            null
        }
    }
}

data class WsRawMessage(
    val cmd: Int,
    val data: Any? = null
)

data class WsQuoteMessage(
    val id: Long,
    val sendId: Long,
    val type: Int,
    val content: String,
    val status: Int = 0,
    val sendNickName: String? = null,
    val sendHeadImage: String? = null
)

data class WsMessageData(
    val id: Long,
    val sendId: Long,
    val recvId: Long? = null,
    val groupId: Long? = null,
    val type: Int,
    val content: String,
    val sendTime: Long,
    val status: Int = 0,
    val sendNickName: String? = null,
    val sendHeadImage: String? = null,
    val atUserIds: List<Long>? = null,
    val quoteMessageId: Long? = null,
    val quoteMessage: WsQuoteMessage? = null, // 完整的引用消息对象


    val receipt: Boolean = false, // 是否回执消息

    val readedCount: Int = 0,
    val receiptOk: Boolean = false,
    val seqNo: Long? = null, // 系统消息序号


    val title: String? = null, // 系统消息标题

    val coverUrl: String? = null, // 系统消息封面

    val intro: String? = null // 系统消息简介

) {
    fun getEffectiveQuoteMessageId(): Long? {
        return quoteMessage?.id ?: quoteMessageId
    }
}

