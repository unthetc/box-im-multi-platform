// Feature/Chat/Data/Repository/ChatRepository.swift

import Foundation
import Combine

/// 聊天 Repository
final class ChatRepository {
    let chatDAO: ChatDAO
    let messageDAO: MessageDAO
    let messageCacheManager: MessageCacheManager
    private let tokenManager: TokenManager
    private let messageDispatcher: MessageDispatcher
    let globalStateManager: GlobalStateManager
    let networkService: NetworkService
    
    private var cancellables = Set<AnyCancellable>()
    private var lastTimeTipMap: [String: Int64] = [:]
    private let timeTipIntervalMs: Int64 = 10 * 60 * 1000 // 10 分钟


    
    init(
        chatDAO: ChatDAO,
        messageDAO: MessageDAO,
        messageCacheManager: MessageCacheManager,
        tokenManager: TokenManager,
        messageDispatcher: MessageDispatcher,
        globalStateManager: GlobalStateManager,
        networkService: NetworkService
    ) {
        self.chatDAO = chatDAO
        self.messageDAO = messageDAO
        self.messageCacheManager = messageCacheManager
        self.tokenManager = tokenManager
        self.messageDispatcher = messageDispatcher
        self.globalStateManager = globalStateManager
        self.networkService = networkService
        
        setupMessageHandling()
        setupGlobalStateListener()
    }
    
    // - Owner ID
    
    var ownerId: Int64 {
        return tokenManager.userId ?? 0
    }
    
    // - Observe Chats
    
    /// 监听会话列表
    /// 使用事件驱动机制，移除 Timer.publish 轮询
    func observeChats() -> AnyPublisher<[ChatEntity], Never> {
        let tokenManager = self.tokenManager
        let dao = self.chatDAO
        
        // 获取当前 ownerId
        func getCurrentOwnerId() -> Int64 {
            return tokenManager.userId ?? 0
        }
        
        #if DEBUG
        print("[ChatRepository] observeChats() - ownerId: \(getCurrentOwnerId())")
        #endif
        
        // 初始加载
        let initialChats: [ChatEntity]
        do {
            initialChats = try dao.getAllChats(ownerId: getCurrentOwnerId())
            #if DEBUG
            print("[ChatRepository] 初始加载会话列表: \(initialChats.count) 条")
// for chat in initialChats.prefix {
// print, headImage='\'")
// }
            #endif
        } catch {
            #if DEBUG
            print("[ChatRepository] 初始加载会话列表失败: \(error)")
            #endif
            initialChats = []
        }
        
        // 使用 Merge 合并初始数据和刷新事件触发的数据
        let initialPublisher = Just(initialChats).eraseToAnyPublisher()
        
        let refreshPublisher = globalStateManager.refreshChatsEvent
            .map { [weak dao] _ -> [ChatEntity] in
                guard let dao = dao else { return [] }
                // 每次刷新时动态获取 ownerId
                let ownerId = getCurrentOwnerId()
                do {
                    let chats = try dao.getAllChats(ownerId: ownerId)
                    #if DEBUG
                    print("[ChatRepository] 刷新事件触发，ownerId=\(ownerId)，重新加载会话列表: \(chats.count) 条")
                    #endif
                    return chats
                } catch {
                    #if DEBUG
                    print("[ChatRepository] 刷新加载会话列表失败: \(error)")
                    #endif
                    return []
                }
            }
            .eraseToAnyPublisher()
        
        // 移除 removeDuplicates，确保每次刷新事件都能更新 UI
        // 会话数据需要实时更新
        return Publishers.Merge(initialPublisher, refreshPublisher)
            .eraseToAnyPublisher()
    }
    
    // - Open Chat
    
    /// 打开/创建会话
    /// 如果会话不存在，则创建新会话
    func openChat(type: String, targetId: Int64, showName: String, headImage: String, isDnd: Bool = false, isTop: Bool = false) {
        let currentOwnerId = ownerId
        guard currentOwnerId > 0 else { return }
        
        let chatType: String
        switch type {
        case "GROUP": chatType = ChatEntity.TYPE_GROUP
        case "PRIVATE": chatType = ChatEntity.TYPE_PRIVATE
        case "SYSTEM": chatType = ChatEntity.TYPE_SYSTEM
        default: chatType = ChatEntity.TYPE_PRIVATE
        }
        
        let chatId = ChatEntity.createChatId(chatType, targetId)
        
        // 检查会话是否已存在
        do {
            if let existing = try chatDAO.getChatById(chatId, ownerId: currentOwnerId) {
                #if DEBUG
                print("[ChatRepository] openChat: 会话已存在: chatId=\(chatId)")
                #endif
                return
            }
            
            // 创建新会话
            let entity = ChatEntity()
            entity.id = chatId
            entity.ownerId = currentOwnerId
            entity.type = chatType
            entity.targetId = targetId
            entity.showName = showName
            entity.headImage = headImage
            entity.lastContent = ""
            entity.lastSendTime = Int64(Date().timeIntervalSince1970 * 1000)
            entity.unreadCount = 0
            entity.isDnd = isDnd
            entity.isTop = isTop
            
            try chatDAO.insertChat(entity)
            #if DEBUG
            print("[ChatRepository] openChat: 创建新会话: chatId=\(chatId), showName=\(showName)")
            #endif
        } catch {
            #if DEBUG
            print("[ChatRepository] openChat error: \(error)")
            #endif
        }
    }
    
    // - Delete Chat
    
    /// 删除会话
    /// 避免重新添加好友后消息 ID 冲突
    func deleteChat(_ chatId: String) throws {
        // 先清空消息和缓存，再删除会话
        try messageCacheManager.clearChat(chatId: chatId, ownerId: ownerId)
        try chatDAO.deleteChat(chatId, ownerId: ownerId)
    }
    
    func getMaxPrivateMessageId() throws -> Int64 {
        return try messageDAO.getMaxPrivateMessageId(ownerId: ownerId) ?? 0
    }
    
    func getMaxGroupMessageId() throws -> Int64 {
        return try messageDAO.getMaxGroupMessageId(ownerId: ownerId) ?? 0
    }
    
    /// 获取会话
    func getChatById(_ chatId: String) throws -> ChatEntity? {
        return try chatDAO.getChatById(chatId, ownerId: ownerId)
    }
    
    /// 获取所有会话
    func getAllChats() throws -> [ChatEntity] {
        return try chatDAO.getAllChats(ownerId: ownerId)
    }
    
    func getTotalUnreadCount() throws -> Int {
        return try chatDAO.getTotalUnreadCount(ownerId: ownerId)
    }
    
    /// 重置未读数
    func resetUnreadCount(_ chatId: String) throws {
        try chatDAO.resetUnreadCount(chatId, ownerId: ownerId)
        // 刷新未读消息计数
        refreshTotalUnreadCount()
        // 触发会话列表刷新，确保未读气泡消失
        globalStateManager.notifyRefreshChats()
    }
    
    /// 设置会话置顶
    func setTopChat(_ chatId: String, isTop: Bool) throws {
        try chatDAO.setTop(chatId, ownerId: ownerId, isTop: isTop)
    }
    
    /// 设置会话免打扰
    func setDndChat(_ chatId: String, isDnd: Bool) throws {
        try chatDAO.setDnd(chatId, ownerId: ownerId, isDnd: isDnd)
    }
    
    /// 标记私聊已读
    func markPrivateRead(friendId: Int64) {
        var cancellables = Set<AnyCancellable>()
        networkService.requestPublisher(BoxIMAPI.markPrivateRead(friendId: friendId))
            .sink(
                receiveCompletion: { _ in },
                receiveValue: { (_: EmptyResponse) in }
            )
            .store(in: &cancellables)
    }
    
    /// 标记群聊已读
    func markGroupRead(groupId: Int64) {
        var cancellables = Set<AnyCancellable>()
        networkService.requestPublisher(BoxIMAPI.markGroupRead(groupId: groupId))
            .sink(
                receiveCompletion: { _ in },
                receiveValue: { (_: EmptyResponse) in }
            )
            .store(in: &cancellables)
    }
    
    /// 获取消息列表
    /// MessageCacheManager.getMessages
    func getMessages(chatId: String, limit: Int = 50, beforeId: Int64? = nil) throws -> [MessageEntity] {
        let list: [MessageEntity]
        if let beforeId = beforeId {
            list = try messageCacheManager.loadMoreMessages(chatId: chatId, ownerId: ownerId, beforeId: beforeId)
        } else {
            list = try messageCacheManager.getMessages(chatId: chatId, ownerId: ownerId)
        }
        return injectTimeTips(list, chatId: chatId)
    }
    
    /// 监听会话消息
    /// MessageCacheManager.observeMessages
    func observeMessages(chatId: String) -> AnyPublisher<[MessageEntity], Never> {
        return messageCacheManager.observeMessages(chatId: chatId, ownerId: ownerId)
            .map { [weak self] list in
                guard let self = self else { return list }
                return self.injectTimeTips(list, chatId: chatId)
            }
            .eraseToAnyPublisher()
    }
    
    /// 删除消息
    func deleteMessage(_ messageId: Int64) throws {
        try messageDAO.deleteMessage(messageId, ownerId: ownerId)
    }
    
    /// 删除消息并更新会话最后一条展示；刷新会话列表
    func deleteMessageAndRefreshChat(chatId: String, messageId: Int64) throws {
        try messageCacheManager.deleteMessage(chatId: chatId, ownerId: ownerId, messageId: messageId)
        let latest = try messageDAO.getMessages(chatId: chatId, ownerId: ownerId, limit: 1)
        if let last = latest.first {
            let content = formatLastContent(last.type, last.content)
            try chatDAO.updateLastMessage(chatId, ownerId: ownerId, content: content, sendTime: last.sendTime)
        } else {
            try chatDAO.updateLastMessage(chatId, ownerId: ownerId, content: "", sendTime: 0)
        }
        globalStateManager.notifyRefreshChats()
    }
    
    /// 删除会话的所有消息
    func deleteAllMessages(chatId: String) throws {
        // 清空缓存
        try messageCacheManager.clearChat(chatId: chatId, ownerId: ownerId)
        // 清空数据库
        try messageDAO.deleteMessagesByChatId(chatId, ownerId: ownerId)
        
        #if DEBUG
        print("[ChatRepository] 已清空会话消息: chatId=\(chatId)")
        #endif
    }

    /// 定时清理到期：清空当前用户所有“本地消息记录”
    func clearAllMessagesAndChatsForCurrentUser() throws {
        let uid = ownerId
        guard uid > 0 else { return }

        // 1) 清空内存热缓存
        try messageCacheManager.clearAllByOwner(ownerId: uid)
        // 2) 清空数据库消息与会话
        try messageDAO.clearAllByOwner(uid)
        try chatDAO.clearAllByOwner(uid)

        // 3) 刷新 UI
        globalStateManager.notifyRefreshChats()
    }
    
    // - Send Message
    
    /// 发送消息
    func sendMessage(
        chatId: String,
        type: Int,
        content: String,
        atUserIds: [Int64]? = nil,
        quoteMessageId: Int64? = nil,
        receipt: Bool = false
    ) -> AnyPublisher<MessageEntity, Error> {
        // 1. 生成临时 ID，立即插入本地
        let tmpId = UUID().uuidString
        let currentUserId = ownerId
        
        // 解析 chatId 获取类型和目标 ID
        let parts = chatId.split(separator: "_")
        guard parts.count == 2,
              let targetId = Int64(parts[1]) else {
            return Fail(error: NSError(domain: "ChatRepository", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid chatId"]))
                .eraseToAnyPublisher()
        }
        
        let chatType = String(parts[0])
        let sendTime = Int64(Date().timeIntervalSince1970 * 1000)

        // 创建临时消息实体
        let tmpMessage = MessageEntity()
        // 临时消息：注意 MessageEntity.id 是主键，不能固定为 0，否则多条 sending 消息会互相覆盖
        var pendingId = sendTime
        while (try? messageDAO.getMessageById(pendingId, ownerId: ownerId)) != nil {
            pendingId += 1
        }
        tmpMessage.id = pendingId
        tmpMessage.ownerId = ownerId
        tmpMessage.chatId = chatId
        tmpMessage.tmpId = tmpId
        tmpMessage.sendId = currentUserId
        tmpMessage.type = type
        tmpMessage.content = content
        tmpMessage.sendTime = sendTime
        tmpMessage.status = MessageStatus.sending.rawValue
        tmpMessage.selfSend = true
        tmpMessage.receipt = receipt
        tmpMessage.readedCount = 0 // 显式初始化已读人数为 0


        tmpMessage.receiptOk = false // 显式初始化全部已读状态为 false


        tmpMessage.quoteMessageId = quoteMessageId
        
        if let atUserIds = atUserIds {
            tmpMessage.atUserIds = atUserIds.map { String($0) }.joined(separator: ",")
        }
        
        if chatType == ChatEntity.TYPE_PRIVATE {
            tmpMessage.recvId = targetId
        } else {
            tmpMessage.groupId = targetId
        }
        
        // 立即插入数据库和缓存
        do {
            try messageCacheManager.addMessage(tmpMessage)
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
        
        // 2. 调用 API 发送
        let request = MessageRequest(
            recvId: chatType == ChatEntity.TYPE_PRIVATE ? targetId : nil,
            groupId: chatType == ChatEntity.TYPE_GROUP ? targetId : nil,
            content: content,
            type: type,
            atUserIds: atUserIds,
            quoteMessageId: quoteMessageId,
            receipt: receipt
        )
        
        let api: BoxIMAPI = chatType == ChatEntity.TYPE_PRIVATE ?
            .sendPrivateMessage(request) : .sendGroupMessage(request)
        
        return networkService.requestPublisher(api)
            .tryMap { [weak self] (response: SendMessageResponse) -> MessageEntity in
                guard let self = self else {
                    throw NSError(domain: "ChatRepository", code: -1)
                }

                // 3. 更新本地消息
                // 使用临时 ID 更新为真实 ID
                var quoteMessageJson: String? = nil
                if let quoteMessage = response.quoteMessage {
                    if let jsonData = try? JSONEncoder().encode(quoteMessage) {
                        quoteMessageJson = String(data: jsonData, encoding: .utf8)
                    }
                }
                
                // 如果API返回的状态是pending，至少更新为delivered，表示消息已发送到服务器
                // 最终已读状态需要通过WebSocket的RECEIPT消息更新
                let finalStatus = response.status > 0 ? response.status : MessageStatus.delivered.rawValue
                
                // 传入服务器的 sendTime，确保数据库和缓存时间一致
                try self.messageDAO.updateMessageByTmpId(
                    tmpId,
                    ownerId: self.ownerId,
                    realId: response.id,
                    status: finalStatus,
                    quoteMessageJson: quoteMessageJson,
                    sendTime: response.sendTime
                )

                // 获取更新后的消息
                guard let updatedMessage = try self.messageDAO.getMessageById(response.id, ownerId: self.ownerId) else {
                    throw NSError(domain: "ChatRepository", code: -1, userInfo: [NSLocalizedDescriptionKey: "Message not found after update"])
                }
                
                // 更新缓存中的消息
                try self.messageCacheManager.updateMessageByTmpId(chatId: chatId, ownerId: self.ownerId, tmpId: tmpId, newMessage: updatedMessage)

                // 更新会话最后消息
                let lastContent = self.formatLastContent(type, response.content ?? content)
                try self.chatDAO.updateLastMessage(chatId, ownerId: self.ownerId, content: lastContent, sendTime: response.sendTime)
                self.globalStateManager.notifyRefreshChats()

                return updatedMessage
            }
            .catch { [weak self] error -> AnyPublisher<MessageEntity, Error> in
                // 4. 更新本地消息
                guard let self = self else {
                    return Fail(error: error).eraseToAnyPublisher()
                }
                
                // 直接 updateMessage 可能更新不到数据库
                // 统一改为通过 tmpId 更新，确保失败态一定落库与刷新 UI
                self.setLocalMessageFailed(chatId: chatId, tmpId: tmpId)
                
                return Fail(error: error).eraseToAnyPublisher()
            }
            .eraseToAnyPublisher()
    }
    
    /// 重发消息
    func resendMessage(chatId: String, tmpId: String) -> AnyPublisher<MessageEntity, Error> {
        let ownerId = self.ownerId
        guard ownerId > 0 else {
            return Fail(error: NSError(domain: "ChatRepository", code: -1, userInfo: [NSLocalizedDescriptionKey: "用户未登录"])).eraseToAnyPublisher()
        }
        let entity: MessageEntity
        do {
            guard let e = try messageDAO.getMessageByTmpId(tmpId, ownerId: ownerId) else {
                return Fail(error: NSError(domain: "ChatRepository", code: -1, userInfo: [NSLocalizedDescriptionKey: "消息不存在"])).eraseToAnyPublisher()
            }
            entity = e
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
        do {
            try messageCacheManager.deleteMessageByTmpId(chatId: chatId, ownerId: ownerId, tmpId: tmpId)
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
        let newTmpId = UUID().uuidString
        let newId = Int64(Date().timeIntervalSince1970 * 1000)
        let newEntity = MessageEntity()
        newEntity.id = newId
        newEntity.ownerId = ownerId
        newEntity.chatId = entity.chatId
        newEntity.tmpId = newTmpId
        newEntity.sendId = entity.sendId
        newEntity.recvId = entity.recvId
        newEntity.groupId = entity.groupId
        newEntity.type = entity.type
        newEntity.content = entity.content
        newEntity.sendTime = newId
        newEntity.status = MessageStatus.sending.rawValue
        newEntity.selfSend = true
        newEntity.receipt = entity.receipt
        newEntity.readedCount = entity.readedCount
        newEntity.atUserIds = entity.atUserIds
        newEntity.quoteMessageId = entity.quoteMessageId
        newEntity.quoteMessageJson = entity.quoteMessageJson
        newEntity.isDeleted = false
        newEntity.localPath = entity.localPath
        do {
            try messageCacheManager.addMessage(newEntity)
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
        let content = newEntity.content
        let type = newEntity.type
        let atUserIds: [Int64]? = entity.atUserIds?.split(separator: ",").compactMap { Int64($0.trimmingCharacters(in: .whitespaces)) }
        let request = MessageRequest(
            recvId: entity.recvId,
            groupId: entity.groupId,
            content: content,
            type: type,
            atUserIds: atUserIds?.isEmpty == false ? atUserIds : nil,
            quoteMessageId: entity.quoteMessageId,
            receipt: entity.receipt
        )
        let api: BoxIMAPI = entity.groupId != nil ?
            .sendGroupMessage(request) : .sendPrivateMessage(request)
        return networkService.requestPublisher(api)
            .tryMap { [weak self] (response: SendMessageResponse) -> MessageEntity in
                guard let self = self else { throw NSError(domain: "ChatRepository", code: -1) }
                var quoteMessageJson: String? = nil
                if let quoteMessage = response.quoteMessage, let jsonData = try? JSONEncoder().encode(quoteMessage) {
                    quoteMessageJson = String(data: jsonData, encoding: .utf8)
                }
                let finalStatus = response.status > 0 ? response.status : MessageStatus.delivered.rawValue
                try self.messageDAO.updateMessageByTmpId(newTmpId, ownerId: self.ownerId, realId: response.id, status: finalStatus, quoteMessageJson: quoteMessageJson, sendTime: response.sendTime)
                guard let updatedMessage = try self.messageDAO.getMessageById(response.id, ownerId: self.ownerId) else {
                    throw NSError(domain: "ChatRepository", code: -1, userInfo: [NSLocalizedDescriptionKey: "Message not found after update"])
                }
                try self.messageCacheManager.updateMessageByTmpId(chatId: chatId, ownerId: self.ownerId, tmpId: newTmpId, newMessage: updatedMessage)
                let lastContent = self.formatLastContent(type, response.content ?? content)
                try self.chatDAO.updateLastMessage(chatId, ownerId: self.ownerId, content: lastContent, sendTime: response.sendTime)
                return updatedMessage
            }
            .catch { [weak self] error -> AnyPublisher<MessageEntity, Error> in
                guard let self = self else { return Fail(error: error).eraseToAnyPublisher() }
                newEntity.status = MessageStatus.failed.rawValue
                try? self.messageDAO.updateMessage(newEntity)
                try? self.messageCacheManager.updateMessage(newEntity)
                return Fail(error: error).eraseToAnyPublisher()
            }
            .eraseToAnyPublisher()
    }
    
    // - Pending Media Message 
    
    /// 插入一条发送中的媒体消息，立即展示，上传完成后调用 sendMessageAfterUpload
    /// - Returns: tmpId，用于后续更新内容与发送
    func insertPendingMessage(
        chatId: String,
        type: Int,
        placeholderContent: String,
        localPath: String? = nil,
        quoteMessageId: Int64? = nil,
        atUserIds: [Int64]? = nil
    ) throws -> String {
        let tmpId = UUID().uuidString
        let currentUserId = ownerId
        let parts = chatId.split(separator: "_")
        guard parts.count == 2, let targetId = Int64(parts[1]) else {
            throw NSError(domain: "ChatRepository", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid chatId"])
        }
        let chatType = String(parts[0])
        let sendTime = Int64(Date().timeIntervalSince1970 * 1000)
        let pendingId = sendTime
        let tmpMessage = MessageEntity()
        tmpMessage.id = pendingId
        tmpMessage.ownerId = ownerId
        tmpMessage.chatId = chatId
        tmpMessage.tmpId = tmpId
        tmpMessage.sendId = currentUserId
        tmpMessage.type = type
        tmpMessage.content = placeholderContent
        tmpMessage.sendTime = sendTime
        tmpMessage.status = MessageStatus.sending.rawValue
        tmpMessage.selfSend = true
        tmpMessage.receipt = false
        tmpMessage.readedCount = 0
        tmpMessage.receiptOk = false
        tmpMessage.quoteMessageId = quoteMessageId
        tmpMessage.localPath = localPath
        if let atUserIds = atUserIds {
            tmpMessage.atUserIds = atUserIds.map { String($0) }.joined(separator: ",")
        }
        if chatType == ChatEntity.TYPE_PRIVATE {
            tmpMessage.recvId = targetId
        } else {
            tmpMessage.groupId = targetId
        }
        try messageCacheManager.addMessage(tmpMessage)
        return tmpId
    }
    
    /// 媒体上传完成后，更新内容并调用发送 API；成功/失败会更新该条消息状态
    func sendMessageAfterUpload(chatId: String, tmpId: String, newContent: String) -> AnyPublisher<MessageEntity, Error> {
        let ownerId = self.ownerId
        guard ownerId > 0 else {
            return Fail(error: NSError(domain: "ChatRepository", code: -1, userInfo: [NSLocalizedDescriptionKey: "用户未登录"])).eraseToAnyPublisher()
        }
        let entity: MessageEntity
        do {
            guard let e = try messageDAO.getMessageByTmpId(tmpId, ownerId: ownerId) else {
                return Fail(error: NSError(domain: "ChatRepository", code: -1, userInfo: [NSLocalizedDescriptionKey: "临时消息不存在"])).eraseToAnyPublisher()
            }
            entity = e
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
        do {
            try messageDAO.updateContentByTmpId(tmpId, ownerId: ownerId, content: newContent)
            try messageCacheManager.updateContentByTmpId(chatId: chatId, ownerId: ownerId, tmpId: tmpId, newContent: newContent)
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
        let request = MessageRequest(
            recvId: entity.recvId,
            groupId: entity.groupId,
            content: newContent,
            type: entity.type,
            atUserIds: entity.atUserIds?.split(separator: ",").compactMap { Int64($0.trimmingCharacters(in: .whitespaces)) },
            quoteMessageId: entity.quoteMessageId,
            receipt: entity.receipt
        )
        let api: BoxIMAPI = entity.groupId != nil ? .sendGroupMessage(request) : .sendPrivateMessage(request)
        return networkService.requestPublisher(api)
            .tryMap { [weak self] (response: SendMessageResponse) -> MessageEntity in
                guard let self = self else { throw NSError(domain: "ChatRepository", code: -1) }
                var quoteMessageJson: String? = nil
                if let quoteMessage = response.quoteMessage, let jsonData = try? JSONEncoder().encode(quoteMessage) {
                    quoteMessageJson = String(data: jsonData, encoding: .utf8)
                }
                let finalStatus = response.status > 0 ? response.status : MessageStatus.delivered.rawValue
                try self.messageDAO.updateMessageByTmpId(tmpId, ownerId: self.ownerId, realId: response.id, status: finalStatus, quoteMessageJson: quoteMessageJson, sendTime: response.sendTime)
                guard let updatedMessage = try self.messageDAO.getMessageById(response.id, ownerId: self.ownerId) else {
                    throw NSError(domain: "ChatRepository", code: -1, userInfo: [NSLocalizedDescriptionKey: "Message not found after update"])
                }
                try self.messageCacheManager.updateMessageByTmpId(chatId: chatId, ownerId: self.ownerId, tmpId: tmpId, newMessage: updatedMessage)
                let lastContent = self.formatLastContent(entity.type, response.content ?? newContent)
                try self.chatDAO.updateLastMessage(chatId, ownerId: self.ownerId, content: lastContent, sendTime: response.sendTime)
                self.globalStateManager.notifyRefreshChats()
                return updatedMessage
            }
            .catch { [weak self] error -> AnyPublisher<MessageEntity, Error> in
                guard let self = self else { return Fail(error: error).eraseToAnyPublisher() }
                // 通过 tmpId 确保消息失败态落库
                self.setLocalMessageFailed(chatId: chatId, tmpId: tmpId)
                return Fail(error: error).eraseToAnyPublisher()
            }
            .eraseToAnyPublisher()
    }
    
    /// 上传失败时，将临时消息标记为发送失败
    func setLocalMessageFailed(chatId: String, tmpId: String) {
        guard let entity = try? messageDAO.getMessageByTmpId(tmpId, ownerId: ownerId) else { return }
        var failed = entity
        failed.status = MessageStatus.failed.rawValue
        try? messageDAO.updateMessage(failed)
        try? messageCacheManager.updateMessage(failed)
    }
    
    /// 为临时消息写入本地路径
    func updateMessageLocalPathByTmpId(tmpId: String, localPath: String) throws {
        let o = ownerId
        guard o > 0 else { return }
        guard var entity = try messageDAO.getMessageByTmpId(tmpId, ownerId: o) else { return }
        entity.localPath = localPath
        try messageCacheManager.updateMessage(entity)
    }
    
    // - Process Offline Messages
    
    /// 批量处理离线消息
    /// 批量插入数据库，按 chatId 分组统计未读数
    func processOfflineMessages(_ messages: [WsMessageData], isGroup: Bool) throws {
        let ownerId = self.ownerId
        var messageEntities: [MessageEntity] = []
        var chatUpdates: [String: (lastMessage: MessageEntity, unreadCount: Int)] = [:]
        var recallEvents: [(chatId: String, msg: WsMessageData)] = []
        
        for msgResponse in messages {
            let chatId: String
            let targetId: Int64
            
            let responseSenderId = msgResponse.sendId ?? 0
            
            if isGroup {
                guard let groupId = msgResponse.groupId else { continue }
                chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, groupId)
                targetId = groupId
            } else {
                targetId = responseSenderId == ownerId ? (msgResponse.recvId ?? 0) : responseSenderId
                guard targetId > 0 else { continue }
                chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, targetId)
            }
            
            // 离线撤回事件不作为"消息行"入库，单独收集后处理
            if msgResponse.type == MessageType.recall.rawValue {
                recallEvents.append((chatId: chatId, msg: msgResponse))
                continue
            }
            
            let selfSend = responseSenderId == ownerId
            
            let entity = createMessageEntity(from: msgResponse, chatId: chatId, isSelfSend: selfSend)
            messageEntities.append(entity)
            
            let current = chatUpdates[chatId]
            let newUnread = selfSend ? 0 : 1
            
            if let existing = current {
                if entity.sendTime > existing.lastMessage.sendTime {
                    chatUpdates[chatId] = (entity, existing.unreadCount + newUnread)
                } else {
                    chatUpdates[chatId] = (existing.lastMessage, existing.unreadCount + newUnread)
                }
            } else {
                chatUpdates[chatId] = (entity, newUnread)
            }
        }
        
        // 批量插入消息到缓存和数据库
        if !messageEntities.isEmpty {
            try messageCacheManager.addMessages(messageEntities)
        }
        
        // 处理离线撤回
        for event in recallEvents {
            handleRecallMessage(event.msg, isGroup: isGroup)
        }
        
        // 批量更新会话
        for (chatId, data) in chatUpdates {
            let (lastMessage, unreadCount) = data
            let parts = chatId.split(separator: "_")
            guard parts.count == 2, let targetId = Int64(parts[1]) else { continue }
            
            try updateChatFromOffline(
                chatId: chatId,
                targetId: targetId,
                isGroup: isGroup,
                lastMessage: lastMessage,
                unreadCount: unreadCount
            )
        }
        
        // 保存最大消息 ID 到持久化存储
        if !messageEntities.isEmpty {
            let maxId = messageEntities.compactMap { $0.id > 0 ? $0.id : nil }.max() ?? 0
            if maxId > 0 {
                let userId = Int64(ownerId)
                if isGroup {
                    TokenManager.shared.saveMaxGroupMessageId(userId: userId, maxId: maxId)
                } else {
                    TokenManager.shared.saveMaxPrivateMessageId(userId: userId, maxId: maxId)
                }
            }
        }
    }
    
    /// 从离线消息更新会话
    private func updateChatFromOffline(
        chatId: String,
        targetId: Int64,
        isGroup: Bool,
        lastMessage: MessageEntity,
        unreadCount: Int
    ) throws {
        let ownerId = self.ownerId
        let existingChat = try? chatDAO.getChatById(chatId, ownerId: ownerId)
        let contentPreview = formatLastContent(lastMessage.type, lastMessage.content)
        
        // 获取最新的显示名称、头像和在线状态
        let (showName, headImage, companyName, isOnline): (String, String?, String?, Bool)
        if isGroup {
            let groupDAO = BoxImDatabase.shared.groupDAO
            if let group = try? groupDAO.getGroupById(targetId, ownerId: ownerId) {
                // 使用 showGroupName 属性
                showName = group.showGroupName
                headImage = group.headImageThumb ?? group.headImage
                companyName = nil
                isOnline = false // 群聊不显示在线状态


            } else {
                // 回退为纯 ID，避免硬编码中文
                showName = String(targetId)
                headImage = nil
                companyName = nil
                isOnline = false
            }
        } else {
            let friendDAO = BoxImDatabase.shared.friendDAO
            if let friend = try? friendDAO.getFriendById(targetId, ownerId: ownerId) {
                // 优先显示备注名，其次昵称
                showName = friend.remarkNickName?.isEmpty == false ? friend.remarkNickName! : friend.nickName
                headImage = friend.headImage
                companyName = friend.companyName
                isOnline = friend.online // 获取在线状态


            } else {
                // 回退为纯 ID，避免硬编码中文
                showName = String(targetId)
                headImage = nil
                companyName = nil
                isOnline = false
            }
        }
        
        if let chat = existingChat {
            // 更新现有会话
            chat.showName = showName
            chat.headImage = headImage ?? chat.headImage
            chat.companyName = companyName ?? chat.companyName
            chat.isOnline = isOnline // 更新在线状态


            chat.lastContent = contentPreview
            chat.lastSendTime = lastMessage.sendTime
            chat.unreadCount = chat.unreadCount + unreadCount // 累加未读数


            chat.updateTime = Int64(Date().timeIntervalSince1970 * 1000)
            
            try chatDAO.updateChat(chat)
        } else {
            // 创建新会话
            let newChat = ChatEntity()
            newChat.id = chatId
            newChat.ownerId = ownerId
            newChat.type = isGroup ? ChatEntity.TYPE_GROUP : ChatEntity.TYPE_PRIVATE
            newChat.targetId = targetId
            newChat.showName = showName
            newChat.headImage = headImage
            newChat.companyName = companyName
            newChat.isOnline = isOnline // 设置在线状态


            newChat.lastContent = contentPreview
            newChat.lastSendTime = lastMessage.sendTime
            newChat.unreadCount = unreadCount
            newChat.updateTime = Int64(Date().timeIntervalSince1970 * 1000)
            
            try chatDAO.insertChat(newChat)
        }
        
        // 刷新未读消息计数
        refreshTotalUnreadCount()
    }
    
    // - Global State Listener
    
    /// 设置全局状态监听
    private func setupGlobalStateListener() {
        // 监听刷新事件，更新未读消息计数
        globalStateManager.refreshChatsEvent
            .sink { [weak self] _ in
                self?.refreshTotalUnreadCount()
            }
            .store(in: &cancellables)
        
        // 监听会话更新，自动刷新未读消息计数
        // 当消息插入或会话更新时，触发未读数刷新
    }
    
    /// 刷新总未读消息计数
    private func refreshTotalUnreadCount() {
        do {
            let totalUnread = try getTotalUnreadCount()
            globalStateManager.updateTotalUnreadCount(totalUnread)
        } catch {
            #if DEBUG
            print("[ChatRepository] Refresh total unread count error: \(error)")
            #endif
        }
    }
    
    // - Message Handling
    
    private func setupMessageHandling() {
        // 监听私聊消息
        messageDispatcher.privateMessagePublisher
            .sink { [weak self] msgData in
                self?.handlePrivateMessage(msgData)
            }
            .store(in: &cancellables)
        
        // 监听群聊消息
        messageDispatcher.groupMessagePublisher
            .sink { [weak self] msgData in
                self?.handleGroupMessage(msgData)
            }
            .store(in: &cancellables)
        
        // 监听系统消息
        messageDispatcher.systemMessagePublisher
            .sink { [weak self] msgData in
                self?.handleSystemMessage(msgData)
            }
            .store(in: &cancellables)
        
        // 订阅建立后通知 MessageDispatcher，flush 在订阅建立前到达的 pending 消息
        messageDispatcher.setHandlerReady()
    }
    
    /// 处理系统消息
    /// cmd=5 的消息可能包含多种 type
    /// - type=11: 系统消息已读确认，不需要存储
    /// - type=50: 用户被封禁
    /// - type=53: 系统通知，需要存储和显示
    /// - type=54: 用户注销
    private func handleSystemMessage(_ msgData: WsMessageData) {
        let ownerId = self.ownerId
        guard ownerId > 0 else { return }
        
        #if DEBUG
        print("[ChatRepository] 收到系统消息: id=\(msgData.id ?? 0), type=\(msgData.type)")
        #endif
        
        // if { cb.onSystemReadedReceived; return }
        if msgData.type == MessageType.readed.rawValue {
            #if DEBUG
            print("[ChatRepository] 系统消息已读确认，重置未读数")
            #endif
            let chatId = ChatEntity.createChatId(ChatEntity.TYPE_SYSTEM, 0)
            do {
                try chatDAO.resetUnreadCount(chatId, ownerId: ownerId)
                globalStateManager.notifyRefreshChats()
            } catch {
                #if DEBUG
                print("[ChatRepository] 重置系统消息未读数失败: \(error)")
                #endif
            }
            return
        }
        
        // if
        if msgData.type == MessageType.userBanned.rawValue {
            #if DEBUG
            print("[ChatRepository] 用户被封禁: \(msgData.content ?? "")")
            #endif
            globalStateManager.notifyUserBanned(msgData.content ?? "")
            return
        }
        
        // if
        if msgData.type == MessageType.userUnreg.rawValue {
            #if DEBUG
            print("[ChatRepository] 用户已注销")
            #endif
            globalStateManager.notifyUserUnregistered()
            return
        }
        
        // cb.onSystemMessageReceived
        // 剩余的消息都当作系统通知处理
        #if DEBUG
        print("[ChatRepository] 处理系统通知: title=\(msgData.title ?? "nil"), coverUrl=\(msgData.coverUrl ?? "nil"), intro=\(msgData.intro ?? "nil")")
        #endif
        
        do {
            let chatId = ChatEntity.createChatId(ChatEntity.TYPE_SYSTEM, 0)
            
            // 获取最后内容
            let lastContent: String
            if msgData.type == MessageType.systemMessage.rawValue {
                lastContent = msgData.title ?? msgData.content ?? ""
            } else {
                lastContent = formatLastContent(msgData.type, msgData.content)
            }
            
            // 判断是否需要增加未读数
            let shouldIncrementUnread = (msgData.status ?? 0) != MessageStatus.readed.rawValue &&
                (msgData.status ?? 0) != MessageStatus.recall.rawValue &&
                msgData.type != MessageType.tipText.rawValue
            
            // 创建消息实体
            let messageEntity = createMessageEntity(from: msgData, chatId: chatId, isSelfSend: false)
            
            #if DEBUG
            print("[ChatRepository] 创建的消息实体 content=\(messageEntity.content.prefix(200))")
            #endif
            
            try messageCacheManager.addMessage(messageEntity)
            
            // 更新系统消息会话
            if let existingChat = try? chatDAO.getChatById(chatId, ownerId: ownerId) {
                existingChat.lastContent = lastContent
                existingChat.lastSendTime = msgData.sendTime ?? Int64(Date().timeIntervalSince1970 * 1000)
                if shouldIncrementUnread {
                    existingChat.unreadCount = existingChat.unreadCount + 1
                }
                existingChat.updateTime = Int64(Date().timeIntervalSince1970 * 1000)
                try chatDAO.updateChat(existingChat)
            } else {
                // 创建新的系统消息会话
                let newChat = ChatEntity()
                newChat.id = chatId
                newChat.ownerId = ownerId
                newChat.type = ChatEntity.TYPE_SYSTEM
                newChat.targetId = 0
                newChat.showName = BoxImStrings.localized("system_notification")
                newChat.headImage = nil
                newChat.lastContent = lastContent
                newChat.lastSendTime = msgData.sendTime ?? Int64(Date().timeIntervalSince1970 * 1000)
                newChat.unreadCount = shouldIncrementUnread ? 1 : 0
                newChat.updateTime = Int64(Date().timeIntervalSince1970 * 1000)
                try chatDAO.insertChat(newChat)
            }
            
            // 刷新会话列表
            globalStateManager.notifyRefreshChats()
            
            #if DEBUG
            print("[ChatRepository]  系统消息处理完成: id=\(msgData.id ?? 0), title=\(msgData.title ?? "nil")")
            #endif
        } catch {
            #if DEBUG
            print("[ChatRepository]  处理系统消息失败: \(error)")
            #endif
        }
    }
    
    func handlePrivateMessage(_ msgData: WsMessageData) {
        let currentUserId = ownerId
        let senderIdValue = msgData.sendId ?? 0 // 处理可选的 sendId


        let recvIdValue = msgData.recvId ?? 0
        let isSelfSend = senderIdValue == currentUserId
        
        #if DEBUG
        let receiveTime = Date()
        print("[ChatRepository] 📨 收到私聊消息: id=\(msgData.id ?? 0), sendId=\(senderIdValue), recvId=\(String(describing: msgData.recvId)), type=\(msgData.type), content=\(msgData.content?.prefix(20) ?? "nil")")
        #endif
        
        // targetId 代表“对方用户 id”
        // 之前用 senderId 推导 targetId 会得到 0，从而被 guard 丢弃，导致回执处理失效
        let targetId: Int64 = {
            // 回执/已读类消息：优先取“非当前用户”的那一侧 id
            if msgData.type == MessageType.receipt.rawValue || msgData.type == MessageType.readed.rawValue {
                if senderIdValue != 0, senderIdValue != currentUserId { return senderIdValue }
                if recvIdValue != 0, recvIdValue != currentUserId { return recvIdValue }
            }

            // 普通消息：沿用原逻辑
            if isSelfSend {
                return recvIdValue
            }
            return senderIdValue
        }()
        guard targetId > 0 else {
            #if DEBUG
            print("[ChatRepository]  私聊消息缺少有效会话ID，丢弃: sendId=\(senderIdValue), recvId=\(String(describing: msgData.recvId)), isSelfSend=\(isSelfSend)")
            #endif
            return
        }
        
        if MessageType.isFriend(msgData.type) {
            let msgType = msgData.type
            
            if msgType == MessageType.friendReqApply.rawValue ||
               msgType == MessageType.friendReqApprove.rawValue ||
               msgType == MessageType.friendReqReject.rawValue ||
               msgType == MessageType.friendReqRecall.rawValue ||
               msgType == MessageType.friendNew.rawValue ||
               msgType == MessageType.friendDel.rawValue {
                #if DEBUG
                print("[ChatRepository] 转发好友消息到 GlobalStateManager: type=\(msgType), sendId=\(senderIdValue)")
                #endif
                GlobalStateManager.shared.handleFriendMessage(type: msgType, content: msgData.content, sendId: senderIdValue)
                return
            }
            
            if msgType == MessageType.friendOnline.rawValue {
                let ownerId = self.ownerId
                guard ownerId > 0 else { return }
                
                do {
                    if let content = msgData.content, !content.isEmpty,
                       let data = content.data(using: .utf8),
                       let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
                        // onlineData = { userId, terminal, online }
                        let userIdValue: Int64
                        if let n = json["userId"] as? NSNumber {
                            userIdValue = n.int64Value
                        } else if let i = json["userId"] as? Int {
                            userIdValue = Int64(i)
                        } else {
                            userIdValue = targetId
                        }
                        let onlineValue: Bool
                        if let b = json["online"] as? Bool {
                            onlineValue = b
                        } else if let n = json["online"] as? NSNumber {
                            onlineValue = n.intValue != 0
                        } else {
                            onlineValue = false
                        }
                        
                        let friendDAO = BoxImDatabase.shared.friendDAO
                        try friendDAO.updateOnlineStatus(userIdValue, ownerId: ownerId, online: onlineValue)
                        
                        // 确保会话列表在线点实时变化
                        let chatDAO = BoxImDatabase.shared.chatDAO
                        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, userIdValue)
                        if let chat = try? chatDAO.getChatById(chatId, ownerId: ownerId) {
                            chat.isOnline = onlineValue
                            chat.updateTime = Int64(Date().timeIntervalSince1970 * 1000)
                            try chatDAO.updateChat(chat)
                        }
                        
                        // 好友在线状态变化需要
                        GlobalStateManager.shared.notifyRefreshFriends()
                        GlobalStateManager.shared.notifyRefreshChats()
                        
                        #if DEBUG
                        print("[ChatRepository] 好友在线状态更新: friendId=\(userIdValue), online=\(onlineValue)")
                        #endif
                    }
                } catch {
                    #if DEBUG
                    print("[ChatRepository] 处理 FRIEND_ONLINE 消息失败: \(error), content=\(msgData.content ?? "nil")")
                    #endif
                }
                return
            }
            
            // 其他好友状态消息：FRIEND_DND, FRIEND_TOP 等
            #if DEBUG
            print("[ChatRepository] 过滤好友状态消息: type=\(msgType), sendId=\(senderIdValue)")
            #endif
            return
        }
        
        // 处理特殊消息类型
        switch msgData.type {
        case MessageType.readed.rawValue:
            // 消息已读处理
            let chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, targetId)
            do {
                try chatDAO.resetUnreadCount(chatId, ownerId: ownerId)
                // 触发会话列表刷新
                globalStateManager.notifyRefreshChats()
            } catch {
                #if DEBUG
                print("[ChatRepository] Reset unread count error: \(error)")
                #endif
            }
            return
            
        case MessageType.receipt.rawValue:
            // 消息回执处理
            // 当收到回执消息时，更新自己发送的消息状态为已读
            // msgData.content 可能包含已读的消息ID，如果为空则表示整个会话已读
            // msg.sendId 是对方的ID，需要更新与对方会话中自己发送的消息
            let chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, targetId)
            do {
                // 解析 maxId
                let maxId: Int64? = nil // 暂时设为 nil，表示整个会话已读


                
                // 更新自己发送的消息状态为已读
                // 条件：自己的消息，status < RECALL，且 <= maxId
                try messageDAO.markMessagesAsRead(
                    chatId: chatId,
                    ownerId: ownerId,
                    senderId: currentUserId, // 自己的ID


                    maxId: maxId
                )
                
                // 更新缓存中的消息状态
                let messages = try messageDAO.getMessages(chatId: chatId, ownerId: ownerId, limit: 1000)
                var updatedCount = 0
                // 此处不能再用 status < recall 过滤，否则循环永远不会进入，缓存不会刷新
                for message in messages where message.selfSend {
                    if maxId == nil || message.id <= maxId! {
                        message.status = MessageStatus.readed.rawValue
                        try messageCacheManager.updateMessage(message)
                        updatedCount += 1
                    }
                }
                
                // 触发会话列表刷新，确保消息状态更新显示
                globalStateManager.notifyRefreshChats()
                
                #if DEBUG
                print("[ChatRepository]  消息回执处理完成: chatId=\(chatId), maxId=\(maxId?.description ?? "nil"), 更新了 \(updatedCount) 条消息状态为已读")
                #endif
            } catch {
                #if DEBUG
                print("[ChatRepository] Handle receipt message error: \(error)")
                #endif
            }
            return
            
        case MessageType.recall.rawValue:
            // 消息撤回处理
            handleRecallMessage(msgData, isGroup: false)
            return
            
        default:
            break
        }
        
        // RTC 已裁剪：信令直接忽略；通话记录消息仍作为普通消息保存
        if msgData.isRtcMessage {
            if msgData.type != MessageType.actRtVoice.rawValue &&
               msgData.type != MessageType.actRtVideo.rawValue {
                return
            }
        }
        
        // 创建或获取会话
        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, targetId)
        
        do {
            // 检查消息是否已存在
            // id 是可选类型，需要安全解包
            if let messageId = msgData.id, messageId > 0 {
                if let existing = try messageDAO.getMessageByIdAndChatId(messageId, chatId: chatId, ownerId: ownerId) {
                    // 消息已存在，更新消息数据
                    existing.content = msgData.content ?? existing.content
                    existing.sendTime = msgData.sendTime ?? existing.sendTime
                    existing.status = msgData.status ?? existing.status
                    existing.readedCount = msgData.readedCount ?? existing.readedCount
                    existing.receiptOk = msgData.receiptOk ?? existing.receiptOk // 更新回执全部已读状态


                    if let quoteId = msgData.quoteMessageId {
                        existing.quoteMessageId = quoteId
                    }
                    // 更新引用消息 JSON
                    if let quoteMsg = msgData.quoteMessage, existing.quoteMessageJson == nil {
                        let quoteMessage = QuoteMessage(
                            id: quoteMsg.id,
                            sendId: quoteMsg.sendId,
                            sendNickName: quoteMsg.sendNickName,
                            type: quoteMsg.type,
                            content: quoteMsg.content,
                            sendTime: quoteMsg.sendTime,
                            status: quoteMsg.status
                        )
                        if let jsonData = try? JSONEncoder().encode(quoteMessage) {
                            existing.quoteMessageJson = String(data: jsonData, encoding: .utf8)
                        }
                    } else if existing.quoteMessageJson == nil, let qid = msgData.quoteMessageId, qid != 0 {
                        existing.quoteMessageJson = buildQuoteMessageJson(quoteMessageId: qid, ownerId: ownerId)
                    }
                    try messageCacheManager.updateMessage(existing)
                    
                    // 使用统一的会话更新方法
                    try updateChatWithMessage(
                        chatId: chatId,
                        targetId: targetId,
                        isGroup: false,
                        message: existing,
                        isSelfSend: isSelfSend
                    )
                    return
                }
            }
            
            // 插入时间提示
            if let sendTime = msgData.sendTime {
                try maybeInsertTimeTip(chatId: chatId, sendTime: sendTime)
            }
            
            // 创建消息实体
            let message = createMessageEntity(from: msgData, chatId: chatId, isSelfSend: isSelfSend)

            // 插入消息到缓存和数据库
            try messageCacheManager.addMessage(message)
            
            // chatStore.insertMessage 中更新 privateMsgMaxId
            // 保存最大消息 ID 到持久化存储
            if message.id > 0 {
                TokenManager.shared.saveMaxPrivateMessageId(userId: Int64(ownerId), maxId: message.id)
            }

            // 使用统一的会话更新方法
            try updateChatWithMessage(
                chatId: chatId,
                targetId: targetId,
                isGroup: false,
                message: message,
                isSelfSend: isSelfSend
            )
            
            // 播放消息提示音
            // 条件：不是自己发的 && 是普通消息类型 && 不在加载离线消息中 && 好友未开启免打扰
            if !isSelfSend && MessageType.isNormal(msgData.type) && !globalStateManager.isLoadingOfflineMessagesValue {
                // 检查好友是否开启免打扰
                let friend = try? BoxImDatabase.shared.friendDAO.getFriendById(targetId, ownerId: ownerId)
                if friend?.isDnd != true {
                    globalStateManager.playAudioTip()
                }
            }
            
        } catch {
            #if DEBUG
            print("[ChatRepository] Handle private message error: \(error)")
            #endif
        }
    }
    
    func handleGroupMessage(_ msgData: WsMessageData) {
        
        guard let groupId = msgData.groupId, groupId > 0 else {
            print("[ChatRepository] ⚠️ drop group message: groupId is nil/0, type=\(msgData.type), sendId=\(msgData.sendId ?? 0), id=\(msgData.id ?? 0)")
            return
        }
        
        let currentUserId = ownerId
        let senderIdValue = msgData.sendId ?? 0 // 处理可选的 sendId，回执消息没有此字段


        let isSelfSend = senderIdValue == currentUserId

        // 管理员权限变更
        // 需要主动，否则聊天页的权限不会实时更新
        if msgData.type == MessageType.tipText.rawValue,
           let text = msgData.content, !text.isEmpty {
            let uidToken = ":\(currentUserId)}"
            if text.contains(uidToken)
                && (text.contains("成为本群管理员") || text.contains("被移除管理员身份")) {
                if let groupRepository = AppContainer.shared.resolve(GroupRepository.self) {
                    groupRepository.syncGroupMembers(groupId: groupId)
                        .receive(on: DispatchQueue.main)
                        .sink(
                            receiveCompletion: { _ in },
                            receiveValue: { _ in
                                GlobalStateManager.shared.notifyRefreshGroups()
                                GlobalStateManager.shared.notifyRefreshChats()
                            }
                        )
                        .store(in: &cancellables)
                } else {
                    GlobalStateManager.shared.notifyRefreshGroups()
                    GlobalStateManager.shared.notifyRefreshChats()
                }
            }
        }
        
        // RTC 已裁剪：群信令直接忽略；通话记录消息仍作为普通消息保存
        if msgData.isRtcGroupMessage {
            if msgData.type != MessageType.actRtVoice.rawValue &&
               msgData.type != MessageType.actRtVideo.rawValue {
                return
            }
        }
        
        if msgData.type == MessageType.groupTopMessage.rawValue {
            var topMessageId: Int64? = nil
            if let content = msgData.content, !content.isEmpty,
               let data = content.data(using: .utf8),
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                if let n = json["id"] as? NSNumber { topMessageId = n.int64Value }
                else if let i = json["id"] as? Int { topMessageId = Int64(i) }
            }
            GlobalStateManager.shared.notifyGroupTopMessageChanged(groupId: groupId, messageId: topMessageId)
            #if DEBUG
            print("[ChatRepository] 群置顶消息更新: groupId=\(groupId), messageId=\(String(describing: topMessageId))")
            #endif
            return
        }

        // 群禁言相关状态消息
        // 这类消息不应插入消息库，但必须更新本地群/成员状态并通知 UI 刷新
        if msgData.type == MessageType.groupAllMuted.rawValue {
            let isAllMuted = (msgData.content ?? "").trimmingCharacters(in: .whitespacesAndNewlines) == "true"
            let groupDAO = BoxImDatabase.shared.groupDAO
            if let group = try? groupDAO.getGroupById(groupId, ownerId: ownerId) {
                group.isAllMuted = isAllMuted
                try? groupDAO.updateGroup(group)
            }
            GlobalStateManager.shared.notifyRefreshGroups()
            GlobalStateManager.shared.notifyRefreshChats()
            #if DEBUG
            print("[ChatRepository] GROUP_ALL_MUTED: groupId=\(groupId), isAllMuted=\(isAllMuted)")
            #endif
            return
        }

        if msgData.type == MessageType.groupMemberMuted.rawValue {
            let muted = (msgData.content ?? "").trimmingCharacters(in: .whitespacesAndNewlines) == "true"
            let targetUserId = msgData.recvId ?? 0
            if targetUserId > 0 {
                let groupDAO = BoxImDatabase.shared.groupDAO
                if let member = try? groupDAO.getGroupMember(groupId, userId: targetUserId, ownerId: ownerId) {
                    member.isMuted = muted
                    try? groupDAO.updateGroupMember(member)
                }
            }
            GlobalStateManager.shared.notifyRefreshGroups()
            GlobalStateManager.shared.notifyRefreshChats()
            #if DEBUG
            print("[ChatRepository] GROUP_MEMBER_MUTED: groupId=\(groupId), targetUserId=\(targetUserId), muted=\(muted)")
            #endif
            return
        }
        
        // 新增群 — 刷新群列表
        if msgData.type == MessageType.groupNew.rawValue {
            if let content = msgData.content, !content.isEmpty {
                if let groupRepository = AppContainer.shared.resolve(GroupRepository.self) {
                    groupRepository.loadGroups()
                        .receive(on: DispatchQueue.main)
                        .sink(receiveCompletion: { _ in
                            GlobalStateManager.shared.notifyRefreshGroups()
                            GlobalStateManager.shared.notifyRefreshChats()
                        }, receiveValue: { _ in })
                        .store(in: &cancellables)
                } else {
                    GlobalStateManager.shared.notifyRefreshGroups()
                }
            }
            #if DEBUG
            print("[ChatRepository] GROUP_NEW: groupId=\(groupId)")
            #endif
            return
        }
        
        // 删除群 — 刷新群列表
        if msgData.type == MessageType.groupDel.rawValue {
            if let groupRepository = AppContainer.shared.resolve(GroupRepository.self) {
                try? groupRepository.deleteGroup(groupId)
            }
            GlobalStateManager.shared.notifyRefreshGroups()
            GlobalStateManager.shared.notifyRefreshChats()
            #if DEBUG
            print("[ChatRepository] GROUP_DEL: groupId=\(groupId)")
            #endif
            return
        }
        
        // 过滤其余群组状态消息
        if MessageType.isGroup(msgData.type) {
            #if DEBUG
            print("[ChatRepository] 过滤群组状态消息: type=\(msgData.type), groupId=\(groupId)")
            #endif
            return
        }
        
        // 处理特殊消息类型
        switch msgData.type {
        case MessageType.readed.rawValue:
            // 消息已读处理
            let chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, groupId)
            do {
                try chatDAO.resetUnreadCount(chatId, ownerId: ownerId)
            } catch {
                #if DEBUG
                print("[ChatRepository] Reset unread count error: \(error)")
                #endif
            }
            return
            
        case MessageType.receipt.rawValue:
            // 消息回执处理
            guard let messageId = msgData.id, messageId > 0 else {
                #if DEBUG
                print("[ChatRepository]  群聊回执消息缺少 messageId")
                #endif
                return
            }
            
            #if DEBUG
            print("[ChatRepository] 📨 收到群聊回执消息: messageId=\(messageId), readedCount=\(String(describing: msgData.readedCount)), receiptOk=\(String(describing: msgData.receiptOk))")
            #endif
            
            do {
                // 先从数据库获取消息，如果 readedCount 为 nil 则保留原值
                if let existingMessage = try messageDAO.getMessageById(messageId, ownerId: ownerId) {
                    let finalReadedCount = msgData.readedCount ?? existingMessage.readedCount
                    let finalReceiptOk = msgData.receiptOk ?? existingMessage.receiptOk
                    
                    // 更新数据库
                    try messageDAO.updateMessageReceipt(messageId, ownerId: ownerId, readedCount: finalReadedCount, receiptOk: finalReceiptOk)
                    
                    // 更新缓存中的消息
                    existingMessage.readedCount = finalReadedCount
                    existingMessage.receiptOk = finalReceiptOk
                    try messageCacheManager.updateMessage(existingMessage)
                    
                    #if DEBUG
                    print("[ChatRepository]  群聊回执更新: messageId=\(messageId), readedCount=\(finalReadedCount), receiptOk=\(finalReceiptOk)")
                    #endif
                } else {
                    #if DEBUG
                    print("[ChatRepository]  群聊回执：找不到消息 messageId=\(messageId)")
                    #endif
                }
            } catch {
                #if DEBUG
                print("[ChatRepository] Update receipt error: \(error)")
                #endif
            }
            return
            
        case MessageType.recall.rawValue:
            // 消息撤回处理
            if msgData.type == MessageType.recall.rawValue {
                handleRecallMessage(msgData, isGroup: true)
                return
            }
            return
            
        default:
            break
        }
        
        // 创建或获取会话
        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, groupId)
        
        do {
            // 检查消息是否已存在
            // id 是可选类型，需要安全解包
            if let messageId = msgData.id, messageId > 0 {
                if let existing = try messageDAO.getMessageByIdAndChatId(messageId, chatId: chatId, ownerId: ownerId) {
                    // 消息已存在，更新消息数据
                    existing.content = msgData.content ?? existing.content
                    existing.sendTime = msgData.sendTime ?? existing.sendTime
                    existing.status = msgData.status ?? existing.status
                    existing.readedCount = msgData.readedCount ?? existing.readedCount
                    existing.receiptOk = msgData.receiptOk ?? existing.receiptOk // 更新回执全部已读状态


                    try messageCacheManager.updateMessage(existing)
                    
                    // 使用统一的会话更新方法
                    // 获取发送者昵称
                    let sendNickName: String? = isSelfSend ? nil : (try? BoxImDatabase.shared.friendDAO.getFriendById(senderIdValue, ownerId: ownerId))?.remarkNickName ?? (try? BoxImDatabase.shared.friendDAO.getFriendById(senderIdValue, ownerId: ownerId))?.nickName
                    
                    try updateChatWithMessage(
                        chatId: chatId,
                        targetId: groupId,
                        isGroup: true,
                        message: existing,
                        isSelfSend: isSelfSend,
                        sendNickName: sendNickName
                    )
                    return
                }
            }
            
            // 插入时间提示
            if let sendTime = msgData.sendTime {
                try maybeInsertTimeTip(chatId: chatId, sendTime: sendTime)
            }
            
            // 创建消息实体
            let message = createMessageEntity(from: msgData, chatId: chatId, isSelfSend: isSelfSend)
            
            // 插入消息到缓存和数据库
            try messageCacheManager.addMessage(message)
            
            // chatStore.insertMessage 中更新 groupMsgMaxId
            // 保存最大消息 ID 到持久化存储
            if message.id > 0 {
                TokenManager.shared.saveMaxGroupMessageId(userId: Int64(ownerId), maxId: message.id)
            }
            
            // 使用统一的会话更新方法
            // 获取发送者昵称
            let sendNickName: String? = isSelfSend ? nil : (try? BoxImDatabase.shared.friendDAO.getFriendById(senderIdValue, ownerId: ownerId))?.remarkNickName ?? (try? BoxImDatabase.shared.friendDAO.getFriendById(senderIdValue, ownerId: ownerId))?.nickName
            
            try updateChatWithMessage(
                chatId: chatId,
                targetId: groupId,
                isGroup: true,
                message: message,
                isSelfSend: isSelfSend,
                sendNickName: sendNickName
            )
            
            
            // 条件：不是自己发的 && 是普通消息类型 && 不在加载离线消息中 && 群未开启免打扰
            if !isSelfSend && MessageType.isNormal(msgData.type) && !globalStateManager.isLoadingOfflineMessagesValue {
                // 检查群是否开启免打扰
                let group = try? BoxImDatabase.shared.groupDAO.getGroupById(groupId, ownerId: ownerId)
                if group?.isDnd != true {
                    globalStateManager.playAudioTip()
                }
            }
            
        } catch {
            #if DEBUG
            print("[ChatRepository] Handle group message error: \(error)")
            #endif
        }
    }
    
    
    /// 更新会话- updateChatWithMessage
    /// @param sendNickName 发送者昵称 - chat.sendNickName，用于群聊显示 "张三: xxx"
    private func updateChatWithMessage(
        chatId: String,
        targetId: Int64,
        isGroup: Bool,
        message: MessageEntity,
        isSelfSend: Bool,
        sendNickName: String? = nil
    ) throws {
        let ownerId = self.ownerId
        
        // 1. 获取内容预览
        let contentPreview = formatLastContent(message.type, message.content)
        
        // 2. 处理 @消息
        let atUserIds = message.atUserIds?.split(separator: ",").compactMap { Int64($0) }
        let atMe = atUserIds?.contains(ownerId) ?? false
        let atAll = atUserIds?.contains(-1) ?? false
        
        // 3. 获取最新的显示名称、头像和在线状态
        let (showName, headImage, companyName, isOnline): (String, String?, String?, Bool)
        if isGroup {
            let groupDAO = BoxImDatabase.shared.groupDAO
            if let group = try? groupDAO.getGroupById(targetId, ownerId: ownerId) {
                // 使用 showGroupName 属性
                showName = group.showGroupName
                headImage = group.headImageThumb ?? group.headImage
                companyName = nil
                isOnline = false // 群聊不显示在线状态


            } else {
                // 回退为纯 ID，避免硬编码中文
                showName = String(targetId)
                headImage = nil
                companyName = nil
                isOnline = false
            }
        } else {
            let friendDAO = BoxImDatabase.shared.friendDAO
            if let friend = try? friendDAO.getFriendById(targetId, ownerId: ownerId) {
                // 优先显示备注名，其次昵称
                showName = friend.remarkNickName?.isEmpty == false ? friend.remarkNickName! : friend.nickName
                headImage = friend.headImage
                companyName = friend.companyName
                isOnline = friend.online // 获取在线状态


            } else {
                // 回退为纯 ID，避免硬编码中文
                showName = String(targetId)
                headImage = nil
                companyName = nil
                isOnline = false
            }
        }
        
        // 4. 群聊显示发送者昵称
        let finalSendNickName: String?
        if isGroup && MessageType.isNormal(message.type) {
            finalSendNickName = sendNickName
        } else {
            finalSendNickName = nil
        }
        
        // 5. 检查会话是否存在
        let existingChat = try? chatDAO.getChatById(chatId, ownerId: ownerId)
        
        if let chat = existingChat {
            // 更新现有会话
            chat.showName = showName
            chat.headImage = headImage ?? chat.headImage
            chat.companyName = companyName ?? chat.companyName
            chat.isOnline = isOnline // 更新在线状态


            chat.lastContent = contentPreview
            chat.lastSendTime = message.sendTime
            chat.sendNickName = finalSendNickName
            chat.updateTime = Int64(Date().timeIntervalSince1970 * 1000)
            
            if !isSelfSend {
                chat.unreadCount += 1
            }
            
            chat.atMe = chat.atMe || atMe
            chat.atAll = chat.atAll || atAll
            if atMe || atAll {
                chat.lastAtMessageId = message.id
            }
            
            try chatDAO.updateChat(chat)
        } else {
            // 创建新会话
            let newChat = ChatEntity()
            newChat.id = chatId
            newChat.ownerId = ownerId
            newChat.type = isGroup ? ChatEntity.TYPE_GROUP : ChatEntity.TYPE_PRIVATE
            newChat.targetId = targetId
            newChat.showName = showName
            newChat.headImage = headImage
            newChat.companyName = companyName
            newChat.isOnline = isOnline // 设置在线状态


            newChat.lastContent = contentPreview
            newChat.lastSendTime = message.sendTime
            newChat.sendNickName = finalSendNickName
            newChat.updateTime = Int64(Date().timeIntervalSince1970 * 1000)
            newChat.unreadCount = isSelfSend ? 0 : 1
            newChat.atMe = atMe
            newChat.atAll = atAll
            newChat.lastAtMessageId = (atMe || atAll) ? message.id : -1
            
            try chatDAO.insertChat(newChat)
        }
        
        // 刷新未读消息计数
        refreshTotalUnreadCount()
        
        // 通知刷新会话列表
        globalStateManager.notifyRefreshChats()
    }
    
    /// 插入时间提示
    private func maybeInsertTimeTip(chatId: String, sendTime: Int64) throws {
        let lastTimeTip = lastTimeTipMap[chatId] ?? 0
        guard sendTime - lastTimeTip > timeTipIntervalMs else { return }
        let tip = MessageEntity()
        tip.id = -sendTime // 避免与真实消息 id 冲突


        tip.ownerId = ownerId
        tip.chatId = chatId
        tip.sendId = 0
        tip.type = MessageType.tipTime.rawValue
        tip.content = ""
        tip.sendTime = sendTime
        tip.status = 0
        tip.selfSend = false
        try messageCacheManager.addMessage(tip)
        lastTimeTipMap[chatId] = sendTime
    }
    
    private func injectTimeTips(_ list: [MessageEntity], chatId: String) -> [MessageEntity] {
        guard !list.isEmpty else { return list }
        // 这里用 做稳定排序，确保
        let sorted = list.sorted {
            if $0.sendTime != $1.sendTime { return $0.sendTime < $1.sendTime }
            return $0.id < $1.id
        }
        var result: [MessageEntity] = []
        var lastTimeTip: Int64 = 0
        for m in sorted {
            if m.type == MessageType.tipTime.rawValue || m.type == MessageType.tipText.rawValue {
                if m.type == MessageType.tipTime.rawValue { lastTimeTip = m.sendTime }
                result.append(m)
                continue
            }
            if m.type == MessageType.systemMessage.rawValue {
                result.append(m)
                continue
            }
            if m.sendTime > 0 && (m.sendTime - lastTimeTip > timeTipIntervalMs) {
                let tip = MessageEntity()
                tip.id = -m.sendTime
                tip.ownerId = ownerId
                tip.chatId = chatId
                tip.sendId = 0
                tip.type = MessageType.tipTime.rawValue
                tip.content = ""
                tip.sendTime = m.sendTime
                tip.status = 0
                tip.selfSend = false
                result.append(tip)
                lastTimeTip = m.sendTime
            }
            result.append(m)
        }
        // 输入/输出为时间正序，这里整体反转为倒序，配合 UI 层使用的倒序/反转渲染策略
        return Array(result.reversed())
    }
    
    private func createMessageEntity(from msgData: WsMessageData, chatId: String, isSelfSend: Bool) -> MessageEntity {
        let message = MessageEntity()
        message.id = msgData.id ?? 0
        message.ownerId = ownerId
        message.chatId = chatId
        message.tmpId = msgData.tmpId
        message.sendId = msgData.sendId ?? 0 // 处理可选的 sendId


        message.recvId = msgData.recvId
        message.groupId = msgData.groupId
        if msgData.type == MessageType.systemMessage.rawValue {
            var systemContentDict: [String: Any] = [:]
            systemContentDict["title"] = msgData.title ?? ""
            systemContentDict["coverUrl"] = msgData.coverUrl ?? ""
            systemContentDict["intro"] = msgData.intro ?? ""
            systemContentDict["content"] = msgData.content ?? ""
            
            if let jsonData = try? JSONSerialization.data(withJSONObject: systemContentDict),
               let jsonString = String(data: jsonData, encoding: .utf8) {
                message.content = jsonString
            } else {
                message.content = msgData.content ?? ""
            }
        } else {
            message.content = msgData.content ?? ""
        }

        // 入库前纠正 type
        message.type = MergeForwardContentUtils.effectiveMessageType(
            type: msgData.type,
            content: message.content
        )
        
        message.sendTime = msgData.sendTime ?? Int64(Date().timeIntervalSince1970 * 1000) // 使用当前时间作为默认值


        message.status = msgData.status ?? MessageStatus.pending.rawValue
        message.selfSend = isSelfSend
        message.receipt = msgData.receipt ?? false
        message.readedCount = msgData.readedCount ?? 0
        message.receiptOk = msgData.receiptOk ?? false // 保存回执全部已读状态


        message.atUserIds = msgData.atUserIds?.map { String($0) }.joined(separator: ",")
        // quoteMessageId 兼容：服务端可能只下发 quoteMessage 而不下发 quoteMessageId
        message.quoteMessageId = msgData.quoteMessageId ?? msgData.quoteMessage?.id
        
        // 序列化引用消息为 JSON
        if let quoteMsg = msgData.quoteMessage {
            // 转换为 QuoteMessage 格式
            let quoteMessage = QuoteMessage(
                id: quoteMsg.id,
                sendId: quoteMsg.sendId,
                sendNickName: quoteMsg.sendNickName,
                type: quoteMsg.type,
                content: quoteMsg.content,
                sendTime: quoteMsg.sendTime,
                status: quoteMsg.status
            )
            if let jsonData = try? JSONEncoder().encode(quoteMessage) {
                message.quoteMessageJson = String(data: jsonData, encoding: .utf8)
            }
        }
        // 服务端只下发了 quoteMessageId 时，从本地 DB 查被引用消息并生成 quoteMessageJson，便于列表渲染引用条
        if message.quoteMessageJson == nil, let qid = message.quoteMessageId, qid != 0, ownerId > 0 {
            message.quoteMessageJson = buildQuoteMessageJson(quoteMessageId: qid, ownerId: ownerId)
        }
        
        message.isDeleted = false
        return message
    }
    
    /// 从本地 DB 根据引用消息 ID 构建 QuoteMessage JSON，用于仅含 quoteMessageId 时的引用条展示
    private func buildQuoteMessageJson(quoteMessageId: Int64, ownerId: Int64) -> String? {
        guard let quoted = try? messageDAO.getMessageById(quoteMessageId, ownerId: ownerId) else { return nil }
        let quoteMessage = QuoteMessage(
            id: quoted.id,
            sendId: quoted.sendId,
            sendNickName: nil,
            type: quoted.type,
            content: quoted.content,
            sendTime: Int64(quoted.sendTime),
            status: quoted.status
        )
        guard let jsonData = try? JSONEncoder().encode(quoteMessage),
              let jsonString = String(data: jsonData, encoding: .utf8) else { return nil }
        return jsonString
    }
    
    /// 格式化会话最后内容
    func formatLastContent(_ type: Int, _ content: String?) -> String {
        let resolvedType = MergeForwardContentUtils.effectiveMessageType(
            type: type,
            content: content ?? ""
        )
        var raw = content ?? ""
        // 位置消息：content 为经纬度 JSON
        if resolvedType == MessageType.location.rawValue {
            if let loc = LocationMessageUtils.parseLocationInfo(fromTextContent: raw) {
                raw = "\(L("msg_type_location")) \(LocationMessageUtils.displayLabel(from: loc))"
            } else {
                raw = L("msg_type_location")
            }
        } else if resolvedType == MessageType.text.rawValue || resolvedType == MessageType.recall.rawValue || resolvedType == MessageType.tipText.rawValue {
            // 文本/撤回/TIP_TEXT 先解包 JSON 文本
            raw = BIMMessageTypeHelper.displayText(fromTextContent: raw)
        }
        if resolvedType == MessageType.tipText.rawValue || resolvedType == MessageType.systemMessage.rawValue {
            raw = TipI18nFormatter.format(raw, currentUserId: ownerId)
        }
        
        switch resolvedType {
        case MessageType.image.rawValue:
            return L("msg_type_image")
        case MessageType.video.rawValue:
            return L("msg_type_video")
        case MessageType.file.rawValue:
            return L("msg_type_file")
        case MessageType.audio.rawValue:
            return L("msg_type_voice")
        case MessageType.userCard.rawValue:
            // 解析 JSON 获取 nickName
            return "[\(L("msg_user_card"))]"
        case MessageType.groupCard.rawValue:
            // 解析 JSON 获取 groupName
            return "[\(L("msg_group_card"))]"
        case MessageType.sticker.rawValue:
            // 解析 JSON 获取 name
            return L("msg_type_sticker")
        case MessageType.mergeForward.rawValue:
            if let data = content?.data(using: .utf8),
               let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let arr = obj["messages"] as? [Any] {
                return L("msg_type_merge_forward", arr.count)
            }
            return L("msg_type_merge_forward", 0)
        case MessageType.actRtVoice.rawValue:
            return L("msg_type_voice_call")
        case MessageType.actRtVideo.rawValue:
            return L("msg_type_video_call")
        case MessageType.systemMessage.rawValue:
            return raw
        case MessageType.location.rawValue:
            return raw
        case MessageType.text.rawValue, MessageType.recall.rawValue, MessageType.tipText.rawValue:
            return raw
        default:
            if MessageType.isNormal(resolvedType) {
                return L("msg_type_unknown")
            }
            return raw
        }
    }
    
    /// 更新会话中的用户信息
    /// 当用户修改头像或昵称时
    func updateChatFromUser(userId: Int64, showName: String, headImage: String?) {
        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, userId)
        
        do {
            guard let existingChat = try chatDAO.getChatById(chatId, ownerId: ownerId) else {
                return
            }
            
            // 只有名称或头像变化时才更新
            if existingChat.showName != showName || existingChat.headImage != headImage {
                try chatDAO.updateChatInfo(chatId, ownerId: ownerId, showName: showName, headImage: headImage)
                globalStateManager.notifyRefreshChats()
                
                #if DEBUG
                print("[ChatRepository] updateChatFromUser: chatId=\(chatId), \(existingChat.showName) -> \(showName)")
                #endif
            }
        } catch {
            #if DEBUG
            print("[ChatRepository] updateChatFromUser 失败: chatId=\(chatId), error=\(error)")
            #endif
        }
    }
}
