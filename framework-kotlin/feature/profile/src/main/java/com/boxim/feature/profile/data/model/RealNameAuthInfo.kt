package com.boxim.feature.profile.data.model

data class RealNameAuthInfo(
    val authStatus: Int = 0, // 0-未认证 1-待审核 2-已认证 3-认证失败


    val realName: String? = null,
    val idCardNumber: String? = null,
    val idCardFront: String? = null,
    val idCardBack: String? = null,
    val authTime: String? = null,
    val auditTime: String? = null,
    val failReason: String? = null
)

