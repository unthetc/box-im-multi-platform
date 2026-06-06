package com.boxim.core.network.model.chat

import com.squareup.moshi.Json
import com.squareup.moshi.JsonClass

@JsonClass(generateAdapter = true)
data class OfflineMessageResponse(
    @Json(name = "id") val id: Long,
    @Json(name = "sendId") val sendId: Long,
    @Json(name = "recvId") val recvId: Long? = null,
    @Json(name = "groupId") val groupId: Long? = null,
    @Json(name = "type") val type: Int,
    @Json(name = "content") val content: String?,
    @Json(name = "sendTime") val sendTime: Long,
    @Json(name = "status") val status: Int = 0,
    @Json(name = "sendNickName") val sendNickName: String? = null,
    @Json(name = "sendHeadImage") val sendHeadImage: String? = null,
    @Json(name = "atUserIds") val atUserIds: List<Long>? = null,
    @Json(name = "readedCount") val readedCount: Int = 0,
    @Json(name = "quoteMessageId") val quoteMessageId: Long? = null
)

@JsonClass(generateAdapter = true)
data class MessageRequest(
    val recvId: Long? = null,
    val groupId: Long? = null,
    val content: String,
    val type: Int,
    val atUserIds: List<Long>? = null,
    val quoteMessageId: Long? = null,
    val receipt: Boolean = false
)

@JsonClass(generateAdapter = true)
data class SendMessageResponse(
    val id: Long,
    val sendTime: Long,
    val status: Int,
    val content: String? = null,
    val quoteMessage: QuoteMessageInfo? = null
)

@JsonClass(generateAdapter = true)
data class QuoteMessageInfo(
    val id: Long,
    val sendId: Long,
    val sendNickName: String?,
    val content: String,
    val type: Int
)

@JsonClass(generateAdapter = true)
data class SystemMessageContentResponse(
    val contentType: Int,
    val richText: String?,
    val externLink: String?
)
