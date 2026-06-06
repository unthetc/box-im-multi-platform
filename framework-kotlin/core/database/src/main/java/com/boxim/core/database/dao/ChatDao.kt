package com.boxim.core.database.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Update
import com.boxim.core.database.entity.ChatEntity
import kotlinx.coroutines.flow.Flow

/**
 /**
  /**
   /**
    /**
     /**
      * 所有查询都需要传入 ownerId 参数，实现用户数据隔离
      * 的 "chats-app-{userId}" key
      */
interface ChatDao {

@Query("SELECT * FROM chats WHERE ownerId = :ownerId ORDER BY isTop DESC, updateTime DESC")
    fun observeAllChats(ownerId: Long): Flow<List<ChatEntity>>

@Query("SELECT * FROM chats WHERE ownerId = :ownerId ORDER BY isTop DESC, updateTime DESC")
    suspend fun getAllChats(ownerId: Long): List<ChatEntity>

@Query("SELECT * FROM chats WHERE id = :chatId AND ownerId = :ownerId")
    suspend fun getChatById(chatId: String, ownerId: Long): ChatEntity?

@Query("SELECT * FROM chats WHERE id = :chatId AND ownerId = :ownerId")
    fun observeChatById(chatId: String, ownerId: Long): Flow<ChatEntity?>

@Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertChat(chat: ChatEntity)

@Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertChats(chats: List<ChatEntity>)

suspend fun updateChat(chat: ChatEntity)

@Query("UPDATE chats SET unreadCount = 0, atMe = 0, atAll = 0 WHERE id = :chatId AND ownerId = :ownerId")
    suspend fun resetUnreadCount(chatId: String, ownerId: Long)

@Query("UPDATE chats SET unreadCount = unreadCount + :count WHERE id = :chatId AND ownerId = :ownerId")
    suspend fun incrementUnreadCount(chatId: String, ownerId: Long, count: Int = 1)

@Query("UPDATE chats SET isTop = :isTop, updateTime = :updateTime WHERE id = :chatId AND ownerId = :ownerId")
    suspend fun setTop(chatId: String, ownerId: Long, isTop: Boolean, updateTime: Long)

@Query("UPDATE chats SET isDnd = :isDnd WHERE id = :chatId AND ownerId = :ownerId")
    suspend fun setDnd(chatId: String, ownerId: Long, isDnd: Boolean)

@Query("DELETE FROM chats WHERE id = :chatId AND ownerId = :ownerId")
    suspend fun deleteChat(chatId: String, ownerId: Long)

@Query("""
        UPDATE chats SET 
            lastContent = :content, 
            lastSendTime = :sendTime,
            updateTime = :sendTime
        WHERE id = :chatId AND ownerId = :ownerId
    """)
    suspend fun updateLastMessage(chatId: String, ownerId: Long, content: String, sendTime: Long)
    
    @Query("""
        UPDATE chats SET 
            lastContent = :content, 
            lastSendTime = :sendTime,
            updateTime = :updateTime
        WHERE id = :chatId AND ownerId = :ownerId
    """)
    suspend fun updateLastContent(chatId: String, ownerId: Long, content: String, sendTime: Long, updateTime: Long = System.currentTimeMillis())
    
    @Query("UPDATE chats SET atMe = 0, atAll = 0, lastAtMessageId = -1 WHERE id = :chatId AND ownerId = :ownerId")
    suspend fun resetAtMessage(chatId: String, ownerId: Long)

    @Query("SELECT COALESCE(SUM(unreadCount), 0) FROM chats WHERE ownerId = :ownerId")
    fun observeTotalUnreadCount(ownerId: Long): Flow<Int?>
    
    @Query("SELECT COALESCE(SUM(unreadCount), 0) FROM chats WHERE ownerId = :ownerId")
    suspend fun getTotalUnreadCount(ownerId: Long): Int?

@Query("DELETE FROM chats WHERE ownerId = :ownerId")
    suspend fun clearAllByOwner(ownerId: Long)
    
@Query("DELETE FROM chats")
    suspend fun clearAll()
    
@Query("SELECT * FROM chats WHERE ownerId = :ownerId ORDER BY lastSendTime DESC LIMIT :limit")
    suspend fun getRecentChats(ownerId: Long, limit: Int): List<ChatEntity>
    
    @Query("UPDATE chats SET showName = :showName, headImage = :headImage WHERE id = :chatId AND ownerId = :ownerId")
    suspend fun updateChatInfo(chatId: String, ownerId: Long, showName: String, headImage: String?)

    @Query("UPDATE chats SET companyName = :companyName WHERE id = :chatId AND ownerId = :ownerId")
    suspend fun setCompanyName(chatId: String, ownerId: Long, companyName: String?)
    
@Query("SELECT * FROM chats WHERE ownerId = :ownerId AND type = 'PRIVATE'")
    suspend fun getPrivateChats(ownerId: Long): List<ChatEntity>
    
@Query("SELECT * FROM chats WHERE ownerId = :ownerId AND type = 'GROUP'")
    suspend fun getGroupChats(ownerId: Long): List<ChatEntity>
}
