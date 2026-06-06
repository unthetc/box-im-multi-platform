package com.boxim.feature.profile.data.model

data class UserProfile(
    val id: Long,
    val userName: String,
    val nickName: String,
    val headImage: String?,
    val signature: String?,
    val sex: Int, // 0-男 1-女

    val companyName: String? = null // 公司名称


) {
    val sexText: String
        get() = when (sex) {
            0 -> "男"
            1 -> "女"
            else -> "未设置"
        }
}

