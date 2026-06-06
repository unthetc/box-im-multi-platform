package com.boxim.feature.friend.data.repository

import android.util.Log
import com.boxim.core.common.constants.RequestStatus
import com.boxim.core.common.manager.TokenManager
import com.boxim.core.common.result.Result
import com.boxim.core.common.state.AppStateManager
import com.boxim.core.database.dao.ChatDao
import com.boxim.core.database.dao.FriendDao
import com.boxim.core.database.dao.FriendRequestDao
import com.boxim.core.network.api.FriendApi
import com.boxim.core.network.model.friend.FriendDndRequest
import com.boxim.core.network.model.friend.FriendTopRequest
import com.boxim.core.network.model.friend.FriendResponse
import com.boxim.core.network.model.friend.SendFriendRequest
import com.boxim.core.network.model.friend.UpdateFriendRequest
import com.boxim.feature.friend.data.model.toDomain
import com.boxim.feature.friend.data.model.toEntity
import com.boxim.feature.friend.data.model.toFriend
import com.boxim.core.domain.model.Friend
import com.boxim.core.domain.model.FriendRequest
import com.boxim.feature.friend.domain.repository.FriendRepository
import com.squareup.moshi.Json
import com.squareup.moshi.JsonClass
import com.squareup.moshi.Moshi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import javax.inject.Inject
import javax.inject.Singleton

private const val TAG = "BoxIM"

@Singleton
class FriendRepositoryImpl @Inject constructor(
    private val friendApi: FriendApi,
    private val friendDao: FriendDao,
    private val friendRequestDao: FriendRequestDao,
    private val chatDao: ChatDao,
    private val tokenManager: TokenManager,
    appStateManager: AppStateManager
) : FriendRepository {

    init {
        // 注册好友，在登录成功后自动
        appStateManager.registerFriendsSyncer {
            syncFriends()
            syncFriendRequests()
        }
    }

    override fun observeFriends(): Flow<List<Friend>> {
        return friendDao.observeAllFriends(currentUserId).map { entities ->
            entities.map { it.toDomain() }
        }
    }

    override suspend fun getFriends(): Result<List<Friend>> {
        return try {
            val friends = friendDao.getAllFriends(currentUserId).map { it.toDomain() }
            Result.Success(friends)
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun syncFriends(): Result<Unit> {
        val ownerId = currentUserId
        if (ownerId == 0L) {
            Log.e(TAG, "[好友同步] 用户未登录，跳过")
            return Result.Error(Exception("用户未登录"))
        }
        return try {
            val response = friendApi.getFriendList()
            val friendList = response.data
            if (response.isSuccess && friendList != null) {
                friendDao.clearAllByOwner(ownerId)
                val entities = friendList.map { it.toEntity(ownerId) }
                friendDao.insertFriends(entities)
                updatePrivateChatInfo(ownerId, friendList)
                Log.i(TAG, "[校验-好友同步] 同步完成 好友数=${entities.size}")
                Result.Success(Unit)
            } else {
                Log.e(TAG, "[好友同步] 失败: ${response.message}")
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Log.e(TAG, "[好友同步] 异常: ${e.message}", e)
            Result.Error(e)
        }
    }
    
    private suspend fun updatePrivateChatInfo(
        ownerId: Long,
        friendList: List<FriendResponse>
    ) {
        try {
            val privateChats = chatDao.getPrivateChats(ownerId)
            privateChats.forEach { chat ->
                val friend = friendList.find { it.id == chat.targetId }
                if (friend != null) {
                    val newShowName = friend.displayName
                    val newHeadImage = friend.headImageThumb ?: friend.headImage
                    if (chat.showName != newShowName || chat.headImage != newHeadImage) {
                        chatDao.updateChatInfo(chat.id, ownerId, newShowName, newHeadImage)
                    }
                    val friendIsDnd = friend.isDnd == true
                    if (chat.isDnd != friendIsDnd) {
                        chatDao.setDnd(chat.id, ownerId, friendIsDnd)
                    }
                    if (chat.isTop != friend.isTop) {
                        chatDao.setTop(chat.id, ownerId, friend.isTop, System.currentTimeMillis())
                    }
                    val newCompany = friend.companyName
                    if (chat.companyName != newCompany) {
                        chatDao.setCompanyName(chat.id, ownerId, newCompany)
                    }
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "[好友同步] 更新私聊会话失败", e)
        }
    }

    override suspend fun getFriendById(friendId: Long): Friend? {
        return try {
            friendDao.getFriendById(friendId, currentUserId)?.toDomain()
        } catch (e: Exception) {
            null
        }
    }

    override suspend fun searchFriends(keyword: String): Result<List<Friend>> {
        return try {
            val friends = friendDao.searchFriends(currentUserId, keyword).map { it.toDomain() }
            Result.Success(friends)
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun searchUsers(keyword: String): Result<List<Friend>> {
        return try {
            val response = friendApi.searchUsers(keyword)
            val userList = response.data
            if (response.isSuccess && userList != null) {
                Result.Success(userList.map { it.toFriend() })
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun sendFriendRequest(userId: Long, message: String?): Result<Unit> {
        return try {
            val response = friendApi.sendFriendRequest(
                SendFriendRequest(friendId = userId, remark = message)
            )
            if (response.isSuccess) {
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override fun observeFriendRequests(): Flow<List<FriendRequest>> {
        return friendRequestDao.observeAllRequests(currentUserId).map { entities ->
            entities.map { it.toDomain() }
        }
    }

    override suspend fun syncFriendRequests(): Result<Unit> {
        val ownerId = currentUserId
        if (ownerId == 0L) {
            Log.e(TAG, "[好友请求] 用户未登录，跳过")
            return Result.Error(Exception("用户未登录"))
        }
        return try {
            val response = friendApi.getFriendRequestList()
            val requestList = response.data
            if (response.isSuccess && requestList != null) {
                friendRequestDao.clearAllByOwner(ownerId)
                val entities = requestList.map { it.toEntity(ownerId) }
                friendRequestDao.insertRequests(entities)
                Log.i(TAG, "[校验-好友请求] 同步完成 请求数=${entities.size}")
                Result.Success(Unit)
            } else {
                Log.e(TAG, "[好友请求] 失败: ${response.message}")
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Log.e(TAG, "[好友请求] 异常: ${e.message}", e)
            Result.Error(e)
        }
    }

    override suspend fun handleFriendRequest(requestId: Long, accept: Boolean): Result<Unit> {
        val ownerId = currentUserId
        return try {
            // 分别调用 approve 或 reject 端点
            val response = if (accept) {
                friendApi.approveFriendRequest(requestId)
            } else {
                friendApi.rejectFriendRequest(requestId)
            }
            if (response.isSuccess) {
                // 更新本地状态
                friendRequestDao.updateRequestStatus(requestId, ownerId, if (accept) 1 else 2)
                // 如果，刷新好友列表
                if (accept) {
                    syncFriends()
                }
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun updateRemark(friendId: Long, remark: String?): Result<Unit> {
        val ownerId = currentUserId
        return try {
            val response = friendApi.updateFriend(
                UpdateFriendRequest(friendId = friendId, remarkNickName = remark)
            )
            if (response.isSuccess) {
                friendDao.updateRemark(friendId, ownerId, remark)
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun deleteFriend(friendId: Long): Result<Unit> {
        val ownerId = currentUserId
        return try {
            val response = friendApi.deleteFriend(friendId)
            if (response.isSuccess) {
                // 本地软删除
                val rows = friendDao.deleteFriend(friendId, ownerId)
                Log.w(TAG, "[好友删除] 本地软删除完成: ownerId=$ownerId, friendId=$friendId, rows=$rows")
                Result.Success(Unit)
            } else {
                Log.e(TAG, "[好友删除] 失败: ${response.message}")
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Log.e(TAG, "[好友删除] 异常", e)
            Result.Error(e)
        }
    }

    override suspend fun softDeleteFriendFromPush(friendId: Long): Int {
        val ownerId = currentUserId
        if (ownerId == 0L) {
            Log.w(TAG, "[好友删除-Push] 跳过：ownerId=0, friendId=$friendId")
            return 0
        }
        try {
            val rows = friendDao.deleteFriend(friendId, ownerId)
            Log.w(TAG, "[好友删除-Push] 本地软删除: ownerId=$ownerId, friendId=$friendId, rows=$rows")
            return rows
        } catch (e: Exception) {
            Log.e(TAG, "[好友删除-Push] 本地软删除失败: friendId=$friendId", e)
            return 0
        }
    }

    override suspend fun setTop(friendId: Long, isTop: Boolean): Result<Unit> {
        val ownerId = currentUserId
        return try {
            val response = friendApi.setTop(FriendTopRequest(friendId, isTop))
            if (response.isSuccess) {
                friendDao.setTop(friendId, ownerId, isTop)
                val chatId = "PRIVATE_$friendId"
                chatDao.setTop(chatId, ownerId, isTop, System.currentTimeMillis())
                Result.Success(Unit)
            } else {
                Log.e(TAG, "[置顶] 失败: ${response.message}")
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Log.e(TAG, "[置顶] 异常", e)
            Result.Error(e)
        }
    }

    override suspend fun setDnd(friendId: Long, isDnd: Boolean): Result<Unit> {
        val ownerId = currentUserId
        return try {
            val response = friendApi.setDnd(FriendDndRequest(friendId, isDnd))
            if (response.isSuccess) {
                friendDao.setDnd(friendId, ownerId, isDnd)
                val chatId = "PRIVATE_$friendId"
                chatDao.setDnd(chatId, ownerId, isDnd)
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun isWaitingApprove(userId: Long): Boolean {
        return try {
            // 检查是否在已发送的好友请求中且状态为待处理
            val requests = friendRequestDao.getAllRequests(currentUserId)
            requests.any { it.recvId == userId && it.status == RequestStatus.PENDING }
        } catch (e: Exception) {
            false
        }
    }

    override suspend fun getRequestById(requestId: Long): FriendRequest? {
        return try {
            friendRequestDao.getRequestById(requestId, currentUserId)?.toDomain()
        } catch (e: Exception) {
            null
        }
    }

    override suspend fun approveFriendRequest(requestId: Long): Result<Unit> {
        return handleFriendRequest(requestId, true)
    }

    override suspend fun rejectFriendRequest(requestId: Long): Result<Unit> {
        return handleFriendRequest(requestId, false)
    }
    
    override suspend fun recallFriendRequest(requestId: Long): Result<Unit> {
        val ownerId = currentUserId
        return try {
            val response = friendApi.recallFriendRequest(requestId)
            if (response.isSuccess) {
                friendRequestDao.deleteRequest(requestId, ownerId)
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Log.e(TAG, "[好友请求] 撤回失败", e)
            Result.Error(e)
        }
    }
    
    override suspend fun deleteRequest(requestId: Long) {
        try {
            friendRequestDao.deleteRequest(requestId, currentUserId)
        } catch (e: Exception) {
            Log.e(TAG, "[好友请求] 删除请求失败", e)
        }
    }
    
    override suspend fun clearAllData() {
        val ownerId = currentUserId
        friendDao.clearAllByOwner(ownerId)
        friendRequestDao.clearAllByOwner(ownerId)
    }
    
    override suspend fun addFriendFromJson(friendJson: String): Long? {
        val ownerId = currentUserId
        if (ownerId == 0L) return null
        
        return try {
            // 使用 Moshi 解析好友信息
            val moshi = com.squareup.moshi.Moshi.Builder().build()
            val adapter = moshi.adapter(FriendResponse::class.java)
            val friendResponse = adapter.fromJson(friendJson) ?: return null
            
            // 转换为数据库实体并保存
            val entity = friendResponse.toEntity(ownerId)
            friendDao.insertFriend(entity)
            
            // chatStore.updateChatFromUser
            val chatId = com.boxim.core.database.entity.ChatEntity.createChatId(
                com.boxim.core.database.entity.ChatEntity.TYPE_PRIVATE, 
                friendResponse.id
            )
            chatDao.updateChatInfo(
                chatId = chatId,
                ownerId = ownerId,
                showName = friendResponse.displayName,
                headImage = friendResponse.headImageThumb ?: friendResponse.headImage
            )
            
            friendResponse.id
        } catch (e: Exception) {
            Log.e(TAG, "[新好友] 解析或保存失败: $friendJson", e)
            null
        }
    }
    
    override suspend fun updateFriendInfo(friendId: Long, nickName: String?, headImage: String?) {
        val ownerId = currentUserId
        if (ownerId == 0L) return
        
        try {
            val existing = friendDao.getFriendById(friendId, ownerId) ?: return
            // 只有信息有变化时才更新
            val newNickName = nickName ?: existing.nickName
            val newHeadImage = headImage ?: existing.headImage
            
            if (existing.nickName != newNickName || existing.headImage != newHeadImage) {
                val updated = existing.copy(
                    nickName = newNickName,
                    headImage = newHeadImage
                )
                friendDao.updateFriend(updated)
            }
        } catch (e: Exception) {
            Log.e(TAG, "[updateFriendInfo] 更新好友信息失败: friendId=$friendId", e)
        }
    }

    override suspend fun updateOnlineStatusFromPush(content: String) {
        val ownerId = currentUserId
        if (ownerId == 0L) return

        try {
            if (content.isBlank()) return

            // 使用 Moshi 解析在线状态推送 JSON
            val moshi = Moshi.Builder().build()
            val adapter = moshi.adapter(OnlineStatusPush::class.java)
            val onlineData = adapter.fromJson(content) ?: return

            friendDao.updateOnlineStatus(
                friendId = onlineData.userId,
                ownerId = ownerId,
                online = onlineData.online
            )
        } catch (e: Exception) {
            Log.e(TAG, "[好友在线状态] 解析或更新失败: content=$content", e)
        }
    }
}

@JsonClass(generateAdapter = true)
data class OnlineStatusPush(
    @Json(name = "userId")
    val userId: Long,
    @Json(name = "terminal")
    val terminal: Int? = null,
    @Json(name = "online")
    val online: Boolean
)

