package com.boxim.core.network.model.file

import com.squareup.moshi.Json
import com.squareup.moshi.JsonClass

@JsonClass(generateAdapter = true)
data class FileUploadResponse(
    @Json(name = "originUrl") val originUrl: String? = null,
    @Json(name = "thumbUrl") val thumbUrl: String? = null,
    @Json(name = "url") val url: String? = null,
    @Json(name = "name") val name: String? = null,
    @Json(name = "size") val size: Long? = null,
    @Json(name = "width") val width: Int? = null,
    @Json(name = "height") val height: Int? = null
) {
    val bestUrl: String get() = originUrl ?: thumbUrl ?: url ?: ""
}

@JsonClass(generateAdapter = true)
data class VideoUploadResponse(
    @Json(name = "videoUrl") val videoUrl: String? = null,
    @Json(name = "url") val url: String? = null,
    @Json(name = "coverUrl") val coverUrl: String? = null,
    @Json(name = "duration") val duration: Int? = null,
    @Json(name = "size") val size: Long? = null
) {
    val bestUrl: String get() = videoUrl ?: url ?: ""
}
