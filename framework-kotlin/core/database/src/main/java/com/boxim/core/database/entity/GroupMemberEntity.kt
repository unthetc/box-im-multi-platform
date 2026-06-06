package com.boxim.core.database.entity

import androidx.room.Entity
import androidx.room.Index

@Entity(
    tableName = "group_members",
    primaryKeys = ["groupId", "userId", "ownerId"],
    indices = [
        Index(value = ["ownerId"]),
        Index(value = ["ownerId", "groupId"])
    ]
)
data class GroupMemberEntity(
    val groupId: Long,
    val userId: Long,
    val ownerId: Long, // 当前登录用户ID


    val nickName: String,
    val headImage: String? = null,
    val remarkNickName: String? = null,
    val isManager: Boolean = false, // 是否管理员


    val isMuted: Boolean = false, // 是否被禁言


    val online: Boolean = false,
    val quit: Boolean = false // 是否已退出


)
