package com.boxim.core.domain.model

data class Chat(
    val id: String,
    val type: ChatType,
    val targetId: Long,
    val showName: String,
    val headImage: String?,
    val lastContent: String?,
    val lastSendTime: Long,
    val unreadCount: Int,
    val isDnd: Boolean,
    val isTop: Boolean,
    val atMe: Boolean,
    val atAll: Boolean,
    val isOnline: Boolean = false,
    val sendNickName: String? = null,
    val companyName: String? = null
)

enum class ChatType {
    PRIVATE,
    GROUP,
    SYSTEM
}

