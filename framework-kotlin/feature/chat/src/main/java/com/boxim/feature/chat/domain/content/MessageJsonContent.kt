package com.boxim.feature.chat.domain.content

import com.squareup.moshi.JsonClass

@JsonClass(generateAdapter = true)
data class ImageJsonContent(
    val originUrl: String? = null,
    val thumbUrl: String? = null,
    val url: String? = null,
    val width: Int? = null,
    val height: Int? = null
)

@JsonClass(generateAdapter = true)
data class VideoJsonContent(
    val videoUrl: String? = null,
    val coverUrl: String? = null,
    val duration: Int? = null
)

@JsonClass(generateAdapter = true)
data class VoiceJsonContent(
    val url: String? = null,
    val duration: Int = 0
)

@JsonClass(generateAdapter = true)
data class FileJsonContent(
    val url: String? = null,
    val name: String? = null,
    val size: Long = 0
)

@JsonClass(generateAdapter = true)
data class UserCardJsonContent(
    val userId: Long = 0,
    val nickName: String? = null,
    val headImage: String? = null
)

@JsonClass(generateAdapter = true)
data class GroupCardJsonContent(
    val groupId: Long = 0,
    val groupName: String? = null,
    val headImage: String? = null,
    val token: BizTokenJsonContent? = null
)

@JsonClass(generateAdapter = true)
data class BizTokenJsonContent(
    val token: String? = null,
    val type: Int? = null,
    val expiredIn: Long? = null
)

@JsonClass(generateAdapter = true)
data class StickerJsonContent(
    val id: Long? = null,
    val albumId: Long? = null,
    val name: String? = null,
    val imageUrl: String? = null,
    val width: Int? = null,
    val height: Int? = null
)
