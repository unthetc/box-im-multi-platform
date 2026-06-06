package com.boxim.core.database.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Update
import com.boxim.core.database.entity.FriendEntity
import kotlinx.coroutines.flow.Flow

@Dao
interface FriendDao {

@Query("SELECT * FROM friends WHERE ownerId = :ownerId AND deleted = 0 ORDER BY nickName ASC")
    fun observeAllFriends(ownerId: Long): Flow<List<FriendEntity>>

@Query("SELECT * FROM friends WHERE ownerId = :ownerId AND deleted = 0 ORDER BY nickName ASC")
    suspend fun getAllFriends(ownerId: Long): List<FriendEntity>

@Query("SELECT * FROM friends WHERE id = :friendId AND ownerId = :ownerId AND deleted = 0")
    suspend fun getFriendById(friendId: Long, ownerId: Long): FriendEntity?

@Query("SELECT * FROM friends WHERE id = :friendId AND ownerId = :ownerId")
    fun observeFriendById(friendId: Long, ownerId: Long): Flow<FriendEntity?>

@Query("""
        SELECT * FROM friends 
        WHERE ownerId = :ownerId
          AND deleted = 0 
          AND (nickName LIKE '%' || :keyword || '%' 
               OR remarkNickName LIKE '%' || :keyword || '%')
        ORDER BY nickName ASC
    """)
    suspend fun searchFriends(ownerId: Long, keyword: String): List<FriendEntity>

@Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertFriend(friend: FriendEntity)

@Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertFriends(friends: List<FriendEntity>)

    suspend fun updateFriend(friend: FriendEntity)

@Query("UPDATE friends SET remarkNickName = :remark WHERE id = :friendId AND ownerId = :ownerId")
    suspend fun updateRemark(friendId: Long, ownerId: Long, remark: String?)

@Query("UPDATE friends SET isTop = :isTop WHERE id = :friendId AND ownerId = :ownerId")
    suspend fun setTop(friendId: Long, ownerId: Long, isTop: Boolean)

@Query("UPDATE friends SET isDnd = :isDnd WHERE id = :friendId AND ownerId = :ownerId")
    suspend fun setDnd(friendId: Long, ownerId: Long, isDnd: Boolean)

@Query("UPDATE friends SET deleted = 1 WHERE id = :friendId AND ownerId = :ownerId")
    suspend fun deleteFriend(friendId: Long, ownerId: Long): Int

@Query("UPDATE friends SET online = :online WHERE id = :friendId AND ownerId = :ownerId")
    suspend fun updateOnlineStatus(friendId: Long, ownerId: Long, online: Boolean)

@Query("DELETE FROM friends WHERE ownerId = :ownerId")
    suspend fun clearAllByOwner(ownerId: Long)

@Query("DELETE FROM friends")
    suspend fun clearAll()
}
