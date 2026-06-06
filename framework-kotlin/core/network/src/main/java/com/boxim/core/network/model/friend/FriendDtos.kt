package com.boxim.core.network.model.friend

import com.squareup.moshi.Json
import com.squareup.moshi.JsonClass

@JsonClass(generateAdapter = true)
data class FriendResponse(
    @Json(name = "id") val id: Long,
    @Json(name = "nickName") val nickName: String,
    @Json(name = "headImage") val headImage: String?,
    @Json(name = "headImageThumb") val headImageThumb: String?,
    @Json(name = "remarkNickName") val remarkNickName: String?,
    @Json(name = "showNickName") val showNickName: String? = null,
    @Json(name = "online") val online: Boolean = false,
    @Json(name = "isDnd") val isDnd: Boolean? = false,
    @Json(name = "isTop") val isTop: Boolean = false,
    @Json(name = "companyName") val companyName: String? = null,
    @Json(name = "deleted") val deleted: Boolean = false
) {
    val displayName: String
        get() = showNickName ?: remarkNickName?.takeIf { it.isNotEmpty() } ?: nickName
}

@JsonClass(generateAdapter = true)
data class SearchUserResponse(
    @Json(name = "id") val id: Long,
    @Json(name = "userName") val userName: String? = null,
    @Json(name = "nickName") val nickName: String? = null,
    @Json(name = "headImage") val headImage: String? = null,
    @Json(name = "headImageThumb") val headImageThumb: String? = null,
    @Json(name = "signature") val signature: String? = null,
    @Json(name = "companyName") val companyName: String? = null,
    @Json(name = "sex") val sex: Int? = null,
    @Json(name = "isInBlacklist") val isInBlacklist: Boolean? = null,
    @Json(name = "isFriend") val isFriend: Boolean = false,
    @Json(name = "phone") val phone: String? = null,
    @Json(name = "email") val email: String? = null
)

@JsonClass(generateAdapter = true)
data class FriendRequestResponse(
    @Json(name = "id") val id: Long? = null,
    @Json(name = "sendId") val sendId: Long? = null,
    @Json(name = "sendNickName") val sendNickName: String? = null,
    @Json(name = "sendHeadImage") val sendHeadImage: String? = null,
    @Json(name = "recvId") val recvId: Long? = null,
    @Json(name = "message") val message: String? = null,
    @Json(name = "status") val status: Int = 0,
    @Json(name = "createTime") val createTime: Long? = null
)

@JsonClass(generateAdapter = true)
data class SendFriendRequest(
    @Json(name = "friendId") val friendId: Long,
    @Json(name = "remark") val remark: String?
)

@JsonClass(generateAdapter = true)
data class UpdateFriendRequest(
    @Json(name = "friendId") val friendId: Long,
    @Json(name = "remarkNickName") val remarkNickName: String?
)

@JsonClass(generateAdapter = true)
data class FriendDndRequest(
    @Json(name = "friendId") val friendId: Long,
    @Json(name = "isDnd") val isDnd: Boolean
)

@JsonClass(generateAdapter = true)
data class FriendTopRequest(
    @Json(name = "friendId") val friendId: Long,
    @Json(name = "isTop") val isTop: Boolean
)

@JsonClass(generateAdapter = true)
data class ForwardMessageRequest(
    @Json(name = "recvId") val recvId: Long,
    @Json(name = "type") val type: Int,
    @Json(name = "content") val content: String
)
