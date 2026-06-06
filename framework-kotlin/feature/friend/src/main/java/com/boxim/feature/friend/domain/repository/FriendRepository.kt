package com.boxim.feature.friend.domain.repository

import com.boxim.core.common.result.Result
import com.boxim.core.domain.model.Friend
import com.boxim.core.domain.model.FriendRequest
import kotlinx.coroutines.flow.Flow

interface FriendRepository {

    fun observeFriends(): Flow<List<Friend>>

suspend fun getFriends(): Result<List<Friend>>

    suspend fun syncFriends(): Result<Unit>

suspend fun getFriendById(friendId: Long): Friend?

suspend fun searchFriends(keyword: String): Result<List<Friend>>

suspend fun searchUsers(keyword: String): Result<List<Friend>>

suspend fun sendFriendRequest(userId: Long, message: String?): Result<Unit>

    fun observeFriendRequests(): Flow<List<FriendRequest>>

    suspend fun syncFriendRequests(): Result<Unit>

suspend fun handleFriendRequest(requestId: Long, accept: Boolean): Result<Unit>
    
suspend fun recallFriendRequest(requestId: Long): Result<Unit>

suspend fun updateRemark(friendId: Long, remark: String?): Result<Unit>

suspend fun deleteFriend(friendId: Long): Result<Unit>

suspend fun softDeleteFriendFromPush(friendId: Long): Int

suspend fun setTop(friendId: Long, isTop: Boolean): Result<Unit>

suspend fun setDnd(friendId: Long, isDnd: Boolean): Result<Unit>

suspend fun isWaitingApprove(userId: Long): Boolean

suspend fun getRequestById(requestId: Long): FriendRequest?

    suspend fun approveFriendRequest(requestId: Long): Result<Unit>

suspend fun rejectFriendRequest(requestId: Long): Result<Unit>
    
    suspend fun deleteRequest(requestId: Long)
    
    suspend fun clearAllData()
    
/**
 /**
  /**
   /**
    /**
     /**
      * 收到 FRIEND_NEW 消息时调用，立即将好友信息添加到本地
      * @param friendJson 好友信息 JSON 字符串
      * @return 添加成功返回好友ID，失败返回 null
      */
suspend fun addFriendFromJson(friendJson: String): Long?
    
    suspend fun updateFriendInfo(friendId: Long, nickName: String?, headImage: String?)

    suspend fun updateOnlineStatusFromPush(content: String)
}

