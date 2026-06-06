package com.boxim.core.network.model

import com.squareup.moshi.Json
import com.squareup.moshi.JsonClass

object UserRequests {

    @JsonClass(generateAdapter = true)
    data class UpdateUserRequest(
        @Json(name = "id")
        val id: Long, // 必填字段


        
        @Json(name = "userName")
        val userName: String, // 必填字段


        
        @Json(name = "nickName")
        val nickName: String? = null,

        @Json(name = "headImage")
        val headImage: String? = null,

        @Json(name = "headImageThumb")
        val headImageThumb: String? = null,

        @Json(name = "sex")
        val sex: Int? = null,

        @Json(name = "signature")
        val signature: String? = null,
        
        @Json(name = "phone")
        val phone: String? = null,
        
        @Json(name = "email")
        val email: String? = null,
        
        @Json(name = "companyName")
        val companyName: String? = null,
        
        @Json(name = "type")
        val type: Int? = null,
        
        @Json(name = "isBanned")
        val isBanned: Boolean? = null,
        
        @Json(name = "reason")
        val reason: String? = null,
        
        @Json(name = "isManualApprove")
        val isManualApprove: Boolean? = null,
        
        @Json(name = "isAudioTip")
        val isAudioTip: Boolean? = null,
        
        @Json(name = "status")
        val status: Int? = null,
        
        @Json(name = "authStatus")
        val authStatus: Int? = null,
        
        @Json(name = "online")
        val online: Boolean? = null
    )

@JsonClass(generateAdapter = true)
    data class ChangePasswordRequest(
        @Json(name = "oldPassword")
        val oldPassword: String,

        @Json(name = "newPassword")
        val newPassword: String,
        
        @Json(name = "confirmPassword")
        val confirmPassword: String
    )

@JsonClass(generateAdapter = true)
    data class BindPhoneRequest(
        @Json(name = "phone")
        val phone: String,

        @Json(name = "code")
        val code: String
    )

@JsonClass(generateAdapter = true)
    data class BindEmailRequest(
        @Json(name = "email")
        val email: String,

        @Json(name = "code")
        val code: String
    )

@JsonClass(generateAdapter = true)
    data class ManualApproveRequest(
        @Json(name = "manualApprove")
        val manualApprove: Boolean
    )

@JsonClass(generateAdapter = true)
    data class AudioTipRequest(
        @Json(name = "audioTip")
        val audioTip: Boolean
    )
}

