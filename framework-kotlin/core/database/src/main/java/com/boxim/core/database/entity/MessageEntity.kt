package com.boxim.core.database.entity

import androidx.room.Entity
import androidx.room.Index

@Entity(
    tableName = "messages",
    primaryKeys = ["id", "ownerId"],
    indices = [
        Index(value = ["ownerId"]),
        Index(value = ["ownerId", "chatId", "sendTime"]), // 会话消息列表查询


        Index(value = ["ownerId", "chatId", "id"]), // 分页加载优化


        Index(value = ["sendId"]), // 按发送者查询


        Index(value = ["type"]), // 按消息类型筛选


        Index(value = ["status"]) // 发送状态查询


    ]
)
data class MessageEntity(
    val id: Long,
    val ownerId: Long, // 当前登录用户ID



    val chatId: String,
    val tmpId: String? = null, // 临时ID


    val sendId: Long,
    val recvId: Long? = null,
    val groupId: Long? = null,
    val type: Int,
    val content: String, // 消息内容

    val sendTime: Long,
    val status: Int = 0, // 0-发送中 1-已发送 2-已送达 3-已读 4-失败


    val selfSend: Boolean = false,
    val receipt: Boolean = false, // 是否回执消息- receipt


    val readedCount: Int = 0, // 群消息已读人数


    val receiptOk: Boolean = false, // 回执消息是否全部已读


    val atUserIds: String? = null, // @用户列表 JSON数组


    val quoteMessageId: Long? = null, // 引用消息ID


    val quoteMessageJson: String? = null, // 引用消息的完整数据

    val isDeleted: Boolean = false, // 软删除标记


    val localPath: String? = null // 本地文件路径


) {
    companion object {
        const val STATUS_SENDING = 0
        const val STATUS_SENT = 1
        const val STATUS_DELIVERED = 2
        const val STATUS_READ = 3
        const val STATUS_FAILED = 4
    }
}
