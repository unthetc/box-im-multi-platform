package com.boxim.core.network.model

import com.squareup.moshi.Json
import com.squareup.moshi.JsonClass

@JsonClass(generateAdapter = true)
data class UserResponse(
    @Json(name = "id")
    val id: Long,

    @Json(name = "userName")
    val userName: String,

    @Json(name = "nickName")
    val nickName: String,

    @Json(name = "headImage")
    val headImage: String? = null,

    @Json(name = "headImageThumb")
    val headImageThumb: String? = null,

    @Json(name = "sex")
    val sex: Int? = null, // 0-男 1-女



    @Json(name = "signature")
    val signature: String? = null,

    @Json(name = "phone")
    val phone: String? = null,

    @Json(name = "email")
    val email: String? = null,

    @Json(name = "companyName")
    val companyName: String? = null,

    @Json(name = "type")
    val type: Int = 1, // 用户类型



    @Json(name = "isBanned")
    val isBanned: Boolean = false,

    @Json(name = "reason")
    val reason: String? = null,

    @Json(name = "isManualApprove")
    val isManualApprove: Boolean = false, // 添加好友是否需要验证



    @Json(name = "isAudioTip")
    val isAudioTip: Boolean = false, // 消息声音提示



    @Json(name = "status")
    val status: Int = 0,

    @Json(name = "authStatus")
    val authStatus: Int = 0, // 实名认证状态



    @Json(name = "online")
    val online: Boolean? = null
)

