package com.boxim.core.network.model.common

import com.squareup.moshi.Json
import com.squareup.moshi.JsonClass

@JsonClass(generateAdapter = true)
data class BizTokenDto(
    @Json(name = "token") val token: String,
    @Json(name = "type") val type: Int,
    @Json(name = "expiredIn") val expiredIn: Long? = null
)

