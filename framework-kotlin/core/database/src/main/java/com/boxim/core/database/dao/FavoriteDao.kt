package com.boxim.core.database.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import com.boxim.core.database.entity.FavoriteEntity
import kotlinx.coroutines.flow.Flow

@Dao
interface FavoriteDao {

    @Query("SELECT * FROM favorites WHERE ownerId = :ownerId ORDER BY createdAt DESC")
    fun observeFavorites(ownerId: Long): Flow<List<FavoriteEntity>>

    @Query(
        "SELECT EXISTS(" +
            "SELECT 1 FROM favorites WHERE ownerId = :ownerId AND chatId = :chatId AND messageId = :messageId" +
        ")"
    )
    suspend fun isFavorite(ownerId: Long, chatId: String, messageId: Long): Boolean

    @Query(
        "SELECT * FROM favorites WHERE ownerId = :ownerId AND chatId = :chatId AND messageId = :messageId LIMIT 1"
    )
    suspend fun getFavoriteByMessage(ownerId: Long, chatId: String, messageId: Long): FavoriteEntity?

    @Query("SELECT * FROM favorites WHERE id = :favoriteId AND ownerId = :ownerId LIMIT 1")
    suspend fun getFavoriteById(ownerId: Long, favoriteId: Long): FavoriteEntity?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun addFavorite(favorite: FavoriteEntity): Long

    @Query("DELETE FROM favorites WHERE ownerId = :ownerId AND chatId = :chatId AND messageId = :messageId")
    suspend fun removeFavorite(ownerId: Long, chatId: String, messageId: Long)

    @Query("DELETE FROM favorites WHERE ownerId = :ownerId AND id IN (:favoriteIds)")
    suspend fun removeFavoritesByIds(ownerId: Long, favoriteIds: List<Long>)

    @Query("DELETE FROM favorites WHERE ownerId = :ownerId")
    suspend fun clearAllByOwner(ownerId: Long)
}

