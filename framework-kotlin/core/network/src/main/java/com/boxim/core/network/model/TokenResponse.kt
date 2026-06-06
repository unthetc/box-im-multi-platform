package com.boxim.core.network.model

import com.squareup.moshi.Json
import com.squareup.moshi.JsonClass

@JsonClass(generateAdapter = true)
data class RefreshTokenResponse(
    @Json(name = "accessToken")
    val accessToken: String,

    @Json(name = "refreshToken")
    val refreshToken: String,

    @Json(name = "accessTokenExpiresIn")
    val accessTokenExpiresIn: Long,

    @Json(name = "refreshTokenExpiresIn")
    val refreshTokenExpiresIn: Long
)

