package com.boxim.core.domain.model

import androidx.compose.runtime.Immutable

@Immutable
data class Message(
    val id: Long,
    val chatId: String,
    val tmpId: String? = null,
    val sendId: Long,
    val recvId: Long? = null,
    val groupId: Long? = null,
    val type: Int,
    val content: String,
    val sendTime: Long,
    val status: MessageStatus = MessageStatus.SENDING,
    val selfSend: Boolean = false,
    val readedCount: Int = 0,
    val receiptOk: Boolean = false,
    val atUserIds: List<Long>? = null,
    val quoteMessageId: Long? = null,
    val isDeleted: Boolean = false,
    val localPath: String? = null,
    val receipt: Boolean = false, // 是否回执消息

    // 附加信息
    val senderName: String? = null,
    val senderAvatar: String? = null,
    val quoteMessage: Message? = null // 引用消息详情


)

enum class MessageStatus(val value: Int) {
    FAILED(-2), // 发送失败


    SENDING(-1), // 发送中


    PENDING(0), // 未送达


    DELIVERED(1), // 已送达


    RECALLED(2), // 已撤回


    READ(3); // 消息已读



    companion object {
        fun fromValue(value: Int): MessageStatus {
            return entries.find { it.value == value } ?: PENDING
        }
    }
}


