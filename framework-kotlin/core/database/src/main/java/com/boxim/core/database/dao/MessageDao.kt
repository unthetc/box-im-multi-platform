package com.boxim.core.database.dao

import androidx.paging.PagingSource
import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Update
import com.boxim.core.database.entity.MessageEntity
import kotlinx.coroutines.flow.Flow

data class ChatMatchCount(
    val chatId: String,
    val count: Int
)

@Dao
interface MessageDao {

@Query("SELECT * FROM messages WHERE chatId = :chatId AND ownerId = :ownerId AND isDeleted = 0 ORDER BY sendTime DESC")
    fun observeMessages(chatId: String, ownerId: Long): Flow<List<MessageEntity>>

@Query("SELECT * FROM messages WHERE chatId = :chatId AND ownerId = :ownerId AND isDeleted = 0 ORDER BY sendTime DESC")
    fun getMessagesPaging(chatId: String, ownerId: Long): PagingSource<Int, MessageEntity>

@Query("SELECT * FROM messages WHERE chatId = :chatId AND ownerId = :ownerId AND isDeleted = 0 ORDER BY sendTime DESC LIMIT :limit")
    suspend fun getRecentMessages(chatId: String, ownerId: Long, limit: Int): List<MessageEntity>

@Query("""
        SELECT * FROM messages 
        WHERE chatId = :chatId AND ownerId = :ownerId AND sendTime < :beforeTime AND isDeleted = 0 
        ORDER BY sendTime DESC 
        LIMIT :limit
    """)
    suspend fun getMessagesBefore(chatId: String, ownerId: Long, beforeTime: Long, limit: Int): List<MessageEntity>

@Query("SELECT * FROM messages WHERE id = :messageId AND ownerId = :ownerId")
    suspend fun getMessageById(messageId: Long, ownerId: Long): MessageEntity?

    @Query("SELECT * FROM messages WHERE id = :messageId AND chatId = :chatId AND ownerId = :ownerId")
    suspend fun getMessageByIdAndChatId(messageId: Long, chatId: String, ownerId: Long): MessageEntity?

@Query("SELECT * FROM messages WHERE tmpId = :tmpId AND ownerId = :ownerId")
    suspend fun getMessageByTmpId(tmpId: String, ownerId: Long): MessageEntity?

@Query("SELECT MAX(id) FROM messages WHERE ownerId = :ownerId AND chatId LIKE 'PRIVATE_%' AND id < 1000000000000")
    suspend fun getMaxPrivateMessageId(ownerId: Long): Long?

@Query("SELECT MAX(id) FROM messages WHERE ownerId = :ownerId AND chatId LIKE 'GROUP_%' AND id < 1000000000000")
    suspend fun getMaxGroupMessageId(ownerId: Long): Long?

@Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertMessage(message: MessageEntity)

@Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertMessages(messages: List<MessageEntity>)

    suspend fun updateMessage(message: MessageEntity)

@Query("UPDATE messages SET status = :status WHERE id = :messageId AND ownerId = :ownerId")
    suspend fun updateMessageStatus(messageId: Long, ownerId: Long, status: Int)
    
@Query("UPDATE messages SET type = :type WHERE id = :messageId AND ownerId = :ownerId")
    suspend fun updateMessageType(messageId: Long, ownerId: Long, type: Int)
    
    @Query("""
        UPDATE messages SET 
            type = :newType, 
            content = :newContent, 
            status = :newStatus 
        WHERE id = :messageId AND ownerId = :ownerId
    """)
    suspend fun updateMessageForRecall(messageId: Long, ownerId: Long, newType: Int, newContent: String, newStatus: Int)

@Query("""
        UPDATE messages SET
            quoteMessageJson = :newQuoteMessageJson
        WHERE chatId = :chatId
          AND ownerId = :ownerId
          AND isDeleted = 0
          AND quoteMessageId = :recalledMessageId
    """)
    suspend fun updateQuoteMessageForRecall(
        chatId: String,
        ownerId: Long,
        recalledMessageId: Long,
        newQuoteMessageJson: String
    )

@Query("""
        SELECT * FROM messages
        WHERE chatId = :chatId
          AND ownerId = :ownerId
          AND isDeleted = 0
          AND quoteMessageId = :recalledMessageId
        ORDER BY sendTime DESC
    """)
    suspend fun getMessagesByQuoteMessageId(
        chatId: String,
        ownerId: Long,
        recalledMessageId: Long
    ): List<MessageEntity>
    
    @Query("""
        UPDATE messages SET status = 3 
        WHERE chatId = :chatId 
          AND ownerId = :ownerId
          AND sendId = :senderId 
          AND selfSend = 1 
          AND status < 2
          AND (:maxId IS NULL OR id <= :maxId)
    """)
    suspend fun markMessagesAsRead(chatId: String, ownerId: Long, senderId: Long, maxId: Long?)
    
    @Query("UPDATE messages SET readedCount = :readedCount, receiptOk = :receiptOk WHERE id = :messageId AND ownerId = :ownerId")
    suspend fun updateMessageReceipt(
        messageId: Long,
        ownerId: Long,
        readedCount: Int,
        receiptOk: Boolean
    )

    @androidx.room.Transaction
    suspend fun updateMessageByTmpId(
        tmpId: String, 
        ownerId: Long, 
        realId: Long, 
        status: Int,
        quoteMessageJson: String? = null,
        sendTime: Long? = null
    ) {
        // 1. 获取临时消息
        val tempMessage = getMessageByTmpId(tmpId, ownerId) ?: return
        
        // 2. 检查新 id 是否已存在
        val existingMessage = getMessageByIdAndChatId(realId, tempMessage.chatId, ownerId)
        if (existingMessage != null) {
            // 新 id 已存在，删除临时消息即可
            deleteMessageByTmpId(tmpId, ownerId)
            return
        }
        
        // 3. 创建新消息
        val newMessage = tempMessage.copy(
            id = realId,
            status = status,
            tmpId = null, // 清除临时 ID


            quoteMessageJson = quoteMessageJson ?: tempMessage.quoteMessageJson,
            sendTime = sendTime ?: tempMessage.sendTime // 使用服务器时间


        )
        
        // 4. 删除旧消息
        deleteMessageByTmpId(tmpId, ownerId)
        
        // 5. 插入新消息
        insertMessage(newMessage)
    }

@Query("UPDATE messages SET isDeleted = 1 WHERE id = :messageId AND ownerId = :ownerId")
    suspend fun deleteMessage(messageId: Long, ownerId: Long)
    
@Query("UPDATE messages SET content = :content WHERE tmpId = :tmpId AND ownerId = :ownerId")
    suspend fun updateContentByTmpId(tmpId: String, ownerId: Long, content: String)

@Query("DELETE FROM messages WHERE tmpId = :tmpId AND ownerId = :ownerId")
    suspend fun deleteMessageByTmpId(tmpId: String, ownerId: Long)

@Query("DELETE FROM messages WHERE chatId = :chatId AND ownerId = :ownerId")
    suspend fun deleteMessagesByChatId(chatId: String, ownerId: Long)

@Query("""
        SELECT * FROM messages 
        WHERE chatId = :chatId 
          AND ownerId = :ownerId
          AND type IN (0, 2) 
          AND content LIKE '%' || :keyword || '%'
          AND isDeleted = 0
        ORDER BY sendTime DESC
        LIMIT :limit OFFSET :offset
    """)
    suspend fun searchMessages(chatId: String, ownerId: Long, keyword: String, limit: Int, offset: Int): List<MessageEntity>
    
    @Query("""
        SELECT * FROM messages 
        WHERE ownerId = :ownerId
          AND type = 0
          AND content LIKE '%' || :keyword || '%'
          AND isDeleted = 0
        ORDER BY sendTime DESC
        LIMIT :limit
    """)
    suspend fun searchMessagesGlobal(ownerId: Long, keyword: String, limit: Int = 100): List<MessageEntity>
    
@Query("""
        SELECT chatId, COUNT(*) as count FROM messages 
        WHERE ownerId = :ownerId
          AND type = 0
          AND content LIKE '%' || :keyword || '%'
          AND isDeleted = 0
        GROUP BY chatId
    """)
    suspend fun getMatchCountByChat(ownerId: Long, keyword: String): List<ChatMatchCount>
    
    @Query("""
        SELECT COUNT(*) FROM messages 
        WHERE chatId = :chatId 
          AND ownerId = :ownerId
          AND sendTime > (SELECT sendTime FROM messages WHERE id = :messageId AND ownerId = :ownerId)
          AND isDeleted = 0
    """)
    suspend fun getMessagePositionIndex(chatId: String, ownerId: Long, messageId: Long): Int

@Query("""
        SELECT * FROM messages 
        WHERE chatId = :chatId 
          AND ownerId = :ownerId
          AND type = :type
          AND isDeleted = 0
        ORDER BY sendTime DESC
        LIMIT :limit OFFSET :offset
    """)
    suspend fun getMessagesByType(chatId: String, ownerId: Long, type: Int, limit: Int, offset: Int): List<MessageEntity>

@Query("DELETE FROM messages WHERE ownerId = :ownerId")
    suspend fun clearAllByOwner(ownerId: Long)

@Query("DELETE FROM messages")
    suspend fun clearAll()
}
