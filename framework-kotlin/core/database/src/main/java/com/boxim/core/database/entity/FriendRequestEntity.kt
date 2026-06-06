package com.boxim.core.database.entity

import androidx.room.Entity
import androidx.room.Index

@Entity(
    tableName = "friend_requests",
    primaryKeys = ["id", "ownerId"],
    indices = [
        Index(value = ["ownerId"]),
        Index(value = ["ownerId", "status"])
    ]
)
data class FriendRequestEntity(
    val id: Long,
    val ownerId: Long, // 当前登录用户ID


    val sendId: Long, // 申请人ID


    val sendNickName: String, // 申请人昵称


    val sendHeadImage: String? = null, // 申请人头像


    val recvId: Long, // 接收人ID


    val remark: String? = null, // 申请备注


    val status: Int = 0, // 0-待处理 1-已


    val createTime: Long = System.currentTimeMillis()
) {
    companion object {
        const val STATUS_PENDING = 0
        const val STATUS_ACCEPTED = 1
        const val STATUS_REJECTED = 2
    }
}
