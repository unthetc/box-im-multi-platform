package com.boxim.core.network.model.system

import com.squareup.moshi.Json
import com.squareup.moshi.JsonClass

@JsonClass(generateAdapter = true)
data class SystemConfigResponse(
    @Json(name = "app") val app: AppConfig? = null,
    @Json(name = "registration") val registration: RegistrationConfig? = null,
    @Json(name = "appInReview") val appInReview: Boolean = false
)

@JsonClass(generateAdapter = true)
data class AppConfig(
    @Json(name = "name") val name: String? = null,
    @Json(name = "version") val version: String? = null,
    @Json(name = "logo") val logo: String? = null
)

@JsonClass(generateAdapter = true)
data class RegistrationConfig(
    @Json(name = "mode") val mode: List<String>? = null
)
