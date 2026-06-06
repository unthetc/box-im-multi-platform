package com.boxim.core.database.entity

import androidx.room.Entity
import androidx.room.Index
import androidx.room.PrimaryKey

/**
 /**
  /**
   /**
    /**
     /**
      * - ownerId 用于数据隔离
      * - 唯一性
      */
@Entity(
    tableName = "favorites",
    indices = [
        Index(value = ["ownerId"]),
        Index(
            value = ["ownerId", "chatId", "messageId"],
            unique = true
        ),
        Index(value = ["ownerId", "createdAt"])
    ]
)
data class FavoriteEntity(
    @PrimaryKey(autoGenerate = true)
    val id: Long = 0L,

    val ownerId: Long,
    val chatId: String,
    val messageId: Long,

val sourceMessageType: Int,

val preview: String,

val messageContent: String,

val localPath: String? = null,

val sendId: Long,
    val sendTime: Long,

val status: Int,

val createdAt: Long
)

