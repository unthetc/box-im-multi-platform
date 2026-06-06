package com.boxim.feature.profile.data.model

data class ComplaintInfo(
    val id: Long,
    val targetType: Int,
    val targetId: Long,
    val targetName: String,
    val type: Int, // 投诉类型


    val content: String,
    val status: Int, // 1-审核中 2-已处理


    val createTime: String,
    val resolvedTime: String? = null,
    val resolvedType: Int? = null, // 1-违规处罚 2-暂无违规


    val resolvedSummary: String? = null,
    val images: List<ComplaintInfoImage> = emptyList()
)

data class ComplaintInfoImage(
    val originalUrl: String,
    val thumbUrl: String
)

