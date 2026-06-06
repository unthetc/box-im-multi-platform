package com.boxim.feature.chat.data.repository

import android.content.Context
import android.util.Log
import com.boxim.core.common.constants.MessageStatus as MessageStatusConst
import com.boxim.core.common.constants.MessageType
import com.boxim.core.common.manager.TokenManager
import com.boxim.core.common.result.Result
import com.boxim.core.common.state.GlobalStateManager
import com.boxim.core.common.state.MessageDispatcher
import com.boxim.core.common.state.AppStateManager
import com.boxim.core.common.state.MessageHandlerCallback
import com.boxim.core.common.state.MessageHandlerCoordinator
import com.boxim.core.common.state.MessageTipEvent
import com.boxim.core.common.state.WsMessageData
import com.boxim.core.common.util.JsonUtils
import com.boxim.core.database.cache.MessageCacheManager
import com.boxim.core.database.dao.ChatDao
import com.boxim.core.database.dao.DraftDao
import com.boxim.core.database.dao.FavoriteDao
import com.boxim.core.database.dao.MessageDao
import com.boxim.core.database.entity.ChatEntity
import com.boxim.core.database.entity.DraftEntity
import com.boxim.core.database.entity.MessageEntity
import com.boxim.core.domain.model.Chat
import com.boxim.core.domain.model.ChatType
import com.boxim.core.domain.model.Message
import com.boxim.core.domain.model.MessageStatus
import com.boxim.core.domain.repository.ChatRepository
import com.boxim.core.network.api.ChatApi
import com.boxim.core.network.api.FriendApi
import com.boxim.core.network.api.GroupApi
import com.boxim.core.network.api.MessageApi
import com.boxim.core.network.model.chat.MessageRequest
import com.boxim.core.network.model.chat.OfflineMessageResponse
import com.boxim.core.network.model.friend.FriendDndRequest
import com.boxim.core.network.model.friend.FriendTopRequest
import com.boxim.core.network.model.group.GroupDndRequest
import com.boxim.core.network.model.group.GroupTopRequest
import com.boxim.feature.friend.domain.repository.FriendRepository
import com.boxim.feature.group.domain.repository.GroupRepository
import com.boxim.feature.chat.domain.content.FileJsonContent
import com.boxim.feature.chat.domain.content.GroupCardJsonContent
import com.boxim.feature.chat.domain.content.MessageContentDecoder
import com.boxim.feature.chat.domain.content.StickerJsonContent
import com.boxim.feature.chat.domain.content.UserCardJsonContent
import com.boxim.feature.chat.domain.content.VoiceJsonContent
import com.boxim.feature.chat.domain.utils.LocationMessageUtils
import com.boxim.feature.chat.domain.parser.I18nKeyedMessageFormatter
import com.boxim.feature.chat.domain.parser.SystemTipSanitizer
import com.boxim.core.ui.R
import dagger.hilt.android.qualifiers.ApplicationContext
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.flowOf
import kotlinx.coroutines.flow.map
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
      * 实现 MessageHandlerCallback 接口处理 WebSocket 消息
      * 所有数据库操作都需要传入 ownerId，实现用户数据隔离
      */
class ChatRepositoryImpl @Inject constructor(
    @ApplicationContext private val appContext: Context,
    private val chatApi: ChatApi,
    private val messageApi: MessageApi,
    private val friendApi: FriendApi,
    private val groupApi: GroupApi,
    private val chatDao: ChatDao,
    private val messageDao: MessageDao,
    private val favoriteDao: FavoriteDao,
    private val draftDao: DraftDao,
    private val messageCacheManager: MessageCacheManager,
    private val tokenManager: TokenManager,
    private val messageDispatcher: MessageDispatcher,
    private val globalStateManager: GlobalStateManager,
    private val messageHandlerCoordinator: MessageHandlerCoordinator,
    private val appStateManager: AppStateManager,
    private val friendRepository: FriendRepository,
    private val groupRepository: GroupRepository
) : ChatRepository, MessageHandlerCallback {

    companion object {
        private const val TAG = "ChatRepository"
        private const val TIME_TIP_INTERVAL = 10 * 60 * 1000L // 10 分钟插入时间提示


    }

    override suspend fun getDraft(chatId: String): String? {
        val ownerId = tokenManager.userId ?: return null
        return draftDao.getDraft(chatId = chatId, ownerId = ownerId)?.content
    }

    override suspend fun upsertDraft(chatId: String, content: String) {
        val ownerId = tokenManager.userId ?: return
        val trimmed = content
        if (trimmed.isEmpty()) {
            draftDao.deleteDraft(chatId = chatId, ownerId = ownerId)
            return
        }
        draftDao.upsertDraft(
            DraftEntity(
                chatId = chatId,
                ownerId = ownerId,
                content = trimmed,
                updateTime = System.currentTimeMillis()
            )
        )
    }

    override suspend fun deleteDraft(chatId: String) {
        val ownerId = tokenManager.userId ?: return
        draftDao.deleteDraft(chatId = chatId, ownerId = ownerId)
    }

    override fun observeDrafts(): Flow<Map<String, String>> {
        val ownerId = tokenManager.userId ?: return flowOf(emptyMap())
        return draftDao.observeAllDrafts(ownerId)
            .map { list ->
                list.associate { it.chatId to it.content }
            }
    }

    /**
     /**
      /**
       /**
        /**
         /**
          * - quoteMessage.status = RECALLED
          * - quoteMessage.type = TIP_TEXT
          * - quoteMessage.content = "引用内容已撤回"
          */
    private suspend fun downgradeQuotedMessagesOnRecall(
        chatId: String,
        ownerId: Long,
        recalledMessageId: Long
    ) {
        // 最小 JSON：toDomain 只读取 id/sendId/type/content/sendTime/status 等字段
        val quoteJson = org.json.JSONObject().apply {
            put("id", recalledMessageId)
            put("sendId", 0)
            put("type", MessageType.TIP_TEXT)
            put("content", "引用内容已撤回")
            put("sendTime", 0)
            put("status", MessageStatusConst.RECALL)
        }.toString()

        // 1) 批量更新 DB
        messageDao.updateQuoteMessageForRecall(
            chatId = chatId,
            ownerId = ownerId,
            recalledMessageId = recalledMessageId,
            newQuoteMessageJson = quoteJson
        )

        // 2) 刷新缓存
        val affected = messageDao.getMessagesByQuoteMessageId(chatId, ownerId, recalledMessageId)
        affected.forEach { entity ->
            messageCacheManager.updateMessage(entity)
        }
    }

    private val scope = CoroutineScope(Dispatchers.IO + SupervisorJob())
    
    private val lastTimeTipMap = mutableMapOf<String, Long>()
    
    // RTC 消息事件流
    private val _privateRtcEvent = MutableSharedFlow<RtcEvent>(replay = 0)
    val privateRtcEvent: SharedFlow<RtcEvent> = _privateRtcEvent.asSharedFlow()
    
    private val _groupRtcEvent = MutableSharedFlow<RtcEvent>(replay = 0)
    val groupRtcEvent: SharedFlow<RtcEvent> = _groupRtcEvent.asSharedFlow()

    // 回调是否已注册
    @Volatile
    private var callbackRegistered = false

    init {
        // 如果用户已登录，立即注册回调 + 启动未读角标监听
        if (tokenManager.userId != null) {
            ensureCallbackRegistered()
            scope.launch { startUnreadBadgeObserver() }
        }
        
        appStateManager.registerDataCleaner { clearAllUserData() }
        appStateManager.registerOfflineMessagesLoader { loadOfflineMessages() }
        
        // 在 onWebSocketConnected 的初始化阶段被调用
        // 保证在拉离线消息之前 callback 一定已注册
        appStateManager.registerCallbackRefresher {
            forceRegisterCallback()
            startUnreadBadgeObserver()
        }
    }

    /**
     /**
      /**
       /**
        /**
         /**
          * 与 ensureCallbackRegistered 的区别
          * - 不检查 callbackRegistered 标记，无条件重置并注册
          * -，保证返回时 callback 已注册
          * - 用于 registerCallbackRefresher，确保拉离线之前 callback 一定就绪
          */
    private fun forceRegisterCallback() {
        callbackRegistered = false
        val userId = tokenManager.userId
        if (userId != null) {
            messageHandlerCoordinator.registerCallback(this@ChatRepositoryImpl, userId)
            callbackRegistered = true
            Log.w(TAG, "[callback] forceRegisterCallback: success, userId=$userId")
        } else {
            Log.e(TAG, "[callback] forceRegisterCallback: userId is NULL, falling back to async retry")
            ensureCallbackRegistered()
        }
    }

    override fun ensureCallbackRegistered() {
        if (callbackRegistered) return

        scope.launch {
            var attempt = 0
            val maxAttempts = 5
            while (attempt < maxAttempts && !callbackRegistered) {
                val userId = tokenManager.userId
                if (userId != null) {
                    messageHandlerCoordinator.registerCallback(this@ChatRepositoryImpl, userId)
                    callbackRegistered = true
                    Log.w(TAG, "[callback] registerCallback success after attempt=$attempt, userId=$userId")
                    return@launch
                }
                attempt++
                Log.w(TAG, "[callback] userId is NULL, retry attempt=$attempt")
                delay(200)
            }
            if (!callbackRegistered) {
                Log.e(TAG, "[callback] Cannot register callback: userId is still NULL after $maxAttempts attempts")
            }
        }
    }

    
    override suspend fun onPrivateMessageReceived(message: WsMessageData, isSelfSend: Boolean, friendId: Long) {
        val ownerId = currentUserId
        if (ownerId == 0L) {
            Log.e(TAG, "[private] drop message: ownerId=0, type=${message.type}, id=${message.id}")
            return
        }
        
        try {
            // if )
            if (MessageType.isRtcPrivateMessage(message.type)) {
                onPrivateRtcMessage(message, friendId)
                return
            }
            
            // if || msgType.isTip || msgType.isAction)
            if (MessageType.isNormalMessage(message.type) || 
                MessageType.isTipMessage(message.type) || 
                MessageType.isActionMessage(message.type)) {
                
                val chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, friendId)

                val existing = if (message.id > 0) {
                    messageDao.getMessageByIdAndChatId(message.id, chatId, ownerId)
                } else {
                    null
                }
                if (existing != null) {
                    // 消息已存在，更新消息数据
                    val updatedMessage = existing.copy(
                        content = message.content,
                        sendTime = message.sendTime,
                        status = message.status,
                        readedCount = message.readedCount,
                        receiptOk = message.receiptOk,
                        atUserIds = message.atUserIds?.joinToString(","),
                        quoteMessageId = message.quoteMessageId,
                        quoteMessageJson = message.quoteMessage?.let { 
                            JsonUtils.toJson(it)
                        } ?: existing.quoteMessageJson
                    )
                    messageCacheManager.addMessage(updatedMessage)
                    updateChatWithMessage(chatId, friendId, false, updatedMessage, isSelfSend, ownerId)
                    globalStateManager.notifyRefreshChats()
                    return
                }
                
                // 插入时间提示
                maybeInsertTimeTip(chatId, message.sendTime, ownerId)
                
                // 创建消息实体
                val messageEntity = createMessageEntity(message, chatId, isSelfSend, false, friendId, ownerId)
                
                // 添加到缓存
                messageCacheManager.addMessage(messageEntity)

                // 安全更新游标：仅当消息 ID 大于当前最大值时才更新
                // 避免并发或乱序场景下游标被错误前推导致后续离线拉取产生缺口
                if (message.id > 0) {
                    val currentMax = tokenManager.getMaxPrivateMessageId(ownerId)
                    if (message.id > currentMax) {
                        tokenManager.saveMaxPrivateMessageId(ownerId, message.id)
                    }
                }

                updateChatWithMessage(chatId, friendId, false, messageEntity, isSelfSend, ownerId)
                
                // 通知刷新会话列表
                globalStateManager.notifyRefreshChats()
                
                // if && msg.status != enums.MESSAGE_STATUS.READED)
                if (!isSelfSend && 
                    MessageType.isNormalMessage(message.type) && 
                    message.status != MessageStatusConst.READED) {
                    val chat = chatDao.getChatById(chatId, ownerId)
                    if (chat?.isDnd != true && !globalStateManager.isLoadingOfflineMessages.value) {
                        globalStateManager.notifyNewMessage(
                            MessageTipEvent(
                                chatId = chatId,
                                chatName = chat?.showName ?: "好友",
                                messageType = message.type,
                                content = getContentPreview(message.type, message.content),
                                isGroup = false
                            )
                        )
                        appStateManager.playAudioTip()
                    }
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Handle private message error", e)
        }
    }
    
    override suspend fun onPrivateReadedReceived(friendId: Long) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        try {
            val chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, friendId)
            chatDao.resetUnreadCount(chatId, ownerId)
        } catch (e: Exception) {
            Log.e(TAG, "Handle private readed error", e)
        }
    }
    
    override suspend fun onPrivateReceiptReceived(friendId: Long, maxId: Long?) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        try {
            val chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, friendId)
            // 更新所有自己发送的消息状态为已读
            messageDao.markMessagesAsRead(chatId, ownerId, ownerId, maxId ?: Long.MAX_VALUE)
        } catch (e: Exception) {
            Log.e(TAG, "Handle private receipt error", e)
        }
    }
    
    override suspend fun onPrivateRecallReceived(message: WsMessageData, friendId: Long) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        try {
            val recallMessageId = message.content.toLongOrNull() ?: return
            val chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, friendId)
            applyRecallToMessage(
                ownerId = ownerId,
                chatId = chatId,
                recalledMessageId = recallMessageId,
                recallSenderId = message.sendId,
                recallSenderNickName = message.sendNickName,
                isGroup = false,
                eventSendTime = message.sendTime
            )
            
        } catch (e: Exception) {
            Log.e(TAG, "Handle private recall error", e)
        }
    }
    
    override suspend fun onFriendRequestReceived(content: String) {
        // 好友申请由 FriendRepository 处理
        try {
            // 确保数据一致
            friendRepository.syncFriendRequests()
            // 更新全局状态的好友请求数
            // let count = friendStore.requests.filter => req.recvId == userId).length
            val ownerId = currentUserId
            val requestCount = friendRepository.observeFriendRequests().first()
                .count { it.receiverId == ownerId }
            globalStateManager.updateFriendRequestCount(requestCount)
        } catch (e: Exception) {
            Log.e(TAG, "Handle friend request error", e)
        }
    }
    
    override suspend fun onFriendRequestHandled(requestId: Long, approved: Boolean) {
        // this.friendStore.removeRequest.id)
        // 好友申请被处理后，从本地数据库删除
        try {
            friendRepository.deleteRequest(requestId)
            globalStateManager.notifyRefreshFriends()
            
            // 更新好友请求角标
            val ownerId = currentUserId
            val requestCount = friendRepository.observeFriendRequests().first()
                .count { it.receiverId == ownerId }
            globalStateManager.updateFriendRequestCount(requestCount)
        } catch (e: Exception) {
            Log.e(TAG, "Delete friend request error", e)
        }
    }
    
    override suspend fun onFriendAdded(content: String) {
        // 立即将好友添加到本地数据库，无需等待 syncFriends 网络请求
        try {
            val friendId = friendRepository.addFriendFromJson(content)
            if (friendId != null) {
            } else {
            }
        } catch (e: Exception) {
            Log.e(TAG, "[新好友] 处理失败: content=$content", e)
        }
    }
    
    override suspend fun onFriendDeleted(friendId: Long) {
        val ownerId = currentUserId
        if (ownerId == 0L) {
            Log.w(TAG, "[FRIEND_DEL] 跳过：ownerId=0, friendId=$friendId")
            return
        }

        try {
            Log.w(TAG, "[FRIEND_DEL] 开始处理：ownerId=$ownerId, friendId=$friendId")
            val rows = friendRepository.softDeleteFriendFromPush(friendId)
            if (rows == 0) {
                val syncResult = friendRepository.syncFriends()
                Log.w(TAG, "[FRIEND_DEL] softDelete rows=0, syncFriends=${syncResult::class.simpleName}")
            } else {
                Log.w(TAG, "[FRIEND_DEL] softDelete rows=$rows, skip syncFriends")
            }

            // 删除好友时删除对应会话
            val chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, friendId)
            chatDao.deleteChat(chatId, ownerId)
            messageCacheManager.clearChat(chatId, ownerId)
            Log.w(TAG, "[FRIEND_DEL] 处理完成：ownerId=$ownerId, friendId=$friendId, chatId=$chatId")
        } catch (e: Exception) {
            Log.e(TAG, "Handle friend deleted error", e)
        }
    }
    
    override suspend fun onFriendOnlineStatusChanged(content: String) {
        // 好友在线状态由 FriendRepository 处理
        try {
            friendRepository.updateOnlineStatusFromPush(content)
        } catch (e: Exception) {
            Log.e(TAG, "Handle friend online status error", e)
        }
    }
    
    override suspend fun onFriendDndChanged(friendId: Long, isDnd: Boolean) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        try {
            val chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, friendId)
            chatDao.setDnd(chatId, ownerId, isDnd)
        } catch (e: Exception) {
            Log.e(TAG, "Handle friend DND change error", e)
        }
    }
    
    override suspend fun onFriendTopChanged(friendId: Long, isTop: Boolean) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        try {
            val chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, friendId)
            chatDao.setTop(chatId, ownerId, isTop, System.currentTimeMillis())
        } catch (e: Exception) {
            Log.e(TAG, "Handle friend top change error", e)
        }
    }
    
    override suspend fun onGroupMessageReceived(message: WsMessageData, isSelfSend: Boolean, groupId: Long) {
        val ownerId = currentUserId
        if (ownerId == 0L) {
            Log.e(TAG, "[group] drop message: ownerId=0, type=${message.type}, id=${message.id}, groupId=$groupId")
            return
        }
        
        try {
            // if )
            if (MessageType.isRtcGroupMessage(message.type)) {
                if (message.type == MessageType.RTC_GROUP_INFO) {
                    onGroupRtcMessage(message, groupId)
                    return
                }
                onGroupRtcMessage(message, groupId)
                return
            }
            
            // if || msgType.isTip || msgType.isAction)
            val isNormal = MessageType.isNormalMessage(message.type)
            val isTip = MessageType.isTipMessage(message.type)
            val isAction = MessageType.isActionMessage(message.type)
            
            if (isNormal || isTip || isAction) {
                val chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, groupId)

                val existing = if (message.id > 0) {
                    messageDao.getMessageByIdAndChatId(message.id, chatId, ownerId)
                } else {
                    null
                }
                val messageEntity = if (existing != null) {
                    // 如果消息已存在，则更新消息数据
                    // 更新现有消息的属性
                    existing.copy(
                        content = message.content,
                        sendTime = message.sendTime,
                        status = message.status,
                        readedCount = message.readedCount,
                        receiptOk = message.receiptOk,
                        atUserIds = message.atUserIds?.joinToString(","),
                        quoteMessageId = message.quoteMessageId,
                        quoteMessageJson = message.quoteMessage?.let { 
                            JsonUtils.toJson(it)
                        } ?: existing.quoteMessageJson
                    )
                } else {
                    // 插入时间提示
                    maybeInsertTimeTip(chatId, message.sendTime, ownerId)
                    
                    // 创建消息实体
                    createMessageEntity(message, chatId, isSelfSend, true, groupId, ownerId)
                }
                
                
                // 添加到缓存
                messageCacheManager.addMessage(messageEntity)

                // 安全更新游标：仅当消息 ID 大于当前最大值时才更新
                if (message.id > 0) {
                    val currentMax = tokenManager.getMaxGroupMessageId(ownerId)
                    if (message.id > currentMax) {
                        tokenManager.saveMaxGroupMessageId(ownerId, message.id)
                    }
                }
                // 即使消息已存在，也要更新会话
                updateChatWithMessage(
                    chatId = chatId,
                    targetId = groupId,
                    isGroup = true,
                    message = messageEntity,
                    selfSend = isSelfSend,
                    ownerId = ownerId,
                    sendNickName = message.sendNickName // chat.sendNickName


                )
                
                // 通知刷新会话列表
                globalStateManager.notifyRefreshChats()

                // TIP_TEXT 消息通常表示群成员变动，需要刷新群成员列表
                if (isTip && message.type == MessageType.TIP_TEXT) {
                    withContext(Dispatchers.IO) {
                        try {
                            groupRepository.syncGroupMembers(groupId)
                        } catch (e: Exception) {
                            Log.e("BoxIM", "[群聊消息] 刷新群成员失败", e)
                        }
                    }
                }
                
                // if && msg.status != enums.MESSAGE_STATUS.READED)
                if (!isSelfSend && 
                    MessageType.isNormalMessage(message.type) && 
                    message.status != MessageStatusConst.READED) {
                    val chat = chatDao.getChatById(chatId, ownerId)
                    if (chat?.isDnd != true && !globalStateManager.isLoadingOfflineMessages.value) {
                        globalStateManager.notifyNewMessage(
                            MessageTipEvent(
                                chatId = chatId,
                                chatName = chat?.showName ?: "群聊",
                                messageType = message.type,
                                content = getContentPreview(message.type, message.content),
                                isGroup = true
                            )
                        )
                        appStateManager.playAudioTip()
                    }
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "[群聊消息] 处理消息出错: id=${message.id}, type=${message.type}, groupId=$groupId", e)
            e.printStackTrace()
        }
    }
    
    override suspend fun onGroupReadedReceived(groupId: Long) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        try {
            val chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, groupId)
            chatDao.resetUnreadCount(chatId, ownerId)
            chatDao.resetAtMessage(chatId, ownerId)
        } catch (e: Exception) {
            Log.e(TAG, "Handle group readed error", e)
        }
    }
    
    override suspend fun onGroupReceiptReceived(groupId: Long, messageId: Long, readedCount: Int, receiptOk: Boolean) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        try {
            // 更新数据库 -
            messageDao.updateMessageReceipt(messageId, ownerId, readedCount, receiptOk)
            
            // 通知缓存更新
            val chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, groupId)
            val message = messageDao.getMessageById(messageId, ownerId)
            if (message != null) {
                messageCacheManager.updateMessage(message)
            } else {
                Log.w(TAG, "[群回执] 未找到消息: messageId=$messageId")
            }
            
        } catch (e: Exception) {
            Log.e(TAG, "Handle group receipt error", e)
        }
    }
    
    override suspend fun onGroupRecallReceived(message: WsMessageData, groupId: Long) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        try {
            val recallMessageId = message.content.toLongOrNull() ?: return
            val chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, groupId)
            applyRecallToMessage(
                ownerId = ownerId,
                chatId = chatId,
                recalledMessageId = recallMessageId,
                recallSenderId = message.sendId,
                recallSenderNickName = message.sendNickName,
                isGroup = true,
                eventSendTime = message.sendTime
            )
            
        } catch (e: Exception) {
            Log.e(TAG, "Handle group recall error", e)
        }
    }
    
    override suspend fun onGroupCreated(content: String) {
        if (content.isBlank()) {
            return
        }

        when (val result = groupRepository.upsertGroupFromPush(content)) {
            is Result.Success -> {
            }
            is Result.Error -> {
                Log.e(TAG, "[GROUP_NEW] Failed to upsert group from push", result.exception)
            }

            Result.Loading -> TODO()
        }
    }
    
    override suspend fun onGroupDeleted(groupId: Long) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        try {
            val chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, groupId)
            chatDao.deleteChat(chatId, ownerId)
            messageCacheManager.clearChat(chatId, ownerId)
        } catch (e: Exception) {
            Log.e(TAG, "Handle group deleted error", e)
        }
    }
    
    override suspend fun onGroupTopMessageChanged(groupId: Long, content: String?) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        try {
            // 解析置顶消息 - let topMessage = msg.content ? JSON.parse: null
            val topMessageId = if (content.isNullOrEmpty()) {
                // content 为空表示移除置顶
                null
            } else {
                // content 是 JSON 格式的置顶消息，解析获取 messageId
                try {
                    val topMessageJson = com.boxim.core.common.util.JsonUtils.fromJson<Map<String, Any>>(content)
                    (topMessageJson?.get("id") as? Number)?.toLong()
                } catch (e: Exception) {
                    Log.e(TAG, "[置顶消息] 解析失败: content=$content", e)
                    null
                }
            }
            
            
            // 通知全局状态管理器，触发 UI 更新
            globalStateManager.notifyGroupTopMessageChanged(groupId, topMessageId)
        } catch (e: Exception) {
            Log.e(TAG, "[置顶消息] 处理失败", e)
        }
    }
    
    override suspend fun onGroupDndChanged(groupId: Long, isDnd: Boolean) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        try {
            val chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, groupId)
            chatDao.setDnd(chatId, ownerId, isDnd)
        } catch (e: Exception) {
            Log.e(TAG, "Handle group DND change error", e)
        }
    }
    
    override suspend fun onGroupTopChanged(groupId: Long, isTop: Boolean) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        try {
            val chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, groupId)
            chatDao.setTop(chatId, ownerId, isTop, System.currentTimeMillis())
        } catch (e: Exception) {
            Log.e(TAG, "Handle group top change error", e)
        }
    }
    
    override suspend fun onGroupAllMutedChanged(groupId: Long, isAllMuted: Boolean) {
        // 群禁言由 GroupRepository 处理
    }
    
    override suspend fun onGroupMemberMutedChanged(groupId: Long, isMuted: Boolean) {
        // 群成员禁言由 GroupRepository 处理
    }
    
    /**
     /**
      /**
       /**
        /**
         /**
          * 完全 insertPrivateMessage RTC 处理
          * 处理流程
          * 1. 判断是否为 RTC_SETUP_* 消息
          * 2. 如果是来电，导航到通话页面
          * 3. 发送 WS_RTC_PRIVATE 事件给通话页面处理
          */
    override suspend fun onPrivateRtcMessage(message: WsMessageData, friendId: Long) {
        // RTC 已裁剪：忽略信令，不入 CallManager
    }
    
    override suspend fun onGroupRtcMessage(message: WsMessageData, groupId: Long) {
        // RTC 已裁剪：忽略信令，不入 CallManager
    }
    
    override suspend fun onSystemReadedReceived() {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        try {
            val chatId = ChatEntity.createChatId(ChatEntity.TYPE_SYSTEM, 0)
            chatDao.resetUnreadCount(chatId, ownerId)
        } catch (e: Exception) {
            Log.e(TAG, "Handle system readed error", e)
        }
    }
    
    override suspend fun onSystemMessageReceived(message: WsMessageData) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        try {
            val chatId = ChatEntity.createChatId(ChatEntity.TYPE_SYSTEM, 0)
            
            val lastContent = when (message.type) {
                MessageType.SYSTEM_MESSAGE -> message.title ?: message.content
                else -> getContentPreview(message.type, message.content)
            }
            
            val shouldIncrementUnread = message.status != MessageStatusConst.READED && 
                message.status != MessageStatusConst.RECALL && 
                message.type != MessageType.TIP_TEXT
            
            val messageEntity = createMessageEntity(message, chatId, false, false, 0, ownerId)
            messageCacheManager.addMessage(messageEntity)
            
            // 更新系统消息会话
            val existingChat = chatDao.getChatById(chatId, ownerId)
            if (existingChat != null) {
                val updated = existingChat.copy(
                    lastContent = lastContent,
                    lastSendTime = message.sendTime,
                    unreadCount = if (shouldIncrementUnread) existingChat.unreadCount + 1 else existingChat.unreadCount,
                    updateTime = System.currentTimeMillis()
                )
                chatDao.updateChat(updated)
            } else {
                val chat = ChatEntity(
                    id = chatId,
                    ownerId = ownerId,
                    type = ChatEntity.TYPE_SYSTEM,
                    targetId = 0,
                    showName = "系统通知",
                    headImage = null,
                    lastContent = lastContent,
                    lastSendTime = message.sendTime,
                    unreadCount = if (shouldIncrementUnread) 1 else 0,
                    updateTime = System.currentTimeMillis()
                )
                chatDao.insertChat(chat)
            }
            
            globalStateManager.notifyRefreshChats()
        } catch (e: Exception) {
            Log.e(TAG, "Handle system message error", e)
        }
    }
    
    override suspend fun onUserBanned(reason: String) {
    }
    
    override suspend fun onUserUnregistered() {
        globalStateManager.notifyUserUnregistered()
    }
    
    
    private suspend fun maybeInsertTimeTip(chatId: String, sendTime: Long, ownerId: Long) {
        com.boxim.feature.chat.data.repository.maybeInsertTimeTip(
            chatId = chatId,
            sendTime = sendTime,
            ownerId = ownerId,
            lastTimeTipMap = lastTimeTipMap,
            timeTipInterval = TIME_TIP_INTERVAL,
            messageCacheManager = messageCacheManager,
        )
    }

    private fun injectTimeTips(list: List<Message>, chatId: String): List<Message> {
        return com.boxim.feature.chat.data.repository.injectTimeTips(
            list = list,
            chatId = chatId,
            timeTipInterval = TIME_TIP_INTERVAL,
        )
    }

    private fun createTimeTipMessage(chatId: String, sendTime: Long): Message = Message(
        id = -sendTime,
        chatId = chatId,
        tmpId = null,
        sendId = 0L,
        recvId = null,
        groupId = null,
        type = MessageType.TIP_TIME,
        content = "",
        sendTime = sendTime,
        status = MessageStatus.PENDING,
        selfSend = false,
        readedCount = 0,
        atUserIds = null,
        quoteMessageId = null,
        isDeleted = false,
        localPath = null,
        receipt = false
    )
    
    private fun createMessageEntity(
        message: WsMessageData,
        chatId: String,
        isSelfSend: Boolean,
        isGroup: Boolean,
        targetId: Long,
        ownerId: Long
    ): MessageEntity {
        return com.boxim.feature.chat.data.repository.createMessageEntity(
            message = message,
            chatId = chatId,
            isSelfSend = isSelfSend,
            isGroup = isGroup,
            targetId = targetId,
            ownerId = ownerId,
        )
    }

    override fun observeChats(): Flow<List<Chat>> {
        val ownerId = currentUserId
        // ownerId 为 0 时 Room 查询本身就不会返回当前用户数据，这里保持行为与之前一致
        return combine(
            chatDao.observeAllChats(ownerId),
            friendRepository.observeFriends()
        ) { chatEntities, friends ->
            // 先构建内存映射，避免对每个会话重复查询数据库
            val friendOnlineMap = friends.associateBy { it.id }

            chatEntities.map { entity ->
                val isOnline = if (entity.type == ChatEntity.TYPE_PRIVATE) {
                    friendOnlineMap[entity.targetId]?.online ?: false
                } else {
                    false
                }
                entity.toDomain(isOnline)
            }
        }.distinctUntilChanged { old, new ->
            if (old.size != new.size) return@distinctUntilChanged false
            old.zip(new).all { (a, b) ->
                a.id == b.id &&
                    a.unreadCount == b.unreadCount &&
                    a.lastSendTime == b.lastSendTime &&
                    a.showName == b.showName &&
                    a.headImage == b.headImage &&
                    a.isTop == b.isTop &&
                    a.isDnd == b.isDnd &&
                    a.isOnline == b.isOnline
            }
        }
    }

    override suspend fun getChat(chatId: String): Chat? {
        return chatDao.getChatById(chatId, currentUserId)?.toDomain()
    }

    override fun observeMessages(chatId: String): Flow<List<Message>> {
        return messageCacheManager.observeMessages(chatId, currentUserId).map { entities ->
            injectTimeTips(entities.map { it.toDomain() }, chatId)
        }
    }

    override suspend fun getMessagesWithTimeTips(chatId: String): List<Message> {
        val entities = messageCacheManager.getMessages(chatId, currentUserId)
        return injectTimeTips(entities.map { it.toDomain() }, chatId)
    }

    override suspend fun getMessageCount(chatId: String): Int {
        return messageDao.getRecentMessages(chatId, currentUserId, 10000).size
    }

    override suspend fun searchMessages(
        chatId: String,
        keyword: String,
        limit: Int,
        offset: Int
    ): List<Message> {
        return messageDao.searchMessages(chatId, currentUserId, keyword, limit, offset)
            .map { it.toDomain() }
    }

    override suspend fun sendMessage(message: Message): Result<Message> {
        val ownerId = currentUserId
        if (ownerId == 0L) return Result.Error(Exception("用户未登录"))
        
        return try {
            // 1. 先保存本地消息
            // 临时消息使用时间戳作为 id，服务器返回后更新为真实 id
            val tmpId = System.currentTimeMillis()
            val tmpIdStr = tmpId.toString()
            val localMessage = MessageEntity(
                id = tmpId,
                ownerId = ownerId,
                chatId = message.chatId,
                tmpId = tmpIdStr,
                sendId = ownerId,
                recvId = message.recvId,
                groupId = message.groupId,
                type = message.type,
                content = message.content,
                sendTime = System.currentTimeMillis(),
                status = MessageStatus.SENDING.value,
                selfSend = true,
                receipt = message.receipt, // 回执消息标记


                readedCount = 0,
                atUserIds = message.atUserIds?.joinToString(","),
                quoteMessageId = message.quoteMessageId,
                isDeleted = false,
                localPath = message.localPath
            )
            // 先插入数据库和缓存
            messageCacheManager.addMessage(localMessage)
            
            // 2. 调用 API 发送消息
            val request = MessageRequest(
                recvId = message.recvId,
                groupId = message.groupId,
                content = message.content,
                type = message.type,
                atUserIds = message.atUserIds,
                quoteMessageId = message.quoteMessageId,
                receipt = message.receipt // 使用消息的回执标记


            )
            
            val response = if (message.groupId != null) {
                messageApi.sendGroupMessage(request)
            } else {
                messageApi.sendPrivateMessage(request)
            }
            
            if (response.code == 200 && response.data != null) {
                val serverData = response.data!!
                
                // 3. 更新本地消息为服务器返回的数据
                // tmpMessage.quoteMessage = m.quoteMessage
                val quoteMessageJson = serverData.quoteMessage?.let { quote ->
                    try {
                        org.json.JSONObject().apply {
                            put("id", quote.id)
                            put("sendId", quote.sendId)
                            put("sendNickName", quote.sendNickName)
                            put("type", quote.type)
                            put("content", quote.content)
                        }.toString()
                    } catch (e: Exception) {
                        Log.e(TAG, "[发送消息] 序列化引用消息失败", e)
                        null
                    }
                }
                
                // 本地时间可能与服务器时间有偏差，导致排序混乱
                val sentMessage = localMessage.copy(
                    id = serverData.id,
                    tmpId = tmpIdStr,
                    sendTime = serverData.sendTime, // 使用服务器时间，确保时间源统一


                    status = serverData.status,
                    content = serverData.content ?: message.content,
                    quoteMessageJson = quoteMessageJson ?: localMessage.quoteMessageJson // 保存引用消息


                )
                
                // 检查服务器返回的消息 ID 是否已存在
                // 必须，否则私聊和群聊的消息 ID 可能冲突
                val existingMessage = messageDao.getMessageByIdAndChatId(serverData.id, message.chatId, ownerId)
                
                if (existingMessage != null) {
                    // 消息已存在，删除临时消息
                    messageDao.deleteMessageByTmpId(tmpIdStr, ownerId)
                    messageCacheManager.deleteMessageByTmpId(message.chatId, ownerId, tmpIdStr)
                } else {
                    // WebSocket 尚未收到，更新临时消息为服务器返回的数据
                    // 1. 先更新数据库中的 id、status、quoteMessageJson 和 sendTime
                    // tmpMessage.quoteMessage = m.quoteMessage
                    messageDao.updateMessageByTmpId(tmpIdStr, ownerId, serverData.id, serverData.status, quoteMessageJson, serverData.sendTime)
                    
                    // 2. 更新缓存
                    messageCacheManager.updateMessageByTmpId(message.chatId, ownerId, tmpIdStr, sentMessage)
                }
                
                // 4. 更新会话
                updateChatWithMessage(
                    chatId = message.chatId,
                    targetId = message.groupId ?: message.recvId ?: 0L,
                    isGroup = message.groupId != null,
                    message = sentMessage,
                    selfSend = true,
                    ownerId = ownerId
                )
                
                Result.Success(sentMessage.toDomain())
            } else {
                // 发送失败，更新本地消息状态
                val failedMessage = localMessage.copy(status = MessageStatus.FAILED.value)
                messageCacheManager.updateMessage(failedMessage)
                Log.e(TAG, "Send message failed: ${response.message}")
                Result.Error(Exception(response.message ?: "发送失败"))
            }
        } catch (e: Exception) {
            Log.e(TAG, "Send message error", e)
            Result.Error(e)
        }
    }

    override suspend fun insertLocalMessage(message: Message) {
        val ownerId = currentUserId
        val tmpIdStr = message.tmpId ?: return
        val localMessage = MessageEntity(
            id = message.id,
            ownerId = ownerId,
            chatId = message.chatId,
            tmpId = tmpIdStr,
            sendId = ownerId,
            recvId = message.recvId,
            groupId = message.groupId,
            type = message.type,
            content = message.content,
            sendTime = message.sendTime,
            status = MessageStatus.SENDING.value,
            selfSend = true,
            receipt = message.receipt,
            readedCount = 0,
            atUserIds = message.atUserIds?.joinToString(","),
            quoteMessageId = message.quoteMessageId,
            isDeleted = false,
            localPath = message.localPath
        )
        messageCacheManager.addMessage(localMessage)
    }

    override suspend fun insertSentPrivateMessage(
        recvId: Long,
        type: Int,
        content: String,
        serverId: Long,
        sendTime: Long,
        status: Int
    ) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        val chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, recvId)
        // 服务端未返回 id 时用负时间戳避免主键冲突，后续 WebSocket 回显可覆盖
        val messageId = if (serverId > 0) serverId else -System.currentTimeMillis()
        maybeInsertTimeTip(chatId, sendTime, ownerId)
        val messageEntity = MessageEntity(
            id = messageId,
            ownerId = ownerId,
            chatId = chatId,
            tmpId = null,
            sendId = ownerId,
            recvId = recvId,
            groupId = null,
            type = type,
            content = content,
            sendTime = sendTime,
            status = status,
            selfSend = true,
            receipt = false,
            readedCount = 0,
            atUserIds = null,
            quoteMessageId = null,
            quoteMessageJson = null,
            isDeleted = false,
            localPath = null
        )
        messageCacheManager.addMessage(messageEntity)
        if (serverId > 0) {
            val currentMax = tokenManager.getMaxPrivateMessageId(ownerId)
            if (serverId > currentMax) {
                tokenManager.saveMaxPrivateMessageId(ownerId, serverId)
            }
        }
        updateChatWithMessage(chatId, recvId, false, messageEntity, true, ownerId)
        globalStateManager.notifyRefreshChats()
    }

    override suspend fun sendMessageAfterUpload(chatId: String, tmpId: String, newContent: String): Result<Message> {
        val ownerId = currentUserId
        if (ownerId == 0L) return Result.Error(Exception("用户未登录"))
        val entity = messageDao.getMessageByTmpId(tmpId, ownerId) ?: return Result.Error(Exception("临时消息不存在"))
        messageDao.updateContentByTmpId(tmpId, ownerId, newContent)
        messageCacheManager.updateContentByTmpId(chatId, ownerId, tmpId, newContent)
        return try {
            val request = MessageRequest(
                recvId = entity.recvId,
                groupId = entity.groupId,
                content = newContent,
                type = entity.type,
                atUserIds = entity.atUserIds?.split(",")?.mapNotNull { it.toLongOrNull() },
                quoteMessageId = entity.quoteMessageId,
                receipt = entity.receipt
            )
            val response = if (entity.groupId != null) {
                messageApi.sendGroupMessage(request)
            } else {
                messageApi.sendPrivateMessage(request)
            }
            if (response.code == 200 && response.data != null) {
                val serverData = response.data!!
                val quoteMessageJson = serverData.quoteMessage?.let { quote ->
                    try {
                        org.json.JSONObject().apply {
                            put("id", quote.id)
                            put("sendId", quote.sendId)
                            put("sendNickName", quote.sendNickName)
                            put("type", quote.type)
                            put("content", quote.content)
                        }.toString()
                    } catch (e: Exception) { null }
                }
                val sentMessage = entity.copy(
                    id = serverData.id,
                    tmpId = tmpId,
                    sendTime = serverData.sendTime,
                    status = serverData.status,
                    content = serverData.content ?: newContent,
                    quoteMessageJson = quoteMessageJson ?: entity.quoteMessageJson
                )
                val existingMessage = messageDao.getMessageByIdAndChatId(serverData.id, chatId, ownerId)
                if (existingMessage != null) {
                    messageDao.deleteMessageByTmpId(tmpId, ownerId)
                    messageCacheManager.deleteMessageByTmpId(chatId, ownerId, tmpId)
                } else {
                    messageDao.updateMessageByTmpId(tmpId, ownerId, serverData.id, serverData.status, quoteMessageJson, serverData.sendTime)
                    messageCacheManager.updateMessageByTmpId(chatId, ownerId, tmpId, sentMessage)
                }
                updateChatWithMessage(
                    chatId = chatId,
                    targetId = entity.groupId ?: entity.recvId ?: 0L,
                    isGroup = entity.groupId != null,
                    message = sentMessage,
                    selfSend = true,
                    ownerId = ownerId
                )
                Result.Success(sentMessage.toDomain())
            } else {
                val failedMessage = entity.copy(status = MessageStatus.FAILED.value)
                messageCacheManager.updateMessage(failedMessage)
                Result.Error(Exception(response.message ?: "发送失败"))
            }
        } catch (e: Exception) {
            val failedMessage = entity.copy(status = MessageStatus.FAILED.value)
            messageCacheManager.updateMessage(failedMessage)
            Result.Error(e)
        }
    }

    override suspend fun setLocalMessageFailed(chatId: String, tmpId: String) {
        val ownerId = currentUserId
        val entity = messageDao.getMessageByTmpId(tmpId, ownerId) ?: return
        val failed = entity.copy(status = MessageStatus.FAILED.value)
        messageCacheManager.updateMessage(failed)
    }

    override suspend fun deleteMessageByTmpId(chatId: String, tmpId: String) {
        val ownerId = currentUserId
        messageDao.deleteMessageByTmpId(tmpId, ownerId)
        messageCacheManager.deleteMessageByTmpId(chatId, ownerId, tmpId)
    }

    override suspend fun refreshMessagesFromDb(chatId: String) {
        messageCacheManager.reloadChatFromDbAndNotify(chatId, currentUserId)
    }

    override suspend fun loadOfflineMessages(): Result<Unit> {
        val ownerId = currentUserId
        if (ownerId == 0L) {
            Log.e(TAG, "[离线消息] ownerId 为 0，跳过加载")
            return Result.Error(Exception("用户未登录"))
        }
        ensureCallbackRegistered()

        val dbPrivateMaxId = messageCacheManager.getMaxPrivateMessageId(ownerId)
        val dbGroupMaxId = messageCacheManager.getMaxGroupMessageId(ownerId)
        val savedPrivateMaxId = tokenManager.getMaxPrivateMessageId(ownerId)
        val savedGroupMaxId = tokenManager.getMaxGroupMessageId(ownerId)
        val maxPrivateId = maxOf(dbPrivateMaxId, savedPrivateMaxId)
        val maxGroupId = maxOf(dbGroupMaxId, savedGroupMaxId)

        var privateCount = 0
        var groupCount = 0

        // 私聊和群聊离线拉取独立容错：一方失败不影响另一方
        coroutineScope {
            val privateJob = async {
                try {
                    val response = chatApi.loadPrivateOfflineMessages(maxPrivateId)
                    val data = response.data
                    if (response.code == 200 && data != null && data.isNotEmpty()) {
                        processOfflineMessages(data, isGroup = false, ownerId = ownerId)
                        privateCount = data.size
                    }
                    Unit
                } catch (e: kotlinx.coroutines.CancellationException) {
                    throw e
                } catch (e: Exception) {
                    Log.e(TAG, "[离线消息] 私聊加载失败，不影响群聊: ${e.message}", e)
                }
            }
            val groupJob = async {
                try {
                    val response = chatApi.loadGroupOfflineMessages(maxGroupId)
                    val data = response.data
                    if (response.code == 200 && data != null && data.isNotEmpty()) {
                        processOfflineMessages(data, isGroup = true, ownerId = ownerId)
                        groupCount = data.size
                    }
                    Unit
                } catch (e: kotlinx.coroutines.CancellationException) {
                    throw e
                } catch (e: Exception) {
                    Log.e(TAG, "[离线消息] 群聊加载失败，不影响私聊: ${e.message}", e)
                }
            }
            privateJob.await()
            groupJob.await()
        }

        Log.i(TAG, "[校验-离线消息] 拉取完成 私聊=$privateCount 群聊=$groupCount 合计=${privateCount + groupCount}")
        return Result.Success(Unit)
    }

    override suspend fun markAsRead(chatId: String): Result<Unit> {
        val ownerId = currentUserId
        if (ownerId == 0L) return Result.Error(Exception("用户未登录"))
        
        return try {
            val parts = chatId.split("_")
            if (parts.size != 2) {
                Log.e(TAG, "[标记已读] 无效的 chatId: $chatId")
                return Result.Error(IllegalArgumentException("Invalid chatId: $chatId"))
            }

            val type = parts[0]
            val targetId = parts[1].toLong()
            
            // 先检查当前未读数
            val chat = chatDao.getChatById(chatId, ownerId)
            val currentUnread = chat?.unreadCount ?: 0
            if (currentUnread > 0) {
                when (type) {
                    ChatEntity.TYPE_PRIVATE -> chatApi.markPrivateAsRead(targetId)
                    ChatEntity.TYPE_GROUP -> chatApi.markGroupAsRead(targetId)
                }
                chatDao.resetUnreadCount(chatId, ownerId)
                globalStateManager.notifyRefreshChats()
            }

            Result.Success(Unit)
        } catch (e: kotlinx.coroutines.CancellationException) {
            // 协程取消属于正常流程，不应作为“已读失败”日志
            throw e
        } catch (e: Exception) {
            Log.e(TAG, "[标记已读] 失败: ${e.message}", e)
            Result.Error(e)
        }
    }

    override suspend fun markPrivateAsReadApi(friendId: Long): Result<Unit> {
        return try {
            val response = chatApi.markPrivateAsRead(friendId)
            if (response.code == 200) {
                Result.Success(Unit)
            } else {
                Log.e(TAG, "[已读API] 私聊失败: ${response.message}")
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Log.e(TAG, "[已读API] 私聊异常: ${e.message}", e)
            Result.Error(e)
        }
    }

    override suspend fun markGroupAsReadApi(groupId: Long): Result<Unit> {
        return try {
            val response = chatApi.markGroupAsRead(groupId)
            if (response.code == 200) {
                Result.Success(Unit)
            } else {
                Log.e(TAG, "[已读API] 群聊失败: ${response.message}")
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Log.e(TAG, "[已读API] 群聊异常: ${e.message}", e)
            Result.Error(e)
        }
    }

    override suspend fun resetLocalUnreadCount(chatId: String) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        try {
            chatDao.resetUnreadCount(chatId, ownerId)
        } catch (e: Exception) {
            Log.e(TAG, "[本地未读] 失败: ${e.message}", e)
        }
    }

    override suspend fun resetAtMessage(chatId: String) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        try {
            chatDao.resetAtMessage(chatId, ownerId)
            globalStateManager.notifyRefreshChats()
        } catch (e: Exception) {
            Log.e(TAG, "[@标记] 清除失败: ${e.message}", e)
        }
    }

    override suspend fun recallMessage(messageId: Long, isGroup: Boolean): Result<Unit> {
        val ownerId = currentUserId
        if (ownerId == 0L) return Result.Error(Exception("用户未登录"))
        
        return try {
            val response = if (isGroup) {
                messageApi.recallGroupMessage(messageId)
            } else {
                messageApi.recallPrivateMessage(messageId)
            }
            
            if (response.code == 200) {
                val originalMessage = messageDao.getMessageById(messageId, ownerId)
                
                if (originalMessage != null) {
                    applyRecallToMessage(
                        ownerId = ownerId,
                        chatId = originalMessage.chatId,
                        recalledMessageId = messageId,
                        recallSenderId = ownerId,
                        recallSenderNickName = null,
                        isGroup = isGroup,
                        eventSendTime = System.currentTimeMillis()
                    )
                }
                
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message ?: "撤回失败"))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun deleteChat(chatId: String) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        chatDao.deleteChat(chatId, ownerId)
        messageCacheManager.clearChat(chatId, ownerId)
    }

    override suspend fun setChatTop(chatId: String, isTop: Boolean) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        val parts = chatId.split("_")
        if (parts.size != 2) return

        val type = parts[0]
        val targetId = parts[1].toLong()

        try {
            when (type) {
                ChatEntity.TYPE_PRIVATE -> {
                    friendApi.setTop(FriendTopRequest(targetId, isTop))
                }
                ChatEntity.TYPE_GROUP -> {
                    groupApi.setTop(GroupTopRequest(targetId, isTop))
                }
            }
            chatDao.setTop(chatId, ownerId, isTop, System.currentTimeMillis())
        } catch (e: Exception) {
            Log.e(TAG, "Set top failed", e)
        }
    }

    override suspend fun setChatDnd(chatId: String, isDnd: Boolean) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        val parts = chatId.split("_")
        if (parts.size != 2) return

        val type = parts[0]
        val targetId = parts[1].toLong()

        try {
            when (type) {
                ChatEntity.TYPE_PRIVATE -> {
                    friendApi.setDnd(FriendDndRequest(targetId, isDnd))
                }
                ChatEntity.TYPE_GROUP -> {
                    groupApi.setDnd(GroupDndRequest(targetId, isDnd))
                }
            }
            chatDao.setDnd(chatId, ownerId, isDnd)
        } catch (e: Exception) {
            Log.e(TAG, "Set dnd failed", e)
        }
    }
    
    override suspend fun deleteLocalMessage(messageId: Long) {
        val ownerId = currentUserId
        if (ownerId == 0L) {
            Log.e(TAG, "[删除消息] 用户未登录")
            return
        }
        
        try {
            // 获取消息信息以便删除缓存
            val message = messageDao.getMessageById(messageId, ownerId)
            if (message != null) {
                // 删除数据库
                messageDao.deleteMessage(messageId, ownerId)
                // 删除缓存
                messageCacheManager.deleteMessage(message.chatId, ownerId, messageId)
                
                // 更新会话最后内容
                val chatMessages = messageDao.getRecentMessages(message.chatId, ownerId, 1)
                if (chatMessages.isNotEmpty()) {
                    val lastMessage = chatMessages.first()
                    chatDao.updateLastContent(
                        message.chatId, 
                        ownerId, 
                        getContentPreview(lastMessage.type, lastMessage.content),
                        lastMessage.sendTime
                    )
                } else {
                    // 没有消息了，清空最后内容
                    chatDao.updateLastContent(message.chatId, ownerId, "", 0L)
                }
                
                // 通知刷新会话列表
                globalStateManager.notifyRefreshChats()
            } else {
                Log.w(TAG, "Message not found for deletion: $messageId")
            }
        } catch (e: Exception) {
            Log.e(TAG, "Delete local message failed", e)
        }
    }
    
    override suspend fun getRecentChats(limit: Int): List<Chat> {
        return chatDao.getRecentChats(currentUserId, limit).map { it.toDomain() }
    }

    override suspend fun cleanMessages(chatId: String): Result<Unit> {
        val ownerId = currentUserId
        if (ownerId == 0L) return Result.Error(Exception("用户未登录"))
        
        return try {
            messageCacheManager.clearChat(chatId, ownerId)
            chatDao.updateLastContent(chatId, ownerId, "", 0L, System.currentTimeMillis())
            chatDao.resetUnreadCount(chatId, ownerId)
            globalStateManager.notifyRefreshChats()
            Result.Success(Unit)
        } catch (e: Exception) {
            Log.e(TAG, "[清空消息] 清空失败", e)
            Result.Error(e)
        }
    }

    override suspend fun clearAllMessagesAndChatsForCurrentUser(): Result<Unit> {
        val ownerId = currentUserId
        if (ownerId == 0L) return Result.Error(Exception("用户未登录"))

        return try {
            // 1) 清空内存热缓存
            messageCacheManager.clearAllByOwner(ownerId)
            // 2) 清空数据库消息与会话
            messageDao.clearAllByOwner(ownerId)
            chatDao.clearAllByOwner(ownerId)
            // 3) 刷新 UI
            globalStateManager.notifyRefreshChats()
            Result.Success(Unit)
        } catch (e: Exception) {
            Log.e(TAG, "[定时清理] 清空失败", e)
            Result.Error(e)
        }
    }
    
    override suspend fun openChat(
        type: String,
        targetId: Long,
        showName: String,
        headImage: String,
        isDnd: Boolean,
        isTop: Boolean
    ) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        val chatType = when (type) {
            "GROUP" -> ChatEntity.TYPE_GROUP
            "PRIVATE" -> ChatEntity.TYPE_PRIVATE
            "SYSTEM" -> ChatEntity.TYPE_SYSTEM
            else -> ChatEntity.TYPE_PRIVATE
        }
        val chatId = ChatEntity.createChatId(chatType, targetId)
        
        // 检查会话是否已存在
        val existing = chatDao.getChatById(chatId, ownerId)
        if (existing != null) {
            return
        }
        
        // 创建新会话
        val chatEntity = ChatEntity(
            id = chatId,
            ownerId = ownerId,
            type = chatType,
            targetId = targetId,
            showName = showName,
            headImage = headImage,
            lastContent = "",
            lastSendTime = System.currentTimeMillis(),
            unreadCount = 0,
            isDnd = isDnd,
            isTop = isTop
        )
        
        chatDao.insertChat(chatEntity)
    }

    private suspend fun processOfflineMessages(
        messages: List<OfflineMessageResponse>,
        isGroup: Boolean,
        ownerId: Long
    ) {
        val messageEntities = mutableListOf<MessageEntity>()
        val chatUpdates = mutableMapOf<String, Pair<MessageEntity, Int>>()
        val recallEvents = mutableListOf<Pair<String, OfflineMessageResponse>>() // chatId to recall msg


        var skippedCount = 0

        for ((index, msgResponse) in messages.withIndex()) {
            val chatId: String
            val targetId: Long

            if (isGroup) {
                val groupId = msgResponse.groupId
                if (groupId == null) {
                    skippedCount++
                    continue
                }
                chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, groupId)
                targetId = groupId
            } else {
                targetId = if (msgResponse.sendId == ownerId) {
                    msgResponse.recvId ?: continue
                } else {
                    msgResponse.sendId
                }
                chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, targetId)
            }

            val selfSend = msgResponse.sendId == ownerId

            // 离线撤回事件不作为“消息行”入库，否则 UI 会渲染为 RECALL 气泡
            if (msgResponse.type == MessageType.RECALL) {
                recallEvents.add(chatId to msgResponse)
                continue
            }

            val entity = MessageEntity(
                id = msgResponse.id,
                ownerId = ownerId,
                chatId = chatId,
                tmpId = null,
                sendId = msgResponse.sendId,
                recvId = msgResponse.recvId,
                groupId = msgResponse.groupId,
                type = msgResponse.type,
                content = msgResponse.content ?: "",
                sendTime = msgResponse.sendTime,
                status = msgResponse.status,
                selfSend = selfSend,
                readedCount = 0,
                atUserIds = msgResponse.atUserIds?.joinToString(","),
                quoteMessageId = msgResponse.quoteMessageId,
                isDeleted = false,
                localPath = null
            )

            messageEntities.add(entity)

            val current = chatUpdates[chatId]
            val newUnread = if (selfSend) 0 else 1
            if (current == null || entity.sendTime > current.first.sendTime) {
                chatUpdates[chatId] = entity to ((current?.second ?: 0) + newUnread)
            } else {
                chatUpdates[chatId] = current.first to (current.second + newUnread)
            }
        }

        if (messageEntities.isNotEmpty()) {
            // 离线导入走 DB-only 批量写，减少初始化阶段热缓存维护开销
            // 导入收口后会统一 notifyRefreshChats，确保 UI 最终一致
            messageCacheManager.addMessagesDbOnly(messageEntities)
        }

        // 处理离线撤回
        for ((chatId, recallMsg) in recallEvents) {
            val recalledMessageId = recallMsg.content?.toLongOrNull()
            if (recalledMessageId != null) {
                applyRecallToMessage(
                    ownerId = ownerId,
                    chatId = chatId,
                    recalledMessageId = recalledMessageId,
                    recallSenderId = recallMsg.sendId,
                    recallSenderNickName = recallMsg.sendNickName,
                    isGroup = isGroup,
                    eventSendTime = recallMsg.sendTime,
                    notifyRefresh = false
                )
            }
        }

        for ((chatId, data) in chatUpdates) {
            val (lastMessage, unreadCount) = data
            val parts = chatId.split("_")
            if (parts.size != 2) continue

            val targetId = parts[1].toLong()
            updateChatFromOffline(chatId, targetId, isGroup, lastMessage, unreadCount, ownerId)
        }
        // 保存最大消息 ID 到持久化存储，退出登录后重新登录时使用
        if (messageEntities.isNotEmpty()) {
            val maxId = messageEntities.maxOf { it.id }
            if (isGroup) {
                tokenManager.saveMaxGroupMessageId(ownerId, maxId)
            } else {
                tokenManager.saveMaxPrivateMessageId(ownerId, maxId)
            }
        }
        // 离线批处理收口后统一刷新一次，避免撤回分支中逐条触发 refresh 风暴
        globalStateManager.notifyRefreshChats()
        
    }

    private suspend fun applyRecallToMessage(
        ownerId: Long,
        chatId: String,
        recalledMessageId: Long,
        recallSenderId: Long,
        recallSenderNickName: String?,
        isGroup: Boolean,
        eventSendTime: Long,
        notifyRefresh: Boolean = true
    ) {
        val targetMessage = messageDao.getMessageById(recalledMessageId, ownerId) ?: return

        val tipContent = when {
            recallSenderId == ownerId -> appContext.getString(R.string.msg_recalled_self)
            targetMessage.sendId != recallSenderId -> appContext.getString(R.string.msg_recalled_admin)
            isGroup -> appContext.getString(
                R.string.msg_recalled_member,
                recallSenderNickName?.takeIf { it.isNotBlank() } ?: appContext.getString(R.string.user_default)
            )
            else -> appContext.getString(R.string.msg_recalled_other)
        }

        messageDao.updateMessageForRecall(
            messageId = recalledMessageId,
            ownerId = ownerId,
            newType = MessageType.TIP_TEXT,
            newContent = tipContent,
            newStatus = MessageStatusConst.RECALL
        )

        messageCacheManager.updateMessage(
            targetMessage.copy(
                type = MessageType.TIP_TEXT,
                content = tipContent,
                status = MessageStatusConst.RECALL
            )
        )

        downgradeQuotedMessagesOnRecall(
            chatId = chatId,
            ownerId = ownerId,
            recalledMessageId = recalledMessageId
        )

        chatDao.updateLastContent(chatId, ownerId, tipContent, eventSendTime)
        if (notifyRefresh) {
            globalStateManager.notifyRefreshChats()
        }
    }

    private suspend fun updateChatWithMessage(
        chatId: String,
        targetId: Long,
        isGroup: Boolean,
        message: MessageEntity,
        selfSend: Boolean,
        ownerId: Long,
        sendNickName: String? = null
    ) {
        val existingChat = chatDao.getChatById(chatId, ownerId)

        val contentPreview = getContentPreview(message.type, message.content)
        val atUserIds = message.atUserIds?.split(",")?.mapNotNull { it.toLongOrNull() }
        val atMe = atUserIds?.contains(ownerId) == true
        val atAll = atUserIds?.contains(-1L) == true

        // 获取最新的显示名称和头像
        val (showName, headImage, companyName) = if (isGroup) {
            val group = groupRepository.getGroupById(targetId).getOrNull()
            val name = group?.showName ?: "群聊 $targetId"
            val image = group?.headImageThumb ?: group?.headImage
            Triple(name, image, null) // 群聊没有公司名称


        } else {
            val friend = friendRepository.getFriendById(targetId)
            val name = friend?.showName ?: "用户 $targetId"
            val image = friend?.headImage
            val company = friend?.companyName // chat.companyName = friend.companyName


            Triple(name, image, company)
        }

        val finalSendNickName = if (isGroup && MessageType.isNormalMessage(message.type)) {
            sendNickName
        } else {
            null
        }
        
        if (existingChat != null) {
            val updated = existingChat.copy(
                showName = showName,
                headImage = headImage ?: existingChat.headImage,
                lastContent = contentPreview,
                lastSendTime = message.sendTime,
                unreadCount = if (selfSend) existingChat.unreadCount else existingChat.unreadCount + 1,
                atMe = existingChat.atMe || atMe,
                atAll = existingChat.atAll || atAll,
                lastAtMessageId = if (atMe || atAll) message.id else existingChat.lastAtMessageId,
                sendNickName = finalSendNickName, // chat.sendNickName


                companyName = companyName ?: existingChat.companyName, // chat.companyName


                updateTime = System.currentTimeMillis()
            )
            chatDao.updateChat(updated)
        } else {
            val chat = ChatEntity(
                id = chatId,
                ownerId = ownerId,
                type = if (isGroup) ChatEntity.TYPE_GROUP else ChatEntity.TYPE_PRIVATE,
                targetId = targetId,
                showName = showName,
                headImage = headImage,
                lastContent = contentPreview,
                lastSendTime = message.sendTime,
                unreadCount = if (selfSend) 0 else 1,
                atMe = atMe,
                atAll = atAll,
                lastAtMessageId = if (atMe || atAll) message.id else -1,
                sendNickName = finalSendNickName, // chat.sendNickName


                companyName = companyName, // chat.companyName


                updateTime = System.currentTimeMillis()
            )
            chatDao.insertChat(chat)
        }
    }

    private suspend fun updateChatFromOffline(
        chatId: String,
        targetId: Long,
        isGroup: Boolean,
        lastMessage: MessageEntity,
        unreadCount: Int,
        ownerId: Long
    ) {
        val existingChat = chatDao.getChatById(chatId, ownerId)
        val contentPreview = getContentPreview(lastMessage.type, lastMessage.content)

        val (showName, headImage, companyName) = if (isGroup) {
            val group = groupRepository.getGroupById(targetId).getOrNull()
            val name = group?.showName ?: "群聊 $targetId"
            val image = group?.headImageThumb ?: group?.headImage
            Triple(name, image, null) // 群聊没有公司名称


        } else {
            val friend = friendRepository.getFriendById(targetId)
            val name = friend?.showName ?: "用户 $targetId"
            val image = friend?.headImage
            val company = friend?.companyName // chat.companyName = friend.companyName


            Triple(name, image, company)
        }
        
        if (existingChat != null) {
            val updated = existingChat.copy(
                showName = showName,
                headImage = headImage,
                lastContent = contentPreview,
                lastSendTime = lastMessage.sendTime,
                unreadCount = existingChat.unreadCount + unreadCount,
                companyName = companyName ?: existingChat.companyName, // chat.companyName


                updateTime = System.currentTimeMillis()
            )
            chatDao.updateChat(updated)
        } else {
            val chat = ChatEntity(
                id = chatId,
                ownerId = ownerId,
                type = if (isGroup) ChatEntity.TYPE_GROUP else ChatEntity.TYPE_PRIVATE,
                targetId = targetId,
                showName = showName,
                headImage = headImage,
                lastContent = contentPreview,
                lastSendTime = lastMessage.sendTime,
                unreadCount = unreadCount,
                companyName = companyName, // chat.companyName


                updateTime = System.currentTimeMillis()
            )
            chatDao.insertChat(chat)
        }
    }

    private fun getContentPreview(type: Int, content: String): String {
        val uid = tokenManager.userId
        return when (type) {
            MessageType.TEXT -> content
            MessageType.MERGE_FORWARD -> {
                // 会话列表 lastContent：与 msg_type_merge_forward 一致
                val count = try {
                    val obj = org.json.JSONObject(content)
                    obj.optJSONArray("messages")?.length() ?: 0
                } catch (_: Exception) {
                    0
                }
                appContext.getString(R.string.msg_type_merge_forward, count)
            }
            MessageType.IMAGE -> "[图片]"
            MessageType.FILE -> {
                try {
                    val fileContent = MessageContentDecoder.decode<FileJsonContent>(content)
                    if (fileContent?.name != null) "[文件] ${fileContent.name}" else "[文件]"
                } catch (_: Exception) {
                    "[文件]"
                }
            }
            MessageType.VOICE -> {
                try {
                    val voiceContent = MessageContentDecoder.decode<VoiceJsonContent>(content)
                    "[语音] ${voiceContent?.duration ?: 0}\""
                } catch (_: Exception) {
                    "[语音]"
                }
            }
            MessageType.LOCATION -> {
                val prefix = appContext.getString(R.string.msg_type_location)
                val label = LocationMessageUtils.displayLabelFromContent(content)
                if (label.isNotBlank()) "$prefix $label" else prefix
            }
            MessageType.VIDEO -> "[视频]"
            MessageType.USER_CARD -> {
                try {
                    val cardContent = MessageContentDecoder.decode<UserCardJsonContent>(content)
                    if (cardContent?.nickName != null) "[个人名片] ${cardContent.nickName}" else "[个人名片]"
                } catch (_: Exception) {
                    "[个人名片]"
                }
            }
            MessageType.GROUP_CARD -> {
                try {
                    val cardContent = MessageContentDecoder.decode<GroupCardJsonContent>(content)
                    if (cardContent?.groupName != null) "[群名片] ${cardContent.groupName}" else "[群名片]"
                } catch (_: Exception) {
                    "[群名片]"
                }
            }
            MessageType.STICKER -> {
                try {
                    val stickerContent = MessageContentDecoder.decode<StickerJsonContent>(content)
                    if (stickerContent?.name != null) "[表情] ${stickerContent.name}" else "[表情]"
                } catch (_: Exception) {
                    "[表情]"
                }
            }
            MessageType.RECALL -> appContext.getString(R.string.msg_recalled)
            MessageType.TIP_TEXT -> I18nKeyedMessageFormatter.format(content, uid, appContext)
            MessageType.SYSTEM_MESSAGE -> I18nKeyedMessageFormatter.format(content, uid, appContext)
            MessageType.RTC_SETUP_VOICE -> "[语音通话]"
            MessageType.RTC_SETUP_VIDEO -> "[视频通话]"
            MessageType.ACT_RT_VOICE -> "[语音通话]"
            MessageType.ACT_RT_VIDEO -> "[视频通话]"
            else -> "[消息]"
        }
    }


    private fun ChatEntity.toDomain(isOnline: Boolean = false): Chat {
        return Chat(
            id = id,
            type = when (type) {
                ChatEntity.TYPE_PRIVATE -> ChatType.PRIVATE
                ChatEntity.TYPE_GROUP -> ChatType.GROUP
                else -> ChatType.SYSTEM
            },
            targetId = targetId,
            showName = showName,
            headImage = headImage,
            lastContent = lastContent,
            lastSendTime = lastSendTime,
            unreadCount = unreadCount,
            isDnd = isDnd,
            isTop = isTop,
            atMe = atMe,
            atAll = atAll,
            isOnline = isOnline,
            sendNickName = sendNickName,
            companyName = companyName
        )
    }

    private fun MessageEntity.toDomain(): Message {
        // 解析引用消息 JSON
        val quoteMessage = quoteMessageJson?.let { json ->
            try {
                val obj = org.json.JSONObject(json)
                Message(
                    id = obj.optLong("id", 0),
                    chatId = chatId, // 使用当前消息的 chatId


                    sendId = obj.optLong("sendId", 0),
                    type = obj.optInt("type", 0),
                    content = obj.optString("content", ""),
                    sendTime = obj.optLong("sendTime", 0),
                    status = MessageStatus.fromValue(obj.optInt("status", 0)),
                    selfSend = obj.optLong("sendId", 0) == this@ChatRepositoryImpl.currentUserId,
                    senderName = if (obj.has("sendNickName")) obj.optString("sendNickName") else null,
                    senderAvatar = if (obj.has("sendHeadImage")) obj.optString("sendHeadImage") else null
                )
            } catch (e: Exception) {
                Log.e(TAG, "解析引用消息JSON失败", e)
                null
            }
        }
        
        return Message(
            id = id,
            chatId = chatId,
            tmpId = tmpId,
            sendId = sendId,
            recvId = recvId,
            groupId = groupId,
            type = type,
            content = content,
            sendTime = sendTime,
            status = MessageStatus.fromValue(status),
            selfSend = selfSend,
            receipt = receipt,
            readedCount = readedCount,
            receiptOk = receiptOk,
            atUserIds = atUserIds?.split(",")?.mapNotNull { it.toLongOrNull() },
            quoteMessageId = quoteMessageId,
            quoteMessage = quoteMessage,
            isDeleted = isDeleted,
            localPath = localPath
        )
    }
    
    // 用于防止重复监听未读角标
    @Volatile
    private var unreadBadgeObserverStarted = false
    
    private fun startUnreadBadgeObserver() {
        if (unreadBadgeObserverStarted) {
            return
        }
        
        val ownerId = tokenManager.userId ?: return
        unreadBadgeObserverStarted = true
        
        
        scope.launch {
            chatDao.observeTotalUnreadCount(ownerId).collect { count ->
                val unreadCount = count ?: 0
                globalStateManager.updateTotalUnreadCount(unreadCount)
            }
        }

        // 每次会话列表刷新时都调用 refreshChatBadge
        scope.launch {
            globalStateManager.refreshChatsEvent.collect {
                refreshTotalUnreadCount()
            }
        }
    }
    
    private suspend fun refreshTotalUnreadCount() {
        val ownerId = tokenManager.userId ?: return
        try {
            val count = chatDao.getTotalUnreadCount(ownerId) ?: 0
            globalStateManager.updateTotalUnreadCount(count)
        } catch (e: Exception) {
            Log.e(TAG, "[未读角标] 刷新失败", e)
        }
    }
    
    /**
     /**
      /**
       /**
        /**
         /**
          * 清除当前用户的所有数据
          * 清除用户数据
          */
    private suspend fun clearAllUserData() {
        val ownerId = currentUserId
        
        try {
            messageCacheManager.clearAllByOwner(ownerId)
            favoriteDao.clearAllByOwner(ownerId)
            callbackRegistered = false
            unreadBadgeObserverStarted = false
            
        } catch (e: Exception) {
            Log.e(TAG, "[数据清理] 清除数据失败", e)
            throw e
        }
    }
    
    override suspend fun updateChatFromFriend(friendId: Long, showName: String, headImage: String?) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        val chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, friendId)
        val existingChat = chatDao.getChatById(chatId, ownerId)
        
        if (existingChat != null) {
            // 只有名称或头像变化时才更新
            if (existingChat.showName != showName || existingChat.headImage != headImage) {
                chatDao.updateChatInfo(chatId, ownerId, showName, headImage)
                globalStateManager.notifyRefreshChats()
            }
        }
    }
    
    override suspend fun updateChatFromUser(userId: Long, showName: String, headImage: String?) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        val chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, userId)
        val existingChat = chatDao.getChatById(chatId, ownerId)
        
        if (existingChat != null) {
            // 只有名称或头像变化时才更新
            if (existingChat.showName != showName || existingChat.headImage != headImage) {
                chatDao.updateChatInfo(chatId, ownerId, showName, headImage)
                globalStateManager.notifyRefreshChats()
            }
        }
    }
}

data class RtcEvent(
    val type: Int,
    val friendId: Long?,
    val groupId: Long?,
    val content: String,
    val sendId: Long,
    val isVideoCall: Boolean = false
)
