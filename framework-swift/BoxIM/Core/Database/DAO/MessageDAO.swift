// Core/Database/DAO/MessageDAO.swift

import Foundation
import WCDBSwift
import Combine

/// 消息 DAO
final class MessageDAO {
    private let database: Database
    
    init(database: Database) {
        self.database = database
    }
    
    
    /// 获取会话消息
    /// 添加 id 作为第二排序字段，确保当 sendTime 相
    func getMessages(chatId: String, ownerId: Int64, limit: Int = 20, beforeId: Int64? = nil) throws -> [MessageEntity] {
        var condition = MessageEntity.Properties.chatId == chatId &&
                       MessageEntity.Properties.ownerId == ownerId &&
                       MessageEntity.Properties.isDeleted == false
        
        if let beforeId = beforeId {
            condition = condition && MessageEntity.Properties.id < beforeId
        }
        
        return try database.getObjects(
            on: MessageEntity.Properties.all,
            fromTable: MessageEntity.tableName,
            where: condition,
            orderBy: [
                MessageEntity.Properties.sendTime.order(.descending),
                MessageEntity.Properties.id.order(.descending)
            ],
            limit: limit
        )
    }
    
    /// 根据 ID 获取消息
    func getMessageById(_ messageId: Int64, ownerId: Int64) throws -> MessageEntity? {
        return try database.getObject(
            on: MessageEntity.Properties.all,
            fromTable: MessageEntity.tableName,
            where: MessageEntity.Properties.id == messageId &&
                   MessageEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 根据 ID 和 chatId 获取消息
    func getMessageByIdAndChatId(_ messageId: Int64, chatId: String, ownerId: Int64) throws -> MessageEntity? {
        return try database.getObject(
            on: MessageEntity.Properties.all,
            fromTable: MessageEntity.tableName,
            where: MessageEntity.Properties.id == messageId &&
                   MessageEntity.Properties.chatId == chatId &&
                   MessageEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 根据临时 ID 获取消息
    func getMessageByTmpId(_ tmpId: String, ownerId: Int64) throws -> MessageEntity? {
        return try database.getObject(
            on: MessageEntity.Properties.all,
            fromTable: MessageEntity.tableName,
            where: MessageEntity.Properties.tmpId == tmpId &&
                   MessageEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 获取私聊最大消息 ID
    func getMaxPrivateMessageId(ownerId: Int64) throws -> Int64? {
        let result: Value? = try database.getValue(
            on: MessageEntity.Properties.id.max(),
            fromTable: MessageEntity.tableName,
            where: MessageEntity.Properties.ownerId == ownerId &&
                   MessageEntity.Properties.chatId.like("PRIVATE_%")
        )
        return result?.int64Value
    }
    
    /// 获取群聊最大消息 ID
    func getMaxGroupMessageId(ownerId: Int64) throws -> Int64? {
        let result: Value? = try database.getValue(
            on: MessageEntity.Properties.id.max(),
            fromTable: MessageEntity.tableName,
            where: MessageEntity.Properties.ownerId == ownerId &&
                   MessageEntity.Properties.chatId.like("GROUP_%")
        )
        return result?.int64Value
    }
    
    /// 获取指定 ID 之前的消息
    func getMessagesBefore(chatId: String, ownerId: Int64, beforeId: Int64, limit: Int) throws -> [MessageEntity] {
        return try getMessages(chatId: chatId, ownerId: ownerId, limit: limit, beforeId: beforeId)
    }
    
    
    /// 插入消息
    func insertMessage(_ message: MessageEntity) throws {
        try database.insertOrReplace(message, intoTable: MessageEntity.tableName)
    }
    
    /// 批量插入消息
    func insertMessages(_ messages: [MessageEntity]) throws {
        try database.insertOrReplace(messages, intoTable: MessageEntity.tableName)
    }
    
    
    /// 更新消息
    func updateMessage(_ message: MessageEntity) throws {
        try database.update(
            table: MessageEntity.tableName,
            on: MessageEntity.Properties.all,
            with: message,
            where: MessageEntity.Properties.id == message.id &&
                   MessageEntity.Properties.ownerId == message.ownerId
        )
    }
    
    /// 更新消息状态
    func updateMessageStatus(_ messageId: Int64, ownerId: Int64, status: Int) throws {
        try database.update(
            table: MessageEntity.tableName,
            on: MessageEntity.Properties.status,
            with: status,
            where: MessageEntity.Properties.id == messageId &&
                   MessageEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 更新消息类型
    func updateMessageType(_ messageId: Int64, ownerId: Int64, type: Int) throws {
        try database.update(
            table: MessageEntity.tableName,
            on: MessageEntity.Properties.type,
            with: type,
            where: MessageEntity.Properties.id == messageId &&
                   MessageEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 根据临时 ID 仅更新消息 content
    func updateContentByTmpId(_ tmpId: String, ownerId: Int64, content: String) throws {
        try database.update(
            table: MessageEntity.tableName,
            on: MessageEntity.Properties.content,
            with: content,
            where: MessageEntity.Properties.tmpId == tmpId &&
                   MessageEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 更新消息为撤回状态
    func updateMessageForRecall(messageId: Int64, ownerId: Int64, newType: Int, newContent: String, newStatus: Int) throws {
        let row: [ColumnEncodable] = [newType, newContent, newStatus]
        try database.update(
            table: MessageEntity.tableName,
            on: [
                MessageEntity.Properties.type,
                MessageEntity.Properties.content,
                MessageEntity.Properties.status
            ],
            with: row,
            where: MessageEntity.Properties.id == messageId &&
                   MessageEntity.Properties.ownerId == ownerId
        )
    }

    /// 批量更新“引用消息”为撤回状态
    /// - 仅更新当前会话 chatId 内引用了 recalledMessageId 的消息
    /// - 通过写入 quoteMessageJson 的 status/type/content，驱动 QuoteMessageView 展示为“引用内容已撤回”
    func updateQuoteMessageForRecall(
        chatId: String,
        ownerId: Int64,
        recalledMessageId: Int64,
        newQuoteMessageJson: String
    ) throws {
        let likePattern = "%\"id\":\(recalledMessageId)%"
        try database.update(
            table: MessageEntity.tableName,
            on: MessageEntity.Properties.quoteMessageJson,
            with: newQuoteMessageJson,
            where: MessageEntity.Properties.chatId == chatId &&
                   MessageEntity.Properties.ownerId == ownerId &&
                   MessageEntity.Properties.isDeleted == false &&
                   (
                    MessageEntity.Properties.quoteMessageId == recalledMessageId ||
                    MessageEntity.Properties.quoteMessageJson.like(likePattern)
                   )
        )
    }

    /// 查询当前会话内引用了指定消息的消息列表
    func getMessagesByQuoteMessageId(
        chatId: String,
        ownerId: Int64,
        recalledMessageId: Int64
    ) throws -> [MessageEntity] {
        let likePattern = "%\"id\":\(recalledMessageId)%"
        return try database.getObjects(
            on: MessageEntity.Properties.all,
            fromTable: MessageEntity.tableName,
            where: MessageEntity.Properties.chatId == chatId &&
                   MessageEntity.Properties.ownerId == ownerId &&
                   MessageEntity.Properties.isDeleted == false &&
                   (
                    MessageEntity.Properties.quoteMessageId == recalledMessageId ||
                    MessageEntity.Properties.quoteMessageJson.like(likePattern)
                   ),
            orderBy: [
                MessageEntity.Properties.sendTime.order(.descending),
                MessageEntity.Properties.id.order(.descending)
            ]
        )
    }
    
    /// 标记消息为已读
    /// 更新自己发送的消息状态为已读
    func markMessagesAsRead(chatId: String, ownerId: Int64, senderId: Int64, maxId: Int64?) throws {
        // 条件：自己的消息，状态小于已撤回，且 <= maxId
        var condition = MessageEntity.Properties.chatId == chatId &&
                       MessageEntity.Properties.ownerId == ownerId &&
                       MessageEntity.Properties.sendId == senderId &&
                       MessageEntity.Properties.selfSend == true &&
                       MessageEntity.Properties.status < MessageEntity.STATUS_READ // 只更新未读的消息


        
        if let maxId = maxId {
            condition = condition && MessageEntity.Properties.id <= maxId
        }
        
        try database.update(
            table: MessageEntity.tableName,
            on: MessageEntity.Properties.status,
            with: MessageEntity.STATUS_READ, // 更新为已读状态


            where: condition
        )
    }
    
    /// 更新消息回执信息
    /// - messageId: 消息ID
    /// - ownerId: 数据归属用户ID
    /// - readedCount: 已读人数
    /// - receiptOk: 是否全部已读
    func updateMessageReceipt(_ messageId: Int64, ownerId: Int64, readedCount: Int, receiptOk: Bool) throws {
        try database.update(
            table: MessageEntity.tableName,
            on: [MessageEntity.Properties.readedCount, MessageEntity.Properties.receiptOk],
            with: [readedCount, receiptOk],
            where: MessageEntity.Properties.id == messageId &&
                   MessageEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 根据临时 ID 更新消息
    /// - sendTime: 服务器返回的发送时间
    func updateMessageByTmpId(_ tmpId: String, ownerId: Int64, realId: Int64, status: Int, quoteMessageJson: String? = nil, sendTime: Int64? = nil) throws {
        // 1. 获取临时消息
        guard let tempMessage = try getMessageByTmpId(tmpId, ownerId: ownerId) else {
            #if DEBUG
            print("[MessageDAO]  找不到临时消息: tmpId=\(tmpId), ownerId=\(ownerId)")
            #endif
            return
        }
        
        #if DEBUG
        print("[MessageDAO] 📝 找到临时消息: tmpId=\(tmpId), oldId=\(tempMessage.id), chatId=\(tempMessage.chatId)")
        #endif
        
        // 2. 检查新 id 是否已存在
        if let _ = try getMessageByIdAndChatId(realId, chatId: tempMessage.chatId, ownerId: ownerId) {
            #if DEBUG
            print("[MessageDAO]  新 ID 已存在（WebSocket 先收到）: realId=\(realId), 删除临时消息")
            #endif
            // 新 id 已存在，删除临时消息即可
            try deleteMessageByTmpId(tmpId, ownerId: ownerId)
            return
        }
        
        // 3. 创建新消息对象
        // 使用服务器返回的 sendTime，确保时间源统一
        let newMessage = MessageEntity()
        newMessage.id = realId
        newMessage.ownerId = tempMessage.ownerId
        newMessage.chatId = tempMessage.chatId
        newMessage.sendId = tempMessage.sendId
        newMessage.recvId = tempMessage.recvId
        newMessage.groupId = tempMessage.groupId
        newMessage.type = tempMessage.type
        newMessage.content = tempMessage.content
        newMessage.sendTime = sendTime ?? tempMessage.sendTime // 使用服务器时间


        newMessage.status = status
        newMessage.selfSend = tempMessage.selfSend
        newMessage.receipt = tempMessage.receipt
        newMessage.readedCount = tempMessage.readedCount
        newMessage.receiptOk = tempMessage.receiptOk
        newMessage.atUserIds = tempMessage.atUserIds
        newMessage.quoteMessageId = tempMessage.quoteMessageId
        newMessage.quoteMessageJson = quoteMessageJson ?? tempMessage.quoteMessageJson
        newMessage.isDeleted = tempMessage.isDeleted
        newMessage.localPath = tempMessage.localPath
        newMessage.tmpId = nil
        
        // 这样即使删除失败，新消息也已经存在
        // 使用 insertOrReplace 替代 insert，防止极端情况下的主键冲突
        try database.insertOrReplace(newMessage, intoTable: MessageEntity.tableName)
        
        #if DEBUG
        print("[MessageDAO]  新消息已插入: id=\(realId), chatId=\(newMessage.chatId)")
        #endif
        
        // 5. 删除旧的临时消息
        try database.delete(
            fromTable: MessageEntity.tableName,
            where: MessageEntity.Properties.tmpId == tmpId &&
                   MessageEntity.Properties.ownerId == ownerId
        )
        
        #if DEBUG
        print("[MessageDAO]  临时消息已删除: tmpId=\(tmpId)")
        
        // 验证插入成功
        if let inserted = try getMessageById(realId, ownerId: ownerId) {
            print("[MessageDAO]  验证成功: 消息已存在 id=\(inserted.id), chatId=\(inserted.chatId)")
        } else {
            print("[MessageDAO]  验证失败: 消息不存在 id=\(realId)")
        }
        #endif
    }
    
    
    /// 软删除消息
    func deleteMessage(_ messageId: Int64, ownerId: Int64) throws {
        try database.update(
            table: MessageEntity.tableName,
            on: MessageEntity.Properties.isDeleted,
            with: true,
            where: MessageEntity.Properties.id == messageId &&
                   MessageEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 根据临时 ID 删除消息
    func deleteMessageByTmpId(_ tmpId: String, ownerId: Int64) throws {
        try database.delete(
            fromTable: MessageEntity.tableName,
            where: MessageEntity.Properties.tmpId == tmpId &&
                   MessageEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 删除会话的所有消息
    func deleteMessagesByChatId(_ chatId: String, ownerId: Int64) throws {
        try database.delete(
            fromTable: MessageEntity.tableName,
            where: MessageEntity.Properties.chatId == chatId &&
                   MessageEntity.Properties.ownerId == ownerId
        )
    }
    
    
    /// 搜索消息
    /// 添加 id 作为第二排序字段，确保当 sendTime 相
    func searchMessages(chatId: String, ownerId: Int64, keyword: String, limit: Int = 20, offset: Int = 0) throws -> [MessageEntity] {
        return try database.getObjects(
            on: MessageEntity.Properties.all,
            fromTable: MessageEntity.tableName,
            where: MessageEntity.Properties.chatId == chatId &&
                   MessageEntity.Properties.ownerId == ownerId &&
                   MessageEntity.Properties.type.in([0, 2]) &&
                   MessageEntity.Properties.content.like("%\(keyword)%") &&
                   MessageEntity.Properties.isDeleted == false,
            orderBy: [
                MessageEntity.Properties.sendTime.order(.descending),
                MessageEntity.Properties.id.order(.descending)
            ],
            limit: limit,
            offset: offset
        )
    }
    
    /// 全局搜索消息
    /// 添加 id 作为第二排序字段，确保当 sendTime 相
    func searchMessagesGlobal(ownerId: Int64, keyword: String, limit: Int = 100) throws -> [MessageEntity] {
        return try database.getObjects(
            on: MessageEntity.Properties.all,
            fromTable: MessageEntity.tableName,
            where: MessageEntity.Properties.ownerId == ownerId &&
                   // 首页消息搜索只检索文本消息，避免文件/图片 JSON被误命中
                   MessageEntity.Properties.type == MessageType.text.rawValue &&
                   MessageEntity.Properties.content.like("%\(keyword)%") &&
                   MessageEntity.Properties.isDeleted == false,
            orderBy: [
                MessageEntity.Properties.sendTime.order(.descending),
                MessageEntity.Properties.id.order(.descending)
            ],
            limit: limit
        )
    }
    
    /// 获取每个会话中匹配关键词的消息数量
    func getMatchCountByChat(ownerId: Int64, keyword: String) throws -> [ChatMatchCount] {
        let matchedMessages = try searchMessagesGlobal(ownerId: ownerId, keyword: keyword, limit: 10000)
        let grouped = Dictionary(grouping: matchedMessages) { $0.chatId }
        return grouped.map { (chatId, messages) in
            ChatMatchCount(chatId: chatId, count: messages.count)
        }
    }
    
    /// 按类型筛选消息
    /// 添加 id 作为第二排序字段，确保当 sendTime 相
    func getMessagesByType(chatId: String, ownerId: Int64, type: Int, limit: Int = 20, offset: Int = 0) throws -> [MessageEntity] {
        return try database.getObjects(
            on: MessageEntity.Properties.all,
            fromTable: MessageEntity.tableName,
            where: MessageEntity.Properties.chatId == chatId &&
                   MessageEntity.Properties.ownerId == ownerId &&
                   MessageEntity.Properties.type == type &&
                   MessageEntity.Properties.isDeleted == false,
            orderBy: [
                MessageEntity.Properties.sendTime.order(.descending),
                MessageEntity.Properties.id.order(.descending)
            ],
            limit: limit,
            offset: offset
        )
    }
    
    
    /// 清空当前用户的所有消息
    func clearAllByOwner(_ ownerId: Int64) throws {
        try database.delete(
            fromTable: MessageEntity.tableName,
            where: MessageEntity.Properties.ownerId == ownerId
        )
    }
}

// - Chat Match Count

/// 会话匹配数量
struct ChatMatchCount {
    let chatId: String
    let count: Int
}
