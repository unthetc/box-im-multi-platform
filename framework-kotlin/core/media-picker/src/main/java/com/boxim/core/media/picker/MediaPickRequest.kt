package com.boxim.core.media.picker

data class MediaPickRequest(
    val mime: MediaPickMime = MediaPickMime.IMAGE,
    val maxSelectNum: Int = 9,
    val enableCompress: Boolean = false,
    val enablePreviewCrop: Boolean = false,
)
