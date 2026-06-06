package com.boxim.core.database.entity

import androidx.room.Entity
import androidx.room.Index

@Entity(
    tableName = "chats",
    primaryKeys = ["id", "ownerId"],
    indices = [
        Index(value = ["ownerId"]),
        Index(value = ["ownerId", "isTop", "lastSendTime"])
    ]
)
data class ChatEntity(
    val id: String, // "${type}_${targetId}"


    val ownerId: Long, // 当前登录用户ID


    val type: String, // PRIVATE, GROUP, SYSTEM


    val targetId: Long,
    val showName: String,
    val headImage: String? = null,
    val lastContent: String? = null,
    val lastSendTime: Long,
    val unreadCount: Int = 0,
    val isDnd: Boolean = false, // 免打扰


    val isTop: Boolean = false, // 置顶


    val atMe: Boolean = false, // 有人@我


    val atAll: Boolean = false, // @全体


    val lastAtMessageId: Long = -1,
    val sendNickName: String? = null, // 最后消息发送者昵称

    val companyName: String? = null, // 公司名称

    val updateTime: Long = System.currentTimeMillis()
) {
    companion object {
        const val TYPE_PRIVATE = "PRIVATE"
        const val TYPE_GROUP = "GROUP"
        const val TYPE_SYSTEM = "SYSTEM"

        fun createChatId(type: String, targetId: Long): String {
            return "${type}_${targetId}"
        }
    }
}
