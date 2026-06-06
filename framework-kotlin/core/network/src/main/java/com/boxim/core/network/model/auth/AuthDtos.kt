package com.boxim.core.network.model.auth

import com.squareup.moshi.Json
import com.squareup.moshi.JsonClass

@JsonClass(generateAdapter = true)
data class LoginRequest(
    val userName: String,
    val password: String,
    val terminal: Int = 1
)

@JsonClass(generateAdapter = true)
data class LoginResponse(
    @Json(name = "accessToken") val accessToken: String,
    @Json(name = "refreshToken") val refreshToken: String,
    @Json(name = "accessTokenExpiresIn") val accessTokenExpiresIn: Long,
    @Json(name = "refreshTokenExpiresIn") val refreshTokenExpiresIn: Long
)

@JsonClass(generateAdapter = true)
data class RefreshTokenResponse(
    @Json(name = "accessToken") val accessToken: String,
    @Json(name = "refreshToken") val refreshToken: String,
    @Json(name = "accessTokenExpiresIn") val accessTokenExpiresIn: Long,
    @Json(name = "refreshTokenExpiresIn") val refreshTokenExpiresIn: Long
)

@JsonClass(generateAdapter = true)
data class UserInfoResponse(
    val id: Long,
    val userName: String,
    val nickName: String,
    val headImage: String?,
    val headImageThumb: String?,
    val sex: Int = 0,
    val signature: String? = null,
    val phone: String? = null,
    val email: String? = null,
    val createdTime: Long? = null,
    val deleted: Boolean = false,
    val isBanned: Boolean = false
)

@JsonClass(generateAdapter = true)
data class CaptchaResponse(
    val id: String,
    val image: String
)

@JsonClass(generateAdapter = true)
data class SendSmsCodeRequest(
    @Json(name = "phone") val phone: String,
    // 图形验证码校验信息
    @Json(name = "id") val id: String,
    @Json(name = "code") val code: String
)

@JsonClass(generateAdapter = true)
data class SendEmailCodeRequest(@Json(name = "email") val email: String)

@JsonClass(generateAdapter = true)
data class ResetPasswordRequest(
    @Json(name = "phone") val phone: String? = null,
    @Json(name = "email") val email: String? = null,
    @Json(name = "code") val code: String,
    @Json(name = "mode") val mode: String,
    @Json(name = "password") val password: String,
    @Json(name = "confirmPassword") val confirmPassword: String
)

@JsonClass(generateAdapter = true)
data class QrLoginRequest(@Json(name = "qrCode") val qrCode: String)

@JsonClass(generateAdapter = true)
data class RegisterRequest(
    val userName: String,
    val password: String,
    val mode: String = "username",
    val phone: String? = null,
    val email: String? = null,
    val code: String? = null,
    val nickName: String? = null
)
