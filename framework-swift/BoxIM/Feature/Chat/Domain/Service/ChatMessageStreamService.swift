import Foundation

/// 消息流决策：抽离 observeMessages 内“判断逻辑”和内部游标状态
final class ChatMessageStreamService {
    struct Decision {
        let hasNewMessages: Bool
        let newMessageCount: Int
        let shouldResetUnread: Bool
        let shouldResetAtFlag: Bool
        let shouldReportReadToServer: Bool
        let displayLimitDelta: Int
    }

    private var lastClearedAtMessageId: Int64 = -1
    private var lastClearedUnreadMessageId: Int64 = -1

    func decide(
        previousMessages: [MessageEntity],
        newMessages: [MessageEntity],
        isGroupChat: Bool,
        isInBottom: Bool,
        currentUserId: Int64,
        currentChatUnreadCount: Int
    ) -> Decision {
        let previousCount = previousMessages.count
        let hasNew = newMessages.count > previousCount ||
            (newMessages.last?.id ?? 0) > (previousMessages.last?.id ?? 0)
        let delta = max(0, newMessages.count - previousCount)

        var shouldResetUnread = false
        var shouldReportReadToServer = false
        var shouldResetAtFlag = false

        if hasNew, delta > 0 {
            let suffix = newMessages.suffix(delta)

            // 未读清理：仅处理“对方发来的新消息”
            if let hit = suffix.last(where: { !$0.selfSend }),
               hit.id > lastClearedUnreadMessageId {
                lastClearedUnreadMessageId = hit.id
                shouldResetUnread = true
                // 如果旧 chat.unreadCount > 0，则需要上报已读
                shouldReportReadToServer = currentChatUnreadCount > 0
            }

            // @我/@全体：群聊内收到后立即清理 @ 标记
            if isGroupChat,
               let hit = suffix.last(where: { isAtMeOrAll($0, currentUserId: currentUserId) }),
               hit.id > lastClearedAtMessageId {
                lastClearedAtMessageId = hit.id
                shouldResetAtFlag = true
            }
        }

        let displayLimitDelta = (hasNew && isInBottom && delta > 0) ? delta : 0

        return Decision(
            hasNewMessages: hasNew,
            newMessageCount: delta,
            shouldResetUnread: shouldResetUnread,
            shouldResetAtFlag: shouldResetAtFlag,
            shouldReportReadToServer: shouldReportReadToServer,
            displayLimitDelta: displayLimitDelta
        )
    }

    private func isAtMeOrAll(_ message: MessageEntity, currentUserId: Int64) -> Bool {
        guard let raw = message.atUserIds, !raw.isEmpty else { return false }
        let trimmed = raw.trimmingCharacters(in: CharacterSet(charactersIn: "[] \n\t\r"))
        if trimmed.isEmpty { return false }
        let ids = trimmed
            .split(separator: ",")
            .compactMap { Int64($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
        return ids.contains(currentUserId) || ids.contains(-1)
    }
}

