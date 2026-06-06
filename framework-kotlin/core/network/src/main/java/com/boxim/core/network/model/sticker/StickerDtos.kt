package com.boxim.core.network.model.sticker

import com.squareup.moshi.Json
import com.squareup.moshi.JsonClass

@JsonClass(generateAdapter = true)
data class StickerAlbumResponse(
    @Json(name = "id") val id: Long,
    @Json(name = "name") val name: String? = null,
    @Json(name = "cover") val cover: String? = null,
    @Json(name = "logoUrl") val logoUrl: String? = null,
    @Json(name = "count") val count: Int = 0
) {
    val tabImageUrl: String?
        get() = logoUrl?.takeIf { it.isNotBlank() } ?: cover?.takeIf { it.isNotBlank() }
}

@JsonClass(generateAdapter = true)
data class StickerResponse(
    @Json(name = "id") val id: Long,
    @Json(name = "albumId") val albumId: Long? = null,
    @Json(name = "name") val name: String? = null,
    @Json(name = "url") val url: String? = null,
    @Json(name = "imageUrl") val imageUrl: String? = null,
    @Json(name = "thumbUrl") val thumbUrl: String? = null
)

@JsonClass(generateAdapter = true)
data class CustomStickerResponse(
    @Json(name = "id") val id: Long,
    @Json(name = "stickerId") val stickerId: Long? = null,
    @Json(name = "albumId") val albumId: Long? = null,
    @Json(name = "name") val name: String? = null,
    @Json(name = "imageUrl") val imageUrl: String? = null,
    @Json(name = "thumbUrl") val thumbUrl: String? = null,
    @Json(name = "width") val width: Int? = null,
    @Json(name = "height") val height: Int? = null
)

@JsonClass(generateAdapter = true)
data class CustomStickerAddRequest(
    @Json(name = "name") val name: String = "",
    @Json(name = "imageUrl") val imageUrl: String,
    @Json(name = "thumbUrl") val thumbUrl: String? = null,
    @Json(name = "width") val width: Int = 0,
    @Json(name = "height") val height: Int = 0
)
