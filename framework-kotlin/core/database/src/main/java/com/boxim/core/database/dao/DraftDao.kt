package com.boxim.core.database.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import com.boxim.core.database.entity.DraftEntity
import kotlinx.coroutines.flow.Flow

@Dao
interface DraftDao {

    @Query("SELECT * FROM drafts WHERE chatId = :chatId AND ownerId = :ownerId LIMIT 1")
    suspend fun getDraft(chatId: String, ownerId: Long): DraftEntity?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertDraft(draft: DraftEntity)

    @Query("DELETE FROM drafts WHERE chatId = :chatId AND ownerId = :ownerId")
    suspend fun deleteDraft(chatId: String, ownerId: Long)

    @Query("DELETE FROM drafts WHERE ownerId = :ownerId")
    suspend fun clearAllByOwner(ownerId: Long)

    @Query("SELECT * FROM drafts WHERE ownerId = :ownerId ORDER BY updateTime DESC")
    fun observeAllDrafts(ownerId: Long): Flow<List<DraftEntity>>
}

