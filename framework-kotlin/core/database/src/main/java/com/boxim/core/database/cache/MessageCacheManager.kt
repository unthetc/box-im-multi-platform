package com.boxim.core.database.cache

import android.util.Log
import android.util.LruCache
import com.boxim.core.database.dao.MessageDao
import com.boxim.core.database.entity.MessageEntity
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class MessageCacheManager @Inject constructor(
    private val messageDao: MessageDao
) {
    companion object {
        private const val TAG = "BoxIM"
        private const val HOT_MESSAGE_LIMIT = 100 // 热消息数量限制


        private const val PAGE_SIZE = 20 // 每页加载数量


        private const val MAX_CACHE_CHATS = 10 // 最多缓存的会话数量


    }

    // 缓存 key 格式: "${ownerId}_${chatId}"
    private fun getCacheKey(ownerId: Long, chatId: String) = "${ownerId}_${chatId}"

    // 每个会话的热消息缓存
    private val hotMessageCache = object : LruCache<String, MutableList<MessageEntity>>(MAX_CACHE_CHATS) {
        override fun entryRemoved(
            evicted: Boolean,
            key: String?,
            oldValue: MutableList<MessageEntity>?,
            newValue: MutableList<MessageEntity>?
        ) {
            // LRU 淘汰时清理
        }
    }

    // 缓存更新通知
    private val _cacheUpdates = MutableStateFlow<Long>(0L)
    val cacheUpdates = _cacheUpdates.asStateFlow()

    private val mutex = Mutex()

    suspend fun getMessages(chatId: String, ownerId: Long): List<MessageEntity> {
        val cacheKey = getCacheKey(ownerId, chatId)
        return mutex.withLock {
            // 优先从缓存获取
            val cached = hotMessageCache.get(cacheKey)?.toList()
            if (cached != null && cached.isNotEmpty()) {
                // 缓存中有消息，直接返回
                cached
            } else {
                // 缓存中没有消息，从数据库加载所有消息
                // 使用一个较大的限制，实际场景中消息数量通常不会超过这个值
                // 如果超过，observeMessages 会返回所有消息，覆盖这里的限制
                loadAndCacheMessages(chatId, ownerId, 1000)
            }
        }
    }

    fun observeMessages(chatId: String, ownerId: Long): Flow<List<MessageEntity>> {
        Log.d(TAG, "[消息缓存] observeMessages: chatId=$chatId, ownerId=$ownerId")
        val cacheKey = getCacheKey(ownerId, chatId)
        
        return combine(
            messageDao.observeMessages(chatId, ownerId),
            cacheUpdates
        ) { dbMessages, cacheUpdate ->
            // 当 cacheUpdates 触发时，重新从数据库查询最新消息
            // 这样可以避免 Room Flow 延迟导致新消息不及时显示
            val result = if (cacheUpdate > 0) {
                // cacheUpdates 触发了，主动查询数据库获取最新消息
                val freshMessages = messageDao.getRecentMessages(chatId, ownerId, 1000)
                Log.d(TAG, "[消息缓存] cacheUpdate=$cacheUpdate, 主动查询数据库: ${freshMessages.size} 条消息, chatId=$chatId")
                freshMessages
            } else {
                Log.d(TAG, "[消息缓存] 数据库消息数=${dbMessages.size}, chatId=$chatId")
                dbMessages
            }
            
            // 供其他地方使用
            // 只缓存前 HOT_MESSAGE_LIMIT 条到内存
            if (result.isNotEmpty()) {
                val cacheMessages = result.take(HOT_MESSAGE_LIMIT)
                updateHotCache(cacheKey, cacheMessages)
            }
            
            Log.d(TAG, "[消息缓存] 返回 ${result.size} 条消息, 第一条ID=${result.firstOrNull()?.id}, 最后一条ID=${result.lastOrNull()?.id}, chatId=$chatId")
            result
        }.distinctUntilChanged { old, new ->
            // 只有当消息数量、ID 列表和关键属性都相，避免不必要的重组
            // 添加 readedCount 检查以支持回执消息更新
            // 添加 type 检查以支持消息类型变化
            val isSame = if (old.size == new.size) {
                // 检查消息 ID 列表是否相
                val oldIds = old.map { it.id }
                val newIds = new.map { it.id }
                val idsSame = oldIds == newIds
                
                // 如果 ID 列表相，再检查关键属性
                if (idsSame) {
                    old.zip(new).all { (o, n) -> 
                        o.id == n.id && o.status == n.status && o.content == n.content && 
                        o.readedCount == n.readedCount && o.receiptOk == n.receiptOk && o.type == n.type &&
                        o.quoteMessageId == n.quoteMessageId && o.quoteMessageJson == n.quoteMessageJson
                    }
                } else {
                    false
                }
            } else {
                false
            }
            Log.d(TAG, "[消息缓存] distinctUntilChanged: old.size=${old.size}, new.size=${new.size}, isSame=$isSame, chatId=$chatId")
            if (!isSame && new.isNotEmpty()) {
                Log.d(TAG, "[消息缓存] 消息列表已变化: 第一条ID=${new.firstOrNull()?.id}, 最后一条ID=${new.lastOrNull()?.id}")
            }
            isSame
        }
    }

/**
 /**
  /**
   /**
    /**
     /**
      * 重要：必须先持久化到数据库，再触发 cacheUpdates 通知
      * 否则 observeMessages 的 combine 收到通知时数据库还没有数据
      */
suspend fun addMessage(message: MessageEntity) {
        val cacheKey = getCacheKey(message.ownerId, message.chatId)
        
        // 1. 检查消息是否已存在
        val existing = messageDao.getMessageByIdAndChatId(message.id, message.chatId, message.ownerId)
        
        // 2. 持久化到数据库
        if (existing != null) {
            // 消息已存在，使用 update 而不是 insert
            messageDao.updateMessage(message)
        } else {
            // 新消息，使用 insert
            messageDao.insertMessage(message)
        }
        
        // 3. 更新内存缓存并通知
        mutex.withLock {
            val messages = hotMessageCache.get(cacheKey) ?: mutableListOf()
            
            // 检查是否已存在
            val existingIndex = messages.indexOfFirst { 
                (it.id == message.id && message.id > 0) || 
                (it.tmpId == message.tmpId && !message.tmpId.isNullOrEmpty())
            }
            
            if (existingIndex >= 0) {
                messages[existingIndex] = message
            } else {
                messages.add(message)
            }
            
            // 按时间倒序排序
            messages.sortByDescending { it.sendTime }
            
            // 保持热消息数量限制
            while (messages.size > HOT_MESSAGE_LIMIT) {
                messages.removeLast()
            }
            
            hotMessageCache.put(cacheKey, messages)
            // 即使消息已存在，也要触发更新通知
            notifyUpdate()
        }
    }

    suspend fun addMessages(messages: List<MessageEntity>) {
        if (messages.isEmpty()) return
        
        // 1. 先持久化到数据库
        messageDao.insertMessages(messages)
        
        // 2. 更新内存缓存并通知
        mutex.withLock {
            // 按 ownerId 和 chatId 分组
            val groupedMessages = messages.groupBy { getCacheKey(it.ownerId, it.chatId) }
            
            groupedMessages.forEach { (cacheKey, chatMessages) ->
                val cached = hotMessageCache.get(cacheKey) ?: mutableListOf()
                
                chatMessages.forEach { message ->
                    val existingIndex = cached.indexOfFirst { 
                        (it.id == message.id && message.id > 0)
                    }
                    
                    if (existingIndex >= 0) {
                        cached[existingIndex] = message
                    } else {
                        cached.add(message)
                    }
                }
                
                // 按时间倒序排序并保持限制
                cached.sortByDescending { it.sendTime }
                while (cached.size > HOT_MESSAGE_LIMIT) {
                    cached.removeLast()
                }
                
                hotMessageCache.put(cacheKey, cached)
            }
            notifyUpdate()
        }
    }

/**
 /**
  /**
   /**
    /**
     /**
      * 用于离线导入场景：初始化阶段更关注导入吞吐，导入完成后由上层统一触发刷新
      * 避免在大批量数据导入时频繁维护内存缓存导致额外开销
      */
suspend fun addMessagesDbOnly(messages: List<MessageEntity>) {
        if (messages.isEmpty()) return
        messageDao.insertMessages(messages)
    }

    suspend fun updateMessage(message: MessageEntity) {
        val cacheKey = getCacheKey(message.ownerId, message.chatId)
        
        // 1. 先持久化到数据库
        messageDao.updateMessage(message)
        
        // 2. 更新内存缓存并通知
        mutex.withLock {
            val messages = hotMessageCache.get(cacheKey)
            
            if (messages != null) {
                val index = messages.indexOfFirst { m -> 
                    (m.id == message.id && message.id > 0) || 
                    (m.tmpId == message.tmpId && !message.tmpId.isNullOrEmpty())
                }
                if (index >= 0) {
                    messages[index] = message
                    Log.d(TAG, "[消息缓存] 更新消息成功: id=${message.id}, readedCount=${message.readedCount}")
                } else {
                    Log.w(TAG, "[消息缓存] 未找到要更新的消息: id=${message.id}")
                }
            } else {
                Log.w(TAG, "[消息缓存] 缓存为空: chatId=${message.chatId}")
            }
            // 无论是否找到消息，都触发通知以确保 UI 刷新
            notifyUpdate()
        }
    }

suspend fun deleteMessage(chatId: String, ownerId: Long, messageId: Long) {
        val cacheKey = getCacheKey(ownerId, chatId)
        
        mutex.withLock {
            val messages = hotMessageCache.get(cacheKey)
            messages?.removeIf { it.id == messageId }
            notifyUpdate()
        }
        
        messageDao.deleteMessage(messageId, ownerId)
    }
    
suspend fun deleteMessageByTmpId(chatId: String, ownerId: Long, tmpId: String) {
        val cacheKey = getCacheKey(ownerId, chatId)
        
        mutex.withLock {
            val messages = hotMessageCache.get(cacheKey)
            messages?.removeIf { it.tmpId == tmpId }
            notifyUpdate()
        }
        
        messageDao.deleteMessageByTmpId(tmpId, ownerId)
    }
    
suspend fun updateContentByTmpId(chatId: String, ownerId: Long, tmpId: String, newContent: String) {
        messageDao.updateContentByTmpId(tmpId, ownerId, newContent)
        mutex.withLock {
            val cacheKey = getCacheKey(ownerId, chatId)
            val messages = hotMessageCache.get(cacheKey) ?: return@withLock
            val index = messages.indexOfFirst { it.tmpId == tmpId }
            if (index >= 0) {
                messages[index] = messages[index].copy(content = newContent)
                notifyUpdate()
            }
        }
    }

/**
 /**
  /**
   /**
    /**
     /**
      * chatStore.insertMessage 中的更新逻辑
      * - 通过 id 或 tmpId 查找现有消息
      * - 使用 Object.assign 更新消息属性
      */
suspend fun updateMessageByTmpId(chatId: String, ownerId: Long, tmpId: String, newMessage: MessageEntity) {
        val cacheKey = getCacheKey(ownerId, chatId)
        
        mutex.withLock {
            val messages = hotMessageCache.get(cacheKey)
            if (messages != null) {
                val index = messages.indexOfFirst { it.tmpId == tmpId }
                if (index >= 0) {
                    messages[index] = newMessage
                    messages.sortByDescending { it.sendTime }
                    Log.d(TAG, "[消息缓存] 通过 tmpId 更新消息: tmpId=$tmpId, newId=${newMessage.id}, sendTime=${newMessage.sendTime}")
                } else {
                    Log.w(TAG, "[消息缓存] 未找到要更新的消息: tmpId=$tmpId")
                }
            } else {
                Log.w(TAG, "[消息缓存] 缓存为空，无法更新消息: tmpId=$tmpId")
            }
            notifyUpdate()
        }
    }

    suspend fun loadMoreMessages(chatId: String, ownerId: Long, beforeTime: Long): List<MessageEntity> {
        return messageDao.getMessagesBefore(chatId, ownerId, beforeTime, PAGE_SIZE)
    }

suspend fun getMaxPrivateMessageId(ownerId: Long): Long {
        return messageDao.getMaxPrivateMessageId(ownerId) ?: 0
    }

suspend fun getMaxGroupMessageId(ownerId: Long): Long {
        return messageDao.getMaxGroupMessageId(ownerId) ?: 0
    }

suspend fun clearChat(chatId: String, ownerId: Long) {
        val cacheKey = getCacheKey(ownerId, chatId)
        
        mutex.withLock {
            hotMessageCache.remove(cacheKey)
            notifyUpdate()
        }
        messageDao.deleteMessagesByChatId(chatId, ownerId)
    }

suspend fun clearAllByOwner(ownerId: Long) {
        mutex.withLock {
            // 移除该用户的所有缓存
            val keysToRemove = mutableListOf<String>()
            val snapshot = hotMessageCache.snapshot()
            snapshot.keys.forEach { key ->
                if (key.startsWith("${ownerId}_")) {
                    keysToRemove.add(key)
                }
            }
            keysToRemove.forEach { hotMessageCache.remove(it) }
            notifyUpdate()
        }
        messageDao.clearAllByOwner(ownerId)
    }

suspend fun clearAll() {
        mutex.withLock {
            hotMessageCache.evictAll()
            notifyUpdate()
        }
    }

    private suspend fun loadAndCacheMessages(chatId: String, ownerId: Long, limit: Int = 1000): List<MessageEntity> {
        val cacheKey = getCacheKey(ownerId, chatId)
        // 数据库返回的是 DESC 倒序，直接使用即可
        val messages = messageDao.getRecentMessages(chatId, ownerId, limit)
        Log.d(TAG, "[消息缓存] 从数据库加载消息: chatId=$chatId, limit=$limit, loaded=${messages.size}")
        
        if (messages.isNotEmpty()) {
            // 只缓存前 HOT_MESSAGE_LIMIT 条到内存
            val cacheMessages = messages.take(HOT_MESSAGE_LIMIT)
            updateHotCache(cacheKey, cacheMessages)
        }
        // 返回所有加载的消息
        return messages
    }

suspend fun reloadChatFromDbAndNotify(chatId: String, ownerId: Long) {
        val cacheKey = getCacheKey(ownerId, chatId)
        val messages = messageDao.getRecentMessages(chatId, ownerId, 1000)
        mutex.withLock {
            if (messages.isNotEmpty()) {
                updateHotCache(cacheKey, messages.take(HOT_MESSAGE_LIMIT))
            } else {
                hotMessageCache.remove(cacheKey)
            }
            notifyUpdate()
        }
        Log.d(TAG, "[消息缓存] reloadChatFromDbAndNotify: chatId=$chatId, size=${messages.size}")
    }

    private fun updateHotCache(cacheKey: String, messages: List<MessageEntity>) {
        hotMessageCache.put(cacheKey, messages.toMutableList())
    }

    private fun notifyUpdate() {
        _cacheUpdates.value = System.currentTimeMillis()
    }
}
