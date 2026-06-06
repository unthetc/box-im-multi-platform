package com.boxim.core.database.entity

import androidx.room.Entity
import androidx.room.Index

/**
 /**
  /**
   /**
    /**
     /**
      * ownerId 用于隔离不
      * chatId 为会话唯一 ID
      */
@Entity(
    tableName = "drafts",
    primaryKeys = ["chatId", "ownerId"],
    indices = [
        Index(value = ["ownerId"]),
        Index(value = ["ownerId", "updateTime"])
    ]
)
data class DraftEntity(
    val chatId: String,
    val ownerId: Long,
    val content: String,
    val updateTime: Long = System.currentTimeMillis()
)

