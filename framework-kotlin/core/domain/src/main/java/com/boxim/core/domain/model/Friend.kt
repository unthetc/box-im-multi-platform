package com.boxim.core.domain.model

data class Friend(
    val id: Long,
    val nickName: String,
    val headImage: String?,
    val remarkNickName: String?,
    val online: Boolean = false,
    val isDnd: Boolean = false,
    val isTop: Boolean = false,
    val companyName: String? = null // 公司名称

) {
val showName: String
        get() = remarkNickName?.takeIf { it.isNotEmpty() } ?: nickName

val firstLetter: String
        get() {
            val name = showName
            if (name.isEmpty()) return "#"
            val first = name.first().uppercaseChar()
            return if (first in 'A'..'Z') first.toString() else "#"
        }
}

data class FriendRequest(
    val id: Long,
    val senderId: Long,
    val senderNickName: String,
    val senderHeadImage: String?,
    val receiverId: Long,
    val message: String?,
    val status: Int, // 1-待处理 2-已


    val requestTime: Long
)
