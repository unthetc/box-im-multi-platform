import Foundation
import Combine

/// ChatRepository 扩展：消息撤回逻辑
extension ChatRepository {
    // - Recall Message

    /// 处理撤回消息
    func handleRecallMessage(_ msgData: WsMessageData, isGroup: Bool) {
        do {
            let ownerId = self.ownerId
            // message.content 是要撤回的消息 ID
            guard let recallMessageId = parseRecalledMessageId(from: msgData.content) else { return }

            // 获取要撤回的消息
            guard let targetMessage = try messageDAO.getMessageById(recallMessageId, ownerId: ownerId) else { return }
            let chatId = targetMessage.chatId

            // 构建撤回提示文本
            let recallSenderId = msgData.sendId ?? 0 // 处理可选的 sendId


            let tipContent: String
            if recallSenderId == ownerId {
                // 自己撤回
                tipContent = L("msg_you_recalled")
            } else if targetMessage.sendId != recallSenderId {
                // 管理员或其他系统角色撤回
                tipContent = L("msg_recalled")
            } else {
                // 对方撤回
                tipContent = L("msg_other_recalled")
            }

            // 更新消息为提示消息
            try messageDAO.updateMessageForRecall(
                messageId: recallMessageId,
                ownerId: ownerId,
                newType: MessageType.tipText.rawValue,
                newContent: tipContent,
                newStatus: MessageStatus.recall.rawValue
            )

            let recalledQuote = QuoteMessage(
                id: recallMessageId,
                sendId: 0,
                sendNickName: nil,
                type: MessageType.tipText.rawValue,
                content: BoxImStrings.localized("quote_recalled"),
                sendTime: 0,
                status: MessageStatus.recall.rawValue
            )
            if let jsonData = try? JSONEncoder().encode(recalledQuote),
               let jsonString = String(data: jsonData, encoding: .utf8) {
                try messageDAO.updateQuoteMessageForRecall(
                    chatId: chatId,
                    ownerId: ownerId,
                    recalledMessageId: recallMessageId,
                    newQuoteMessageJson: jsonString
                )
                // 刷新缓存，保证当前聊天页立即生效
                let affected = try messageDAO.getMessagesByQuoteMessageId(
                    chatId: chatId,
                    ownerId: ownerId,
                    recalledMessageId: recallMessageId
                )
                for m in affected {
                    try messageCacheManager.updateMessage(m)
                }
            }

            // 重新从数据库查询更新后的消息，然后更新缓存
            if let updatedMessage = try messageDAO.getMessageById(recallMessageId, ownerId: ownerId) {
                try messageCacheManager.updateMessage(updatedMessage)
            }

            // 更新会话最后内容
            try chatDAO.updateLastMessage(
                chatId,
                ownerId: ownerId,
                content: tipContent,
                sendTime: msgData.sendTime ?? Int64(Date().timeIntervalSince1970 * 1000)
            )

            // 通知 UI 刷新会话列表
            globalStateManager.notifyRefreshChats()
        } catch {
            #if DEBUG
            print("[ChatRepository] Handle recall message error: \(error)")
            #endif
        }
    }

    /// 解析撤回目标消息 ID
    private func parseRecalledMessageId(from content: String?) -> Int64? {
        guard let raw = content?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return nil
        }
        // 1) 纯数字
        if let id = Int64(raw) { return id }

        // 2) JSON：{"id":123} / {"messageId":123} / {"msgId":123} 等
        guard let data = raw.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        let keys = ["id", "messageId", "msgId"]
        for k in keys {
            if let n = obj[k] as? NSNumber { return n.int64Value }
            if let i = obj[k] as? Int { return Int64(i) }
            if let s = obj[k] as? String, let id = Int64(s) { return id }
        }
        return nil
    }

    /// 撤回消息
    func recallMessage(messageId: Int64, isGroup: Bool) -> AnyPublisher<Void, Error> {
        let ownerId = self.ownerId

        // 调用 API 撤回消息
        let api: BoxIMAPI = isGroup ?
            .recallGroup(messageId: messageId) : .recallPrivate(messageId: messageId)

        return networkService.requestPublisher(api)
            .tryMap { [weak self] (_: EmptyResponse) -> Void in
                guard let self = self else {
                    throw NSError(domain: "ChatRepository", code: -1)
                }

                // 更新本地消息为撤回状态
                let tipContent = L("msg_you_recalled")
                try self.messageDAO.updateMessageForRecall(
                    messageId: messageId,
                    ownerId: ownerId,
                    newType: MessageType.tipText.rawValue,
                    newContent: tipContent,
                    newStatus: MessageStatus.recall.rawValue
                )

                if let recalledMessage = try self.messageDAO.getMessageById(messageId, ownerId: ownerId) {
                    let recalledQuote = QuoteMessage(
                        id: messageId,
                        sendId: 0,
                        sendNickName: nil,
                        type: MessageType.tipText.rawValue,
                        content: BoxImStrings.localized("quote_recalled"),
                        sendTime: 0,
                        status: MessageStatus.recall.rawValue
                    )
                    if let jsonData = try? JSONEncoder().encode(recalledQuote),
                       let jsonString = String(data: jsonData, encoding: .utf8) {
                        try self.messageDAO.updateQuoteMessageForRecall(
                            chatId: recalledMessage.chatId,
                            ownerId: ownerId,
                            recalledMessageId: messageId,
                            newQuoteMessageJson: jsonString
                        )
                        let affected = try self.messageDAO.getMessagesByQuoteMessageId(
                            chatId: recalledMessage.chatId,
                            ownerId: ownerId,
                            recalledMessageId: messageId
                        )
                        for m in affected {
                            try self.messageCacheManager.updateMessage(m)
                        }
                    }
                }

                // 重新从数据库查询更新后的消息，然后更新缓存
                guard let updatedMessage = try self.messageDAO.getMessageById(messageId, ownerId: ownerId) else {
                    throw NSError(domain: "ChatRepository", code: -1, userInfo: [NSLocalizedDescriptionKey: "Message not found after recall"])
                }

                try self.messageCacheManager.updateMessage(updatedMessage)

                // 撤回后按真实最后一条更新会话展示，与删除逻辑一致
                let chatId = updatedMessage.chatId
                let latest = try self.messageDAO.getMessages(chatId: chatId, ownerId: ownerId, limit: 1)
                if let last = latest.first {
                    let content = self.formatLastContent(last.type, last.content)
                    try self.chatDAO.updateLastMessage(chatId, ownerId: ownerId, content: content, sendTime: last.sendTime)
                } else {
                    try self.chatDAO.updateLastMessage(chatId, ownerId: ownerId, content: "", sendTime: 0)
                }
                self.globalStateManager.notifyRefreshChats()

                return ()
            }
            .eraseToAnyPublisher()
    }
}

