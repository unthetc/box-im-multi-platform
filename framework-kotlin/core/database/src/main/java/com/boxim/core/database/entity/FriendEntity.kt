package com.boxim.core.database.entity

import androidx.room.Entity
import androidx.room.Index

@Entity(
    tableName = "friends",
    primaryKeys = ["id", "ownerId"],
    indices = [
        Index(value = ["ownerId"])
    ]
)
data class FriendEntity(
    val id: Long, // 好友的用户ID


    val ownerId: Long, // 当前登录用户ID


    val nickName: String,
    val headImage: String? = null,
    val remarkNickName: String? = null,
    val online: Boolean = false,
    val isDnd: Boolean = false,
    val isTop: Boolean = false,
    val companyName: String? = null, // 公司名称

    val deleted: Boolean = false
)
