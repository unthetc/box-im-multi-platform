package com.boxim.feature.profile.data

import com.boxim.core.common.manager.TokenManager
import com.boxim.core.database.dao.ChatDao
import com.boxim.core.database.dao.FavoriteDao
import com.boxim.core.database.entity.FavoriteEntity
import com.boxim.core.domain.model.Message
import javax.inject.Inject
import javax.inject.Singleton

import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.flowOf

class FavoriteRepository @Inject constructor(
    private val tokenManager: TokenManager,
    private val favoriteDao: FavoriteDao,
    private val chatDao: ChatDao
) {

    data class FavoriteRow(
        val id: Long,
        val chatId: String,
        val chatTitle: String,
        val messageId: Long,
        val sourceMessageType: Int,
        val preview: String,
        val messageContent: String,
        val localPath: String?,
        val sendId: Long,
        val sendTime: Long,
        val status: Int,
        val createdAt: Long
    )

    private fun ownerId(): Long = tokenManager.userId ?: 0L

    fun observeFavoriteRows(): Flow<List<FavoriteRow>> {
        val ownerId = ownerId()
        if (ownerId <= 0L) return kotlinx.coroutines.flow.flowOf(emptyList())

        return combine(
            favoriteDao.observeFavorites(ownerId),
            chatDao.observeAllChats(ownerId)
        ) { favorites, chats ->
            val chatTitleMap = chats.associateBy { it.id }.mapValues { it.value.showName }
            favorites.map { entity ->
                FavoriteRow(
                    id = entity.id,
                    chatId = entity.chatId,
                    chatTitle = chatTitleMap[entity.chatId] ?: entity.chatId,
                    messageId = entity.messageId,
                    sourceMessageType = entity.sourceMessageType,
                    preview = entity.preview,
                    messageContent = entity.messageContent,
                    localPath = entity.localPath,
                    sendId = entity.sendId,
                    sendTime = entity.sendTime,
                    status = entity.status,
                    createdAt = entity.createdAt
                )
            }
        }
    }

    suspend fun isMessageFavorited(message: Message): Boolean {
        val ownerId = ownerId()
        if (ownerId <= 0L) return false
        if (message.id <= 0L) return false
        return favoriteDao.isFavorite(ownerId, message.chatId, message.id)
    }

    suspend fun toggleFavorite(message: Message): Boolean {
        val ownerId = ownerId()
        if (ownerId <= 0L) return false
        if (message.id <= 0L) return false

        val exists = favoriteDao.isFavorite(ownerId, message.chatId, message.id)
        if (exists) {
            favoriteDao.removeFavorite(ownerId, message.chatId, message.id)
            return false
        }

        val preview = if (message.type == com.boxim.core.common.constants.MessageType.TEXT) {
            message.content
        } else {
            ""
        }

        val now = System.currentTimeMillis()
        val entity = FavoriteEntity(
            id = 0L,
            ownerId = ownerId,
            chatId = message.chatId,
            messageId = message.id,
            sourceMessageType = message.type,
            preview = preview,
            messageContent = message.content,
            localPath = message.localPath,
            sendId = message.sendId,
            sendTime = message.sendTime,
            status = message.status.value,
            createdAt = now
        )
        favoriteDao.addFavorite(entity)
        return true
    }

    suspend fun removeFavorites(ownerId: Long, favoriteIds: List<Long>) {
        if (favoriteIds.isEmpty()) return
        favoriteDao.removeFavoritesByIds(ownerId, favoriteIds)
    }

    suspend fun removeFavoritesByIds(favoriteIds: List<Long>) {
        val ownerId = ownerId()
        if (ownerId <= 0L) return
        removeFavorites(ownerId, favoriteIds)
    }

    suspend fun getFavoriteById(favoriteId: Long): FavoriteRow? {
        val ownerId = ownerId()
        if (ownerId <= 0L) return null
        val entity = favoriteDao.getFavoriteById(ownerId, favoriteId) ?: return null
        val chat = chatDao.getChatById(entity.chatId, ownerId)
        return FavoriteRow(
            id = entity.id,
            chatId = entity.chatId,
            chatTitle = chat?.showName ?: entity.chatId,
            messageId = entity.messageId,
            sourceMessageType = entity.sourceMessageType,
            preview = entity.preview,
            messageContent = entity.messageContent,
            localPath = entity.localPath,
            sendId = entity.sendId,
            sendTime = entity.sendTime,
            status = entity.status,
            createdAt = entity.createdAt
        )
    }

    suspend fun clearAll() {
        val ownerId = ownerId()
        if (ownerId <= 0L) return
        favoriteDao.clearAllByOwner(ownerId)
    }
}

