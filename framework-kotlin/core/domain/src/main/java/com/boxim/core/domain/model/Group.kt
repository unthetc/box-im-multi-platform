package com.boxim.core.domain.model

data class Group(
    val id: Long,
    val name: String,
    val headImage: String?,
    val headImageThumb: String?,
    val ownerId: Long,
    val notice: String?,
    val remarkGroupName: String?,
    val isDnd: Boolean = false,
    val isTop: Boolean = false,
    val isMuted: Boolean = false,
    val isAllMuted: Boolean = false,
    val isAllowInvite: Boolean = true,
    val isAllowShareCard: Boolean = true,
    val quit: Boolean = false,
    val dissolve: Boolean = false, // 群聊是否已解散


    val isBanned: Boolean = false, // 群聊是否被封禁


    val reason: String? = null, // 封禁原因


    val memberCount: Int = 0
) {
val showName: String
        get() = remarkGroupName?.takeIf { it.isNotEmpty() } ?: name
}

data class GroupMember(
    val groupId: Long,
    val userId: Long,
    val nickName: String,
    val headImage: String?,
    val remarkNickName: String?,
    val isManager: Boolean = false,
    val isMuted: Boolean = false,
    val online: Boolean = false,
    val quit: Boolean = false
) {
val showName: String
        get() = remarkNickName?.takeIf { it.isNotEmpty() } ?: nickName
}
