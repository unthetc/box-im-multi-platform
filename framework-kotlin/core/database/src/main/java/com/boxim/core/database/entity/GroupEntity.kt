package com.boxim.core.database.entity

import androidx.room.Entity
import androidx.room.Index

/**
 /**
  /**
   /**
    /**
     /**
      * ownerId 用于隔离不， 的数据隔离机制
      * creatorId 是群主ID
      */
@Entity(
    tableName = "groups",
    primaryKeys = ["id", "ownerId"],
    indices = [
        Index(value = ["ownerId"])
    ]
)
data class GroupEntity(
    val id: Long,
    val ownerId: Long, // 当前登录用户ID


    val name: String,
    val headImage: String? = null,
    val headImageThumb: String? = null,
    val creatorId: Long, // 群主ID


    val notice: String? = null, // 群公告


    val remarkGroupName: String? = null,
    val isDnd: Boolean = false, // 免打扰


    val isTop: Boolean = false, // 置顶


    val isMuted: Boolean = false, // 我是否被禁言


    val isAllMuted: Boolean = false, // 全员禁言


    val isAllowInvite: Boolean = true, // 允许普通成员邀请好友


    val isAllowShareCard: Boolean = true, // 允许普通成员分享名片


    val quit: Boolean = false, // 是否已退出


    val dissolve: Boolean = false, // 群聊是否已解散


    val isBanned: Boolean = false, // 群聊是否被封禁


    val reason: String? = null, // 封禁原因


    val memberCount: Int = 0 // 成员数


)
