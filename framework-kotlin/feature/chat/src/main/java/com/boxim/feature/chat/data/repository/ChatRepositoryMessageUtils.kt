package com.boxim.feature.chat.data.repository

private const val TAG = "ChatRepository"

internal suspend fun maybeInsertTimeTip(
    chatId: String,
    sendTime: Long,
    ownerId: Long,
    lastTimeTipMap: MutableMap<String, Long>,
    timeTipInterval: Long,
    messageCacheManager: MessageCacheManager,
) {
    val lastTimeTip = lastTimeTipMap[chatId] ?: 0L
    if (sendTime - lastTimeTip > timeTipInterval) {
        // 时间提示使用 nanoTime 作为唯一 id
        val timeTipEntity = MessageEntity(
            id = System.nanoTime(),
            ownerId = ownerId,
            chatId = chatId,
            tmpId = null,
            sendId = 0,
            recvId = null,
            groupId = null,
            type = MessageType.TIP_TIME,
            content = "",
            sendTime = sendTime,
            status = 0,
            selfSend = false,
            readedCount = 0,
            atUserIds = null,
            quoteMessageId = null,
            isDeleted = false,
            localPath = null,
        )
        messageCacheManager.addMessage(timeTipEntity)
        lastTimeTipMap[chatId] = sendTime
    }
}

internal fun injectTimeTips(
    list: List<Message>,
    chatId: String,
    timeTipInterval: Long,
): List<Message> {
    if (list.isEmpty()) return list
    // 先按时间正序注入时间提示，再整体倒序返回，保证最终列表与 UI 使用的 reverseLayout=true 配合时新消息仍在底部
    // 使用 做稳定排序，确保
    val sorted = list.sortedWith(compareBy<Message> { it.sendTime }.thenBy { it.id })
    val result = mutableListOf<Message>()
    var lastTimeTip = 0L
    for (m in sorted) {
        when (m.type) {
            MessageType.TIP_TIME, MessageType.TIP_TEXT -> {
                if (m.type == MessageType.TIP_TIME) lastTimeTip = m.sendTime
                result.add(m)
                continue
            }
            MessageType.SYSTEM_MESSAGE -> {
                result.add(m)
                continue
            }
            else -> Unit
        }
        if (m.sendTime > 0 && (m.sendTime - lastTimeTip > timeTipInterval)) {
            result.add(createTimeTipMessage(chatId, m.sendTime))
            lastTimeTip = m.sendTime
        }
        result.add(m)
    }
    // 输入为时间正序列表，输出也为正序；为了与数据库默认的 sendTime DESC 以及 UI 的 reverseLayout=true 保持一致，这里整体反转为倒序
    return result.asReversed()
}

private fun createTimeTipMessage(chatId: String, sendTime: Long): Message = Message(
    id = -sendTime,
    chatId = chatId,
    tmpId = null,
    sendId = 0L,
    recvId = null,
    groupId = null,
    type = MessageType.TIP_TIME,
    content = "",
    sendTime = sendTime,
    status = MessageStatus.PENDING,
    selfSend = false,
    readedCount = 0,
    atUserIds = null,
    quoteMessageId = null,
    isDeleted = false,
    localPath = null,
    receipt = false,
)

internal fun createMessageEntity(
    message: WsMessageData,
    chatId: String,
    isSelfSend: Boolean,
    isGroup: Boolean,
    targetId: Long,
    ownerId: Long,
): MessageEntity {
    // 将引用消息序列化为 JSON
    val quoteMessageJson = message.quoteMessage?.let { quote ->
        try {
            org.json.JSONObject().apply {
                put("id", quote.id)
                put("sendId", quote.sendId)
                put("type", quote.type)
                put("content", quote.content)
                put("status", quote.status)
                put("sendNickName", quote.sendNickName)
                put("sendHeadImage", quote.sendHeadImage)
            }.toString()
        } catch (e: Exception) {
            Log.e(TAG, "序列化引用消息失败", e)
            null
        }
    }

    // 对于系统消息，将 title/coverUrl/intro 打包成 JSON 存储
    val content = if (message.type == MessageType.SYSTEM_MESSAGE) {
        try {
            org.json.JSONObject().apply {
                put("title", message.title ?: "")
                put("coverUrl", message.coverUrl ?: "")
                put("intro", message.intro ?: "")
                put("content", message.content)
            }.toString()
        } catch (e: Exception) {
            Log.e(TAG, "序列化系统消息失败", e)
            message.content
        }
    } else {
        message.content
    }

    return MessageEntity(
        id = message.id,
        ownerId = ownerId,
        chatId = chatId,
        tmpId = null,
        sendId = message.sendId,
        recvId = if (!isGroup) message.recvId else null,
        groupId = if (isGroup) targetId else null,
        type = message.type,
        content = content,
        sendTime = message.sendTime,
        status = message.status,
        selfSend = isSelfSend,
        receipt = message.receipt,
        readedCount = message.readedCount,
        receiptOk = message.receiptOk,
        atUserIds = message.atUserIds?.joinToString(","),
        quoteMessageId = message.getEffectiveQuoteMessageId(),
        quoteMessageJson = quoteMessageJson,
        isDeleted = false,
        localPath = null,
    )
}

