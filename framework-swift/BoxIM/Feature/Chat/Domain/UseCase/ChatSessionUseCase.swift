import Foundation
import Combine

/// 会话加载/已读/好友关系检查：从 ViewModel 抽离
final class ChatSessionUseCase {
    struct ChatLoadResult {
        let chat: ChatEntity?
        let isQuitGroup: Bool?
    }

    private let chatRepository: ChatRepository

    init(chatRepository: ChatRepository) {
        self.chatRepository = chatRepository
    }

    func loadChat(chatId: String) -> ChatLoadResult {
        do {
            let chat = try chatRepository.getChatById(chatId)
            return ChatLoadResult(chat: chat, isQuitGroup: nil)
        } catch {
            return ChatLoadResult(chat: nil, isQuitGroup: nil)
        }
    }

    /// 若本地会话不存在，尝试从群/好友信息创建会话
    func ensureChatExistsIfNeeded(chatId: String) -> ChatLoadResult {
        do {
            if let chat = try chatRepository.getChatById(chatId) {
                return ChatLoadResult(chat: chat, isQuitGroup: nil)
            }

            let parts = chatId.split(separator: "_")
            guard parts.count == 2, let targetId = Int64(parts[1]) else {
                return ChatLoadResult(chat: nil, isQuitGroup: nil)
            }
            let chatType = String(parts[0])

            if chatType == ChatEntity.TYPE_GROUP {
                if let groupRepository = AppContainer.shared.resolve(GroupRepository.self),
                   let group = try groupRepository.getGroupById(targetId) {
                    chatRepository.openChat(
                        type: "GROUP",
                        targetId: group.id,
                        showName: group.name,
                        headImage: group.headImageThumb ?? group.headImage ?? ""
                    )
                    let newChat = try chatRepository.getChatById(chatId)
                    return ChatLoadResult(chat: newChat, isQuitGroup: group.quit)
                }
            } else if chatType == ChatEntity.TYPE_PRIVATE {
                if let friendRepository = AppContainer.shared.resolve(FriendRepository.self),
                   let friend = try? friendRepository.getFriendById(targetId) {
                    chatRepository.openChat(
                        type: "PRIVATE",
                        targetId: friend.id,
                        showName: friend.showName,
                        headImage: friend.headImage ?? ""
                    )
                    let newChat = try chatRepository.getChatById(chatId)
                    return ChatLoadResult(chat: newChat, isQuitGroup: nil)
                }
            }

            return ChatLoadResult(chat: nil, isQuitGroup: nil)
        } catch {
            return ChatLoadResult(chat: nil, isQuitGroup: nil)
        }
    }

    func loadInitialMessages(chatId: String) throws -> [MessageEntity] {
        return try chatRepository.getMessages(chatId: chatId)
    }

    func checkFriendStatus(chat: ChatEntity?) -> Bool {
        guard let chat, chat.type == ChatEntity.TYPE_PRIVATE else { return true }
        if let friendRepository = AppContainer.shared.resolve(FriendRepository.self) {
            return friendRepository.isFriend(chat.targetId)
        }
        return true
    }

    /// 标记已读：按 chatId 解析类型，调用对应 API，并
    func markAsReadIfNeeded(chatId: String, unreadCount: Int, atMe: Bool, atAll: Bool) -> AnyPublisher<Void, Error>? {
        guard unreadCount > 0 || atMe || atAll else { return nil }

        let parts = chatId.split(separator: "_")
        guard parts.count == 2, let targetId = Int64(parts[1]) else { return nil }
        let chatType = String(parts[0])

        let api: BoxIMAPI = chatType == ChatEntity.TYPE_PRIVATE
            ? .markPrivateRead(friendId: targetId)
            : .markGroupRead(groupId: targetId)

        // 仅当存在未读时才调用 API；@ 标记仅靠 resetUnreadCount 清理
        if unreadCount > 0 {
            return NetworkService.shared
                .requestPublisher(api)
                .map { (_: EmptyResponse) in () }
                .eraseToAnyPublisher()
        }
        return Just(())
            .setFailureType(to: Error.self)
            .eraseToAnyPublisher()
    }

    func resetUnreadCount(chatId: String) throws {
        try chatRepository.resetUnreadCount(chatId)
    }
}

