// Core/Database/Cache/MessageCacheManager.swift

import Foundation
import Combine
import WCDBSwift

/// 消息缓存管理器
/// 实现冷热数据分离策略
/// - 热数据：最近 100 条消息保存在内存 LRU 缓存中
/// - 冷数据：其余消息存储在数据库中，按需加载
final class MessageCacheManager {
    static let shared = MessageCacheManager()
    
    private let messageDAO: MessageDAO
    
    private struct Constants {
        static let hotMessageLimit = 100 // 热消息数量限制


        static let pageSize = 20 // 每页加载数量


        static let maxCacheChats = 10 // 最多缓存的会话数量


    }
    
    // 缓存 key 格式: "\_\"
    private func getCacheKey(ownerId: Int64, chatId: String) -> String {
        return "\(ownerId)_\(chatId)"
    }
    
    // 每个会话的热消息缓存
    // 使用 Dictionary 实现简单的 LRU 缓存
    private var hotMessageCache: [String: [MessageEntity]] = [:]
    private var cacheAccessOrder: [String] = [] // 用于 LRU 淘汰


    
    // 缓存更新通知
    private let cacheUpdatesSubject = CurrentValueSubject<Int64, Never>(0)
    var cacheUpdates: AnyPublisher<Int64, Never> {
        cacheUpdatesSubject.eraseToAnyPublisher()
    }
    
    // 线程安全锁
    private let cacheQueue = DispatchQueue(label: "com.boxim.messageCache", attributes: .concurrent)
    
    private init() {
        self.messageDAO = BoxImDatabase.shared.messageDAO
    }
    
    // - Get Messages
    
    /// 获取会话消息
    /// chat.messages 已经存在
    /// 后续消息更新通过 observeMessages Publisher 监听
    func getMessages(chatId: String, ownerId: Int64) throws -> [MessageEntity] {
        let cacheKey = getCacheKey(ownerId: ownerId, chatId: chatId)
        
        return try cacheQueue.sync {
            // 这里是“初始加载”语义：必须返回完整消息列表，而不能因为热缓存
            // 而截断到固定条数
            // 热缓存仍会在 loadAndCacheMessages 内被更新
            let messages = try loadAndCacheMessages(chatId: chatId, ownerId: ownerId, limit: 1000)
            updateAccessOrder(cacheKey)
            return messages
        }
    }
    
    /// 监听会话消息
    /// 返回的消息按时间倒序排列，配合 LazyVStack 使用
    /// 使用 removeDuplicates 避免相
    /// 重要：始终以数据库为真实数据源，缓存仅用于其他地方的
    func observeMessages(chatId: String, ownerId: Int64) -> AnyPublisher<[MessageEntity], Never> {
        let cacheKey = getCacheKey(ownerId: ownerId, chatId: chatId)
        
        // 使用事件驱动机制
        // 移除 Timer.publish 轮询，改为完全事件驱动
        
        // 初始加载数据库消息
        let initialMessages: [MessageEntity]
        do {
            initialMessages = try messageDAO.getMessages(chatId: chatId, ownerId: ownerId, limit: 1000)
        } catch {
            initialMessages = []
        }
        
        // 合并初始消息和缓存更新通知
        return Publishers.CombineLatest(
            Just(initialMessages).eraseToAnyPublisher(),
            cacheUpdates
        )
        .map { [weak self] initialMessages, cacheUpdate -> [MessageEntity] in
            guard let self = self else { return initialMessages }
            
            // 当 cacheUpdates 触发时，主动查询数据库获取最新消息
            let result: [MessageEntity]
            if cacheUpdate > 0 {
                do {
                    result = try self.messageDAO.getMessages(chatId: chatId, ownerId: ownerId, limit: 1000)
                } catch {
                    result = initialMessages
                }
            } else {
                result = initialMessages
            }
            
            // 供其他地方使用
            // 只缓存前 HOT_MESSAGE_LIMIT 条到内存
            if !result.isEmpty {
                let cacheMessages = Array(result.prefix(Constants.hotMessageLimit))
                self.updateHotCache(cacheKey: cacheKey, messages: cacheMessages)
            }
            
            return result
        }
            // 只有当消息数量、ID 列表和关键属性都相，避免不必要的重组
            .removeDuplicates { old, new in
                guard old.count == new.count else {
                    return false
                }
                
                // 检查消息 ID 列表是否相
                let oldIds = old.map { $0.id }
                let newIds = new.map { $0.id }
                guard oldIds == newIds else {
                    return false
                }
                
                // 检查关键属性是否相
                let allSame = zip(old, new).allSatisfy { oldMsg, newMsg in
                    oldMsg.id == newMsg.id &&
                    oldMsg.status == newMsg.status &&
                    oldMsg.content == newMsg.content &&
                    oldMsg.readedCount == newMsg.readedCount &&
                    oldMsg.receiptOk == newMsg.receiptOk &&
                    oldMsg.type == newMsg.type &&
                    oldMsg.quoteMessageId == newMsg.quoteMessageId &&
                    oldMsg.quoteMessageJson == newMsg.quoteMessageJson
                }
                
                return allSame
            }
            .eraseToAnyPublisher()
    }
    
    // - Add Message
    
    /// 添加消息到缓存
    /// 重要：必须先持久化到数据库，再触发 cacheUpdates 通知
    /// 否则 observeMessages 的 combine 收到通知时数据库还没有数据
    func addMessage(_ message: MessageEntity) throws {
        let cacheKey = getCacheKey(ownerId: message.ownerId, chatId: message.chatId)
        
        // 1. 检查消息是否已存在
        let existing = try messageDAO.getMessageByIdAndChatId(
            message.id,
            chatId: message.chatId,
            ownerId: message.ownerId
        )
        
        // 2. 持久化到数据库
        // 通过 id 或 tmpId 查找现有消息，使用 Object.assign 更新
        if let existing = existing {
            // 消息已存在，使用新消息数据更新现有消息
            // 合并新消息的属性到现有消息
            existing.content = message.content
            existing.sendTime = message.sendTime
            existing.status = message.status
            existing.readedCount = message.readedCount
            existing.receiptOk = message.receiptOk // 更新全部已读状态


            existing.type = message.type
            existing.quoteMessageId = message.quoteMessageId
            existing.quoteMessageJson = message.quoteMessageJson
            existing.atUserIds = message.atUserIds
            existing.receipt = message.receipt
            existing.localPath = message.localPath
            try messageDAO.updateMessage(existing)
        } else {
            // 新消息，使用 insert
            try messageDAO.insertMessage(message)
        }
        
        // 3. 更新内存缓存
        cacheQueue.sync(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            
            var messages = self.hotMessageCache[cacheKey] ?? []
            
            // 检查是否已存在
            // 通过 id 或 tmpId 查找现有消息
            let existingIndex = messages.firstIndex { msg in
                (msg.id == message.id && message.id > 0) ||
                (msg.tmpId == message.tmpId && !(message.tmpId?.isEmpty ?? true))
            }
            
            if let index = existingIndex {
                // 消息已存在，合并新消息的属性
                let existing = messages[index]
                existing.content = message.content
                existing.sendTime = message.sendTime
                existing.status = message.status
                existing.readedCount = message.readedCount
                existing.receiptOk = message.receiptOk // 更新全部已读状态


                existing.type = message.type
                existing.quoteMessageId = message.quoteMessageId
                existing.quoteMessageJson = message.quoteMessageJson
                existing.atUserIds = message.atUserIds
                existing.receipt = message.receipt
                existing.localPath = message.localPath
                messages[index] = existing
            } else {
                messages.append(message)
            }
            
            // 按时间倒序排序
            // 当 sendTime 相，按 id 倒序排序，确保排序稳定
            messages.sort { msg1, msg2 in
                if msg1.sendTime != msg2.sendTime {
                    return msg1.sendTime > msg2.sendTime
                }
                return msg1.id > msg2.id
            }
            
            // 保持热消息数量限制
            if messages.count > Constants.hotMessageLimit {
                messages = Array(messages.prefix(Constants.hotMessageLimit))
            }
            
            self.hotMessageCache[cacheKey] = messages
            self.updateAccessOrder(cacheKey)
            self.enforceMaxCacheChats()
        }
        
        // 4. 通知 UI 更新
        // 解决消息渲染滞后一条的问题
        DispatchQueue.main.async { [weak self] in
            self?.notifyUpdate()
        }
    }
    
    /// 批量添加消息
    /// 重要：必须先持久化到数据库，再触发 cacheUpdates 通知
    func addMessages(_ messages: [MessageEntity]) throws {
        guard !messages.isEmpty else { return }
        
        // 1. 先持久化到数据库
        try messageDAO.insertMessages(messages)
        
        // 2. 更新内存缓存
        cacheQueue.sync(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            
            // 按 ownerId 和 chatId 分组
            let groupedMessages = Dictionary(grouping: messages) { message in
                self.getCacheKey(ownerId: message.ownerId, chatId: message.chatId)
            }
            
            for (cacheKey, chatMessages) in groupedMessages {
                var cached = self.hotMessageCache[cacheKey] ?? []
                
                for message in chatMessages {
                    let existingIndex = cached.firstIndex { $0.id == message.id && message.id > 0 }
                    
                    if let index = existingIndex {
                        cached[index] = message
                    } else {
                        cached.append(message)
                    }
                }
                
                // 按时间倒序排序并保持限制
                // 当 sendTime 相，按 id 倒序排序，确保排序稳定
                cached.sort { msg1, msg2 in
                    if msg1.sendTime != msg2.sendTime {
                        return msg1.sendTime > msg2.sendTime
                    }
                    return msg1.id > msg2.id
                }
                if cached.count > Constants.hotMessageLimit {
                    cached = Array(cached.prefix(Constants.hotMessageLimit))
                }
                
                self.hotMessageCache[cacheKey] = cached
                self.updateAccessOrder(cacheKey)
            }
            
            self.enforceMaxCacheChats()
        }
        
        // 3. 通知 UI 更新
        DispatchQueue.main.async { [weak self] in
            self?.notifyUpdate()
        }
    }
    
    // - Update Message
    
    /// 更新消息
    /// 重要：必须先持久化到数据库，再触发 cacheUpdates 通知
    func updateMessage(_ message: MessageEntity) throws {
        let cacheKey = getCacheKey(ownerId: message.ownerId, chatId: message.chatId)
        
        // 1. 先持久化到数据库
        try messageDAO.updateMessage(message)
        
        // 2. 更新内存缓存
        cacheQueue.sync(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            
            guard var messages = self.hotMessageCache[cacheKey] else { return }
            
            let index = messages.firstIndex { msg in
                (msg.id == message.id && message.id > 0) ||
                (msg.tmpId == message.tmpId && !(message.tmpId?.isEmpty ?? true))
            }
            
            if let index = index {
                messages[index] = message
                self.hotMessageCache[cacheKey] = messages
            }
        }
        
        // 3. 通知 UI 更新
        DispatchQueue.main.async { [weak self] in
            self?.notifyUpdate()
        }
    }
    
    /// 根据临时 ID 仅更新消息 content
    func updateContentByTmpId(chatId: String, ownerId: Int64, tmpId: String, newContent: String) throws {
        let cacheKey = getCacheKey(ownerId: ownerId, chatId: chatId)
        cacheQueue.sync(flags: .barrier) { [weak self] in
            guard let self = self,
                  var messages = self.hotMessageCache[cacheKey],
                  let index = messages.firstIndex(where: { $0.tmpId == tmpId }) else { return }
            messages[index].content = newContent
            self.hotMessageCache[cacheKey] = messages
            self.notifyUpdate()
        }
        try messageDAO.updateContentByTmpId(tmpId, ownerId: ownerId, content: newContent)
    }
    
    /// 根据临时 ID 更新消息
    /// chatStore.insertMessage 中的更新逻辑
    /// - 通过 id 或 tmpId 查找现有消息
    /// - 使用 Object.assign 更新消息属性
    func updateMessageByTmpId(chatId: String, ownerId: Int64, tmpId: String, newMessage: MessageEntity) throws {
        let cacheKey = getCacheKey(ownerId: ownerId, chatId: chatId)
        
        cacheQueue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            
            guard var messages = self.hotMessageCache[cacheKey] else {
                return
            }
            
            if let index = messages.firstIndex(where: { $0.tmpId == tmpId }) {
                messages[index] = newMessage
                self.hotMessageCache[cacheKey] = messages
                self.notifyUpdate()
            } else {
            }
        }
    }
    
    // - Delete Message
    
    /// 删除消息
    func deleteMessage(chatId: String, ownerId: Int64, messageId: Int64) throws {
        let cacheKey = getCacheKey(ownerId: ownerId, chatId: chatId)
        
        cacheQueue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            
            if var messages = self.hotMessageCache[cacheKey] {
                messages.removeAll { $0.id == messageId }
                self.hotMessageCache[cacheKey] = messages
            }
            self.notifyUpdate()
        }
        
        try messageDAO.deleteMessage(messageId, ownerId: ownerId)
    }
    
    /// 根据临时 ID 删除消息
    func deleteMessageByTmpId(chatId: String, ownerId: Int64, tmpId: String) throws {
        let cacheKey = getCacheKey(ownerId: ownerId, chatId: chatId)
        
        cacheQueue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            
            if var messages = self.hotMessageCache[cacheKey] {
                messages.removeAll { $0.tmpId == tmpId }
                self.hotMessageCache[cacheKey] = messages
            }
            self.notifyUpdate()
        }
        
        try messageDAO.deleteMessageByTmpId(tmpId, ownerId: ownerId)
    }
    
    // - Load More
    
    /// 加载更多历史消息
    func loadMoreMessages(chatId: String, ownerId: Int64, beforeId: Int64) throws -> [MessageEntity] {
        let messages = try messageDAO.getMessagesBefore(chatId: chatId, ownerId: ownerId, beforeId: beforeId, limit: Constants.pageSize)
        return messages
    }
    
    // - Clear Cache
    
    /// 清空会话消息缓存
    func clearChat(chatId: String, ownerId: Int64) throws {
        let cacheKey = getCacheKey(ownerId: ownerId, chatId: chatId)
        
        cacheQueue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            
            self.hotMessageCache.removeValue(forKey: cacheKey)
            self.cacheAccessOrder.removeAll { $0 == cacheKey }
            self.notifyUpdate()
        }
        
        try messageDAO.deleteMessagesByChatId(chatId, ownerId: ownerId)
    }
    
    /// 清空当前用户的所有缓存
    func clearAllByOwner(ownerId: Int64) throws {
        cacheQueue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            
            // 移除该用户的所有缓存
            let keysToRemove = self.hotMessageCache.keys.filter { $0.hasPrefix("\(ownerId)_") }
            for key in keysToRemove {
                self.hotMessageCache.removeValue(forKey: key)
                self.cacheAccessOrder.removeAll { $0 == key }
            }
            self.notifyUpdate()
        }
        
        try messageDAO.clearAllByOwner(ownerId)
    }
    
    /// 清空所有缓存
    func clearAll() {
        cacheQueue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            
            self.hotMessageCache.removeAll()
            self.cacheAccessOrder.removeAll()
            self.notifyUpdate()
        }
    }
    
    // - Private Helpers
    
    /// 从数据库加载消息并缓存
    private func loadAndCacheMessages(chatId: String, ownerId: Int64, limit: Int = 1000) throws -> [MessageEntity] {
        let cacheKey = getCacheKey(ownerId: ownerId, chatId: chatId)
        // 数据库返回的是倒序，直接使用即可
        let messages = try messageDAO.getMessages(chatId: chatId, ownerId: ownerId, limit: limit)
        
        if !messages.isEmpty {
            // 只缓存前 HOT_MESSAGE_LIMIT 条到内存
            let cacheMessages = Array(messages.prefix(Constants.hotMessageLimit))
            updateHotCache(cacheKey: cacheKey, messages: cacheMessages)
        }
        // 返回所有加载的消息
        return messages
    }
    
    private func updateHotCache(cacheKey: String, messages: [MessageEntity]) {
        cacheQueue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            
            self.hotMessageCache[cacheKey] = messages
            self.updateAccessOrder(cacheKey)
            self.enforceMaxCacheChats()
        }
    }
    
    /// 更新访问顺序
    private func updateAccessOrder(_ cacheKey: String) {
        cacheAccessOrder.removeAll { $0 == cacheKey }
        cacheAccessOrder.append(cacheKey)
    }
    
    /// 强制执行最大缓存会话数限制
    private func enforceMaxCacheChats() {
        while cacheAccessOrder.count > Constants.maxCacheChats {
            if let oldestKey = cacheAccessOrder.first {
                hotMessageCache.removeValue(forKey: oldestKey)
                cacheAccessOrder.removeFirst()
            }
        }
    }
    
    private func notifyUpdate() {
        let timestamp = Int64(Date().timeIntervalSince1970 * 1000)
        if Thread.isMainThread {
            cacheUpdatesSubject.send(timestamp)
        } else {
            DispatchQueue.main.async { [weak self] in
                self?.cacheUpdatesSubject.send(timestamp)
            }
        }
    }
}
