package com.boxim.core.database.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Update
import com.boxim.core.database.entity.FriendRequestEntity
import kotlinx.coroutines.flow.Flow

@Dao
interface FriendRequestDao {

@Query("SELECT * FROM friend_requests WHERE ownerId = :ownerId ORDER BY createTime DESC")
    fun observeAllRequests(ownerId: Long): Flow<List<FriendRequestEntity>>

@Query("SELECT * FROM friend_requests WHERE ownerId = :ownerId ORDER BY createTime DESC")
    suspend fun getAllRequests(ownerId: Long): List<FriendRequestEntity>

    @Query("SELECT COUNT(*) FROM friend_requests WHERE ownerId = :ownerId AND status = 1")
    fun observePendingCount(ownerId: Long): Flow<Int>

@Query("SELECT * FROM friend_requests WHERE id = :requestId AND ownerId = :ownerId")
    suspend fun getRequestById(requestId: Long, ownerId: Long): FriendRequestEntity?

@Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertRequest(request: FriendRequestEntity)

@Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertRequests(requests: List<FriendRequestEntity>)

    suspend fun updateRequest(request: FriendRequestEntity)

@Query("UPDATE friend_requests SET status = :status WHERE id = :requestId AND ownerId = :ownerId")
    suspend fun updateRequestStatus(requestId: Long, ownerId: Long, status: Int)

@Query("DELETE FROM friend_requests WHERE id = :requestId AND ownerId = :ownerId")
    suspend fun deleteRequest(requestId: Long, ownerId: Long)

@Query("DELETE FROM friend_requests WHERE ownerId = :ownerId")
    suspend fun clearAllByOwner(ownerId: Long)

@Query("DELETE FROM friend_requests")
    suspend fun clearAll()
}
