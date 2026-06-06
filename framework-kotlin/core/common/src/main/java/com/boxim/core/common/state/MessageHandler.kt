package com.boxim.core.common.state

import android.util.Log
import com.boxim.core.common.constants.MessageType
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.launch
import java.util.Collections

interface MessageHandler {
/**
 /**
  /**
   /**
    /**
     /**
      * @param message 消息数据
      * @param currentUserId 当前用户 ID
      */
suspend fun handle(message: WsMessageData, currentUserId: Long)
}

interface MessageHandlerCallback {
suspend fun onPrivateMessageReceived(message: WsMessageData, isSelfSend: Boolean, friendId: Long)
    
    suspend fun onPrivateReadedReceived(friendId: Long)
    
    suspend fun onPrivateReceiptReceived(friendId: Long, maxId: Long?)
    
    suspend fun onPrivateRecallReceived(message: WsMessageData, friendId: Long)
    
    suspend fun onFriendRequestReceived(content: String)
    
    suspend fun onFriendRequestHandled(requestId: Long, approved: Boolean)
    
    suspend fun onFriendAdded(content: String)
    
    suspend fun onFriendDeleted(friendId: Long)
    
    suspend fun onFriendOnlineStatusChanged(content: String)
    
    suspend fun onFriendDndChanged(friendId: Long, isDnd: Boolean)
    
    suspend fun onFriendTopChanged(friendId: Long, isTop: Boolean)
    
suspend fun onGroupMessageReceived(message: WsMessageData, isSelfSend: Boolean, groupId: Long)
    
suspend fun onGroupReadedReceived(groupId: Long)
    
suspend fun onGroupReceiptReceived(groupId: Long, messageId: Long, readedCount: Int, receiptOk: Boolean)
    
suspend fun onGroupRecallReceived(message: WsMessageData, groupId: Long)
    
    suspend fun onGroupCreated(content: String)
    
    suspend fun onGroupDeleted(groupId: Long)
    
    suspend fun onGroupTopMessageChanged(groupId: Long, content: String?)
    
    suspend fun onGroupDndChanged(groupId: Long, isDnd: Boolean)
    
    suspend fun onGroupTopChanged(groupId: Long, isTop: Boolean)
    
    suspend fun onGroupAllMutedChanged(groupId: Long, isAllMuted: Boolean)
    
    suspend fun onGroupMemberMutedChanged(groupId: Long, isMuted: Boolean)
    
    suspend fun onPrivateRtcMessage(message: WsMessageData, friendId: Long)
    
    suspend fun onGroupRtcMessage(message: WsMessageData, groupId: Long)
    
suspend fun onSystemReadedReceived()
    
suspend fun onSystemMessageReceived(message: WsMessageData)
    
suspend fun onUserBanned(reason: String)
    
suspend fun onUserUnregistered()
}

class MessageHandlerCoordinator(
    private val messageDispatcher: MessageDispatcher,
    private val globalStateManager: GlobalStateManager
) {
    companion object {
        private const val TAG = "MessageHandlerCoordinator"
    }

    private val scope = CoroutineScope(Dispatchers.Default + SupervisorJob())
    @Volatile private var callback: MessageHandlerCallback? = null
    @Volatile private var currentUserId: Long = 0L
    @Volatile private var isListening = false

    // 缓冲在 callback 还未注册时收到的消息
    // 使用 synchronizedList 保证多协程并发安全
    private val pendingPrivateMessages: MutableList<WsMessageData> = Collections.synchronizedList(mutableListOf())
    private val pendingGroupMessages: MutableList<WsMessageData> = Collections.synchronizedList(mutableListOf())
    private val pendingSystemMessages: MutableList<WsMessageData> = Collections.synchronizedList(mutableListOf())

    fun registerCallback(callback: MessageHandlerCallback, userId: Long) {
        this.callback = callback
        this.currentUserId = userId
        Log.w(TAG, "[callback] registerCallback: userId=$userId, callback=${callback::class.simpleName}")

        // 原子地取出并清空缓冲消息，避免在 callback 为空期间丢失
        val pendingPrivate: List<WsMessageData>
        val pendingGroup: List<WsMessageData>
        val pendingSystem: List<WsMessageData>
        synchronized(pendingPrivateMessages) {
            pendingPrivate = pendingPrivateMessages.toList()
            pendingPrivateMessages.clear()
        }
        synchronized(pendingGroupMessages) {
            pendingGroup = pendingGroupMessages.toList()
            pendingGroupMessages.clear()
        }
        synchronized(pendingSystemMessages) {
            pendingSystem = pendingSystemMessages.toList()
            pendingSystemMessages.clear()
        }
        if (pendingPrivate.isNotEmpty() || pendingGroup.isNotEmpty() || pendingSystem.isNotEmpty()) {
            Log.w(TAG, "[callback] flushing ${pendingPrivate.size} private + ${pendingGroup.size} group + ${pendingSystem.size} system buffered messages")
            scope.launch {
                for (msg in pendingPrivate) {
                    try { handlePrivateMessage(msg) } catch (e: Exception) {
                        Log.e(TAG, "[private] failed to handle pending message id=${msg.id}", e)
                    }
                }
                for (msg in pendingGroup) {
                    try { handleGroupMessage(msg) } catch (e: Exception) {
                        Log.e(TAG, "[group] failed to handle pending message id=${msg.id}", e)
                    }
                }
                for (msg in pendingSystem) {
                    try { handleSystemMessage(msg) } catch (e: Exception) {
                        Log.e(TAG, "[system] failed to handle pending message id=${msg.id}", e)
                    }
                }
            }
        }
    }

    /**
     /**
      /**
       /**
        /**
         /**
          * 保留 pending buffer，不做清空
          * - 退出登录场景：下次登录靠离线拉取补回，pending 在重新 registerCallback 时会被消费
          * - 断线重连场景：pending 会在 registerCallback 时被顺序处理
          */
    fun unregisterCallback() {
        this.callback = null
        this.currentUserId = 0L
        val pendingCount = pendingPrivateMessages.size + pendingGroupMessages.size + pendingSystemMessages.size
        Log.w(TAG, "[callback] unregisterCallback, pending preserved: $pendingCount messages")
    }

    /**
     /**
      /**
       /**
        /**
         /**
          * 防重入：Channel.receiveAsFlow 仅支持单个消费者
          * 多次调用会导致消息在消费者间竞争而非广播
          */
    fun startListening() {
        if (isListening) {
            Log.w(TAG, "[listen] already listening, skip")
            return
        }
        isListening = true
        Log.w(TAG, "[listen] startListening")

        scope.launch {
            messageDispatcher.privateMessageFlow.collect { message ->
                try {
                    handlePrivateMessage(message)
                } catch (e: Exception) {
                    Log.e(TAG, "[private] handle message error, id=${message.id}", e)
                }
            }
        }

        scope.launch {
            messageDispatcher.groupMessageFlow.collect { message ->
                try {
                    handleGroupMessage(message)
                } catch (e: Exception) {
                    Log.e(TAG, "[group] handle message error, id=${message.id}", e)
                }
            }
        }

        scope.launch {
            messageDispatcher.systemMessageFlow.collect { message ->
                try {
                    handleSystemMessage(message)
                } catch (e: Exception) {
                    Log.e(TAG, "[system] handle message error, id=${message.id}", e)
                }
            }
        }
    }

    private suspend fun handlePrivateMessage(msg: WsMessageData) {
        val cb = callback
        if (cb == null) {
            // 在重登录/重连刚成功但回调尚未注册的极短时间窗口内，先缓冲消息，待 registerCallback 时再处理
            Log.w(TAG, "[private] buffer message because callback=null, type=${msg.type}, sendId=${msg.sendId}")
            pendingPrivateMessages.add(msg)
            return
        }
        val isSelfSend = msg.sendId == currentUserId
        val friendIdRaw: Long? = if (isSelfSend) msg.recvId else msg.sendId

        // readed/receipt 这类“状态类消息”在服务端可能缺失 sendId 或 recvId
        // 当缺失时，parse 可能把 sendId 解析为 0，从而导致 friendId 变成 0，但更新了错误会话
        val friendId: Long? = if (
            (msg.type == MessageType.READED || msg.type == MessageType.RECEIPT) &&
            (friendIdRaw == null || friendIdRaw == 0L)
        ) {
            val candidateFromSend = msg.sendId.takeIf { it != 0L && it != currentUserId }
            val candidateFromRecv = msg.recvId?.takeIf { it != 0L && it != currentUserId }
            candidateFromSend ?: candidateFromRecv
        } else {
            friendIdRaw
        }

        if (friendId == null || friendId == 0L) {
            Log.w(
                TAG,
                "[private] drop message because friendId invalid, type=${msg.type}, sendId=${msg.sendId}, recvId=${msg.recvId}"
            )
            return
        }

        // if )
        if (MessageType.isRtcPrivateMessage(msg.type)) {
            Log.w("MessageHandler", "[MessageHandler] ========================================")
            Log.w("MessageHandler", "[MessageHandler] ✅ 检测到 RTC 私聊消息: type=${msg.type}, sendId=${msg.sendId}, friendId=$friendId")
            if (msg.type == MessageType.RTC_OFFER) {
                Log.w("MessageHandler", "[MessageHandler] ⚠️⚠️⚠️ 这是 RTC_OFFER 消息！content=${msg.content?.take(100)}")
            }
            cb.onPrivateRtcMessage(msg, friendId)
            Log.w("MessageHandler", "[MessageHandler] ✅ RTC 消息已转发到 callback")
            return
        }

        // if
        if (msg.type == MessageType.READED) {
            cb.onPrivateReadedReceived(friendId)
            return
        }

        // if
        if (msg.type == MessageType.RECEIPT) {
                    cb.onPrivateReceiptReceived(friendId, null)
            return
        }
        
        // if
        if (msg.type == MessageType.RECALL) {
                    cb.onPrivateRecallReceived(msg, friendId)
            return
        }
        
        // if
        if (msg.type == MessageType.FRIEND_REQ_APPLY) {
                    cb.onFriendRequestReceived(msg.content)
                    globalStateManager.notifyRefreshFriends()
            return
        }
        
        // if
        if (msg.type == MessageType.FRIEND_REQ_APPROVE ||
            msg.type == MessageType.FRIEND_REQ_REJECT ||
            msg.type == MessageType.FRIEND_REQ_RECALL) {
            cb.onFriendRequestHandled(parseRequestId(msg.content), msg.type == MessageType.FRIEND_REQ_APPROVE)
            if (msg.type == MessageType.FRIEND_REQ_APPROVE) {
                    globalStateManager.notifyRefreshFriends()
                }
            return
        }
        
        // if
        if (msg.type == MessageType.FRIEND_NEW) {
                    cb.onFriendAdded(msg.content)
                    globalStateManager.notifyRefreshFriends()
            return
                }
        
        // if
        if (msg.type == MessageType.FRIEND_DEL) {
                    Log.w(TAG, "[private] FRIEND_DEL: currentUserId=$currentUserId, friendId=$friendId, sendId=${msg.sendId}, recvId=${msg.recvId}")
                    cb.onFriendDeleted(friendId)
                    globalStateManager.notifyRefreshFriends()
            return
        }
        
        if (msg.type == MessageType.FRIEND_ONLINE) {
                    cb.onFriendOnlineStatusChanged(msg.content)
            return
                }
        
        // if
        if (msg.type == MessageType.FRIEND_DND) {
                    cb.onFriendDndChanged(friendId, parseBoolean(msg.content))
                        return
                    }
                    
        // if
        if (msg.type == MessageType.FRIEND_TOP) {
            cb.onFriendTopChanged(friendId, parseBoolean(msg.content))
            return
        }
        
        // this.insertPrivateMessage
                        cb.onPrivateMessageReceived(msg, isSelfSend, friendId)
    }

    private suspend fun handleGroupMessage(msg: WsMessageData) {
        val cb = callback
        if (cb == null) {
            Log.w(TAG, "[group] buffer message because callback=null, type=${msg.type}, groupId=${msg.groupId}")
            pendingGroupMessages.add(msg)
            return
        }
        val isSelfSend = msg.sendId == currentUserId
        val groupId = msg.groupId
        if (groupId == null || groupId == 0L) {
            Log.e(TAG, "[group] drop message: groupId is null/0, type=${msg.type}, sendId=${msg.sendId}, id=${msg.id}")
            return
        }

        // if )
        if (MessageType.isRtcGroupMessage(msg.type)) {
            cb.onGroupRtcMessage(msg, groupId)
            return
        }

        // if { ... }

        // if
        if (msg.type == MessageType.READED) {
            cb.onGroupReadedReceived(groupId)
            return
        }
        
        // if
        if (msg.type == MessageType.RECEIPT) {
                cb.onGroupReceiptReceived(groupId, msg.id, msg.readedCount, msg.receiptOk)
            return
            }
        
        // if
        if (msg.type == MessageType.RECALL) {
                cb.onGroupRecallReceived(msg, groupId)
            return
            }
        
        // if
        if (msg.type == MessageType.GROUP_NEW) {
                cb.onGroupCreated(msg.content)
                globalStateManager.notifyRefreshGroups()
            return
            }
        
        // if
        if (msg.type == MessageType.GROUP_DEL) {
                cb.onGroupDeleted(groupId)
                globalStateManager.notifyRefreshGroups()
            return
            }
        
        if (msg.type == MessageType.GROUP_TOP_MESSAGE) {
                cb.onGroupTopMessageChanged(groupId, msg.content.ifEmpty { null })
            return
            }
        
        // if
        if (msg.type == MessageType.GROUP_DND) {
                cb.onGroupDndChanged(groupId, parseBoolean(msg.content))
            return
            }
        
        // if
        if (msg.type == MessageType.GROUP_TOP) {
                cb.onGroupTopChanged(groupId, parseBoolean(msg.content))
            return
            }
        
        // if
        if (msg.type == MessageType.GROUP_ALL_MUTED) {
                cb.onGroupAllMutedChanged(groupId, parseBoolean(msg.content))
                    return
                }
                
        // if
        if (msg.type == MessageType.GROUP_MEMBER_MUTED) {
            cb.onGroupMemberMutedChanged(groupId, parseBoolean(msg.content))
            return
        }
        
        // this.insertGroupMessage
                    cb.onGroupMessageReceived(msg, isSelfSend, groupId)
    }

    private suspend fun handleSystemMessage(msg: WsMessageData) {
        val cb = callback
        if (cb == null) {
            Log.w(TAG, "[system] buffer message because callback=null, type=${msg.type}")
            pendingSystemMessages.add(msg)
            return
        }

        // if
        if (msg.type == MessageType.READED) {
                cb.onSystemReadedReceived()
            return
            }
        
        // if
        if (msg.type == MessageType.USER_BANNED) {
                cb.onUserBanned(msg.content)
                globalStateManager.notifyUserBanned(msg.content)
            return
            }
        
        // if
        if (msg.type == MessageType.USER_UNREG) {
                cb.onUserUnregistered()
            return
        }
        
        // this.insertSystemMessage
                cb.onSystemMessageReceived(msg)
    }

    private fun parseRequestId(content: String): Long {
        return try {
            // 尝试解析 JSON: {"id": 123}
            val regex = """"id"\s*:\s*(\d+)""".toRegex()
            regex.find(content)?.groupValues?.get(1)?.toLongOrNull() ?: 0L
        } catch (e: Exception) {
            0L
        }
    }

    private fun parseBoolean(content: String): Boolean {
        return content == "true" || content == "1"
    }
}

