package com.boxim.core.network.model.group

import com.squareup.moshi.Json
import com.squareup.moshi.JsonClass
import com.boxim.core.network.model.common.BizTokenDto

@JsonClass(generateAdapter = true)
data class GroupResponse(
    @Json(name = "id") val id: Long,
    @Json(name = "name") val name: String,
    @Json(name = "headImage") val headImage: String?,
    @Json(name = "headImageThumb") val headImageThumb: String?,
    @Json(name = "ownerId") val ownerId: Long? = null,
    @Json(name = "notice") val notice: String?,
    @Json(name = "remarkGroupName") val remarkGroupName: String?,
    @Json(name = "showGroupName") val showGroupName: String? = null,
    @Json(name = "isDnd") val isDnd: Boolean? = null,
    @Json(name = "isTop") val isTop: Boolean? = null,
    @Json(name = "isMuted") val isMuted: Boolean? = null,
    @Json(name = "isAllMuted") val isAllMuted: Boolean? = null,
    @Json(name = "isAllowInvite") val isAllowInvite: Boolean? = null,
    @Json(name = "isAllowShareCard") val isAllowShareCard: Boolean? = null,
    @Json(name = "quit") val quit: Boolean? = null,
    @Json(name = "dissolve") val dissolve: Boolean? = null,
    @Json(name = "isBanned") val isBanned: Boolean? = null,
    @Json(name = "reason") val reason: String? = null,
    @Json(name = "memberCount") val memberCount: Int = 0,
    @Json(name = "topMessageId") val topMessageId: Long? = null,
    @Json(name = "topMessage") val topMessage: GroupTopMessageResponse? = null
) {
    val displayName: String
        get() = remarkGroupName?.takeIf { it.isNotEmpty() }
            ?: showGroupName?.takeIf { it.isNotEmpty() }
            ?: name
}

@JsonClass(generateAdapter = true)
data class GroupTopMessageResponse(
    @Json(name = "id") val id: Long? = null,
    @Json(name = "messageId") val messageId: Long? = null,
    @Json(name = "sendId") val sendId: Long? = null,
    @Json(name = "recvId") val recvId: Long? = null,
    @Json(name = "groupId") val groupId: Long? = null,
    @Json(name = "type") val type: Int? = null,
    @Json(name = "content") val content: String? = null,
    @Json(name = "sendTime") val sendTime: Long? = null,
    @Json(name = "status") val status: Int? = null,
    @Json(name = "receipt") val receipt: Boolean? = null,
    @Json(name = "readedCount") val readedCount: Int? = null,
    @Json(name = "sendNickName") val sendNickName: String? = null,
    @Json(name = "sendHeadImage") val sendHeadImage: String? = null
)

@JsonClass(generateAdapter = true)
data class GroupMemberResponse(
    @Json(name = "userId") val userId: Long,
    @Json(name = "nickName") val nickName: String?,
    @Json(name = "showNickName") val showNickName: String?,
    @Json(name = "headImage") val headImage: String?,
    @Json(name = "headImageThumb") val headImageThumb: String?,
    @Json(name = "remarkNickName") val remarkNickName: String?,
    @Json(name = "isManager") val isManager: Boolean = false,
    @Json(name = "isMuted") val isMuted: Boolean = false,
    @Json(name = "online") val online: Boolean = false,
    @Json(name = "quit") val quit: Boolean = false
)

@JsonClass(generateAdapter = true)
data class CreateGroupRequest(
    @Json(name = "name") val name: String,
    @Json(name = "headImage") val headImage: String? = null,
    @Json(name = "headImageThumb") val headImageThumb: String? = null,
    @Json(name = "ownerId") val ownerId: Long? = null,
    @Json(name = "notice") val notice: String? = null,
    @Json(name = "remarkGroupName") val remarkGroupName: String? = null,
    @Json(name = "remarkNickName") val remarkNickName: String? = null,
    @Json(name = "isDnd") val isDnd: Boolean = false,
    @Json(name = "isTop") val isTop: Boolean = false,
    @Json(name = "isMuted") val isMuted: Boolean = false,
    @Json(name = "isAllMuted") val isAllMuted: Boolean = false,
    @Json(name = "isAllowInvite") val isAllowInvite: Boolean = true,
    @Json(name = "isAllowShareCard") val isAllowShareCard: Boolean = true
)

@JsonClass(generateAdapter = true)
data class UpdateGroupRequest(
    @Json(name = "id") val id: Long,
    @Json(name = "name") val name: String? = null,
    @Json(name = "headImage") val headImage: String? = null,
    @Json(name = "headImageThumb") val headImageThumb: String? = null,
    @Json(name = "notice") val notice: String? = null,
    @Json(name = "remarkGroupName") val remarkGroupName: String? = null,
    @Json(name = "remarkNickName") val remarkNickName: String? = null
)

@JsonClass(generateAdapter = true)
data class InviteMembersRequest(
    @Json(name = "groupId") val groupId: Long,
    @Json(name = "friendIds") val friendIds: List<Long>
)

@JsonClass(generateAdapter = true)
data class JoinGroupRequest(
    @Json(name = "groupId") val groupId: Long
)

@JsonClass(generateAdapter = true)
data class GroupJoinByTokenRequest(
    @Json(name = "groupId") val groupId: Long,
    @Json(name = "token") val token: BizTokenDto
)

@JsonClass(generateAdapter = true)
data class RemoveMembersRequest(
    @Json(name = "groupId") val groupId: Long,
    @Json(name = "userIds") val userIds: List<Long>
)

@JsonClass(generateAdapter = true)
data class MuteMembersRequest(
    @Json(name = "groupId") val groupId: Long,
    @Json(name = "userIds") val userIds: List<Long>,
    @Json(name = "isMuted") val isMuted: Boolean
)

@JsonClass(generateAdapter = true)
data class MuteAllRequest(
    @Json(name = "id") val id: Long,
    @Json(name = "isMuted") val isMuted: Boolean
)

@JsonClass(generateAdapter = true)
data class AllowInviteRequest(
    @Json(name = "groupId") val groupId: Long,
    @Json(name = "isAllowInvite") val isAllowInvite: Boolean
)

@JsonClass(generateAdapter = true)
data class AllowShareCardRequest(
    @Json(name = "groupId") val groupId: Long,
    @Json(name = "isAllowShareCard") val isAllowShareCard: Boolean
)

@JsonClass(generateAdapter = true)
data class ManagerRequest(
    @Json(name = "groupId") val groupId: Long,
    @Json(name = "userIds") val userIds: List<Long>
)

@JsonClass(generateAdapter = true)
data class GroupTopRequest(
    @Json(name = "groupId") val groupId: Long,
    @Json(name = "isTop") val isTop: Boolean
)

@JsonClass(generateAdapter = true)
data class GroupDndRequest(
    @Json(name = "groupId") val groupId: Long,
    @Json(name = "isDnd") val isDnd: Boolean
)
