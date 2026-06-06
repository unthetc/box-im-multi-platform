package com.boxim.core.network.model.complaint

data class ComplaintPageItem(
    val id: Long,
    val targetType: Int,
    val targetId: Long,
    val targetName: String,
    val type: Int,
    val content: String,
    val status: Int,
    val createTime: String,
    val resolvedTime: String?,
    val resolvedType: Int?,
    val resolvedSummary: String?
)

data class ComplaintRequest(
    val targetType: Int,
    val targetId: Long,
    val targetName: String,
    val type: Int,
    val content: String,
    val images: List<ComplaintImage>
)

data class ComplaintImage(
    val originalUrl: String,
    val thumbUrl: String
)

data class ComplaintDetailResponse(
    val id: Long,
    val targetType: Int,
    val targetId: Long,
    val targetName: String,
    val type: Int,
    val content: String,
    val status: Int,
    val createTime: String,
    val resolvedTime: String?,
    val resolvedType: Int?,
    val resolvedSummary: String?,
    val images: List<ComplaintImage>?
)
