package com.boxim.core.domain.repository

import com.boxim.core.common.result.Result
import com.boxim.core.domain.model.Chat
import com.boxim.core.domain.model.Message
import kotlinx.coroutines.flow.Flow

interface ChatRepository {

    fun ensureCallbackRegistered()

    fun observeChats(): Flow<List<Chat>>

suspend fun getChat(chatId: String): Chat?

    fun observeMessages(chatId: String): Flow<List<Message>>

suspend fun getMessagesWithTimeTips(chatId: String): List<Message>

suspend fun getMessageCount(chatId: String): Int

suspend fun searchMessages(
        chatId: String,
        keyword: String,
        limit: Int = 30,
        offset: Int = 0
    ): List<Message>

suspend fun sendMessage(message: Message): Result<Message>

suspend fun insertLocalMessage(message: Message)

suspend fun insertSentPrivateMessage(
        recvId: Long,
        type: Int,
        content: String,
        serverId: Long,
        sendTime: Long,
        status: Int
    )

suspend fun sendMessageAfterUpload(chatId: String, tmpId: String, newContent: String): Result<Message>

suspend fun setLocalMessageFailed(chatId: String, tmpId: String)

    suspend fun deleteMessageByTmpId(chatId: String, tmpId: String)

suspend fun refreshMessagesFromDb(chatId: String)

suspend fun loadOfflineMessages(): Result<Unit>

suspend fun markAsRead(chatId: String): Result<Unit>
    
suspend fun markPrivateAsReadApi(friendId: Long): Result<Unit>
    
suspend fun markGroupAsReadApi(groupId: Long): Result<Unit>
    
suspend fun resetLocalUnreadCount(chatId: String)

suspend fun resetAtMessage(chatId: String)

suspend fun recallMessage(messageId: Long, isGroup: Boolean): Result<Unit>

suspend fun deleteChat(chatId: String)

suspend fun setChatTop(chatId: String, isTop: Boolean)

suspend fun setChatDnd(chatId: String, isDnd: Boolean)
    
suspend fun deleteLocalMessage(messageId: Long)
    
suspend fun getRecentChats(limit: Int = 20): List<Chat>

suspend fun cleanMessages(chatId: String): Result<Unit>

    suspend fun clearAllMessagesAndChatsForCurrentUser(): Result<Unit>
    
    suspend fun openChat(
        type: String,
        targetId: Long,
        showName: String,
        headImage: String,
        isDnd: Boolean = false,
        isTop: Boolean = false
    )
    
    suspend fun updateChatFromFriend(friendId: Long, showName: String, headImage: String?)
    
    suspend fun updateChatFromUser(userId: Long, showName: String, headImage: String?)

suspend fun getDraft(chatId: String): String?

    suspend fun upsertDraft(chatId: String, content: String)

suspend fun deleteDraft(chatId: String)

    fun observeDrafts(): Flow<Map<String, String>>
}

