package com.boxim.core.network.model.realname

import com.squareup.moshi.Json
import com.squareup.moshi.JsonClass

@JsonClass(generateAdapter = true)
data class RealNameAuthInfoResponse(
    @Json(name = "authStatus") val authStatus: Int = 0,
    @Json(name = "realName") val realName: String? = null,
    @Json(name = "idCardNumber") val idCardNumber: String? = null,
    @Json(name = "idCardFront") val idCardFront: String? = null,
    @Json(name = "idCardBack") val idCardBack: String? = null,
    @Json(name = "authTime") val authTime: String? = null,
    @Json(name = "auditTime") val auditTime: String? = null,
    @Json(name = "failReason") val failReason: String? = null
)

@JsonClass(generateAdapter = true)
data class RealNameAuthRequest(
    @Json(name = "realName") val realName: String,
    @Json(name = "idCardNumber") val idCardNumber: String,
    @Json(name = "idCardFront") val idCardFront: String,
    @Json(name = "idCardBack") val idCardBack: String
)
