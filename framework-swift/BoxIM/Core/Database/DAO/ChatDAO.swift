// Core/Database/DAO/ChatDAO.swift

import Foundation
import WCDBSwift

/// 会话 DAO
final class ChatDAO {
    private let database: Database
    
    init(database: Database) {
        self.database = database
    }
    
    
    /// 获取所有会话
    func getAllChats(ownerId: Int64) throws -> [ChatEntity] {
        return try database.getObjects(
            on: ChatEntity.Properties.all,
            fromTable: ChatEntity.tableName,
            where: ChatEntity.Properties.ownerId == ownerId,
            orderBy: [
                ChatEntity.Properties.isTop.order(.descending),
                ChatEntity.Properties.updateTime.order(.descending)
            ]
        )
    }
    
    /// 根据 ID 获取会话
    func getChatById(_ chatId: String, ownerId: Int64) throws -> ChatEntity? {
        return try database.getObject(
            on: ChatEntity.Properties.all,
            fromTable: ChatEntity.tableName,
            where: ChatEntity.Properties.id == chatId &&
                   ChatEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 获取总未读数
    func getTotalUnreadCount(ownerId: Int64) throws -> Int {
        let result: Value? = try database.getValue(
            on: ChatEntity.Properties.unreadCount.sum(),
            fromTable: ChatEntity.tableName,
            where: ChatEntity.Properties.ownerId == ownerId
        )
        return Int(result?.int64Value ?? 0)
    }
    
    
    /// 插入或更新会话
    func insertChat(_ chat: ChatEntity) throws {
        try database.insertOrReplace(chat, intoTable: ChatEntity.tableName)
    }
    
    /// 批量插入会话
    func insertChats(_ chats: [ChatEntity]) throws {
        try database.insertOrReplace(chats, intoTable: ChatEntity.tableName)
    }
    
    
    /// 更新会话
    func updateChat(_ chat: ChatEntity) throws {
        try database.update(
            table: ChatEntity.tableName,
            on: ChatEntity.Properties.all,
            with: chat,
            where: ChatEntity.Properties.id == chat.id &&
                   ChatEntity.Properties.ownerId == chat.ownerId
        )
    }
    
    /// 清空未读数
    func resetUnreadCount(_ chatId: String, ownerId: Int64) throws {
        // 进入聊天即视为“已读”
        let row: [ColumnEncodable] = [0 as Int, false, false, -1 as Int64]
        try database.update(
            table: ChatEntity.tableName,
            on: [
                ChatEntity.Properties.unreadCount,
                ChatEntity.Properties.atMe,
                ChatEntity.Properties.atAll,
                ChatEntity.Properties.lastAtMessageId
            ],
            with: row,
            where: ChatEntity.Properties.id == chatId &&
                   ChatEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 增加未读数
    func incrementUnreadCount(_ chatId: String, ownerId: Int64, count: Int = 1) throws {
        if let chat = try getChatById(chatId, ownerId: ownerId) {
            chat.unreadCount += count
            try updateChat(chat)
        }
    }
    
    /// 设置置顶
    func setTop(_ chatId: String, ownerId: Int64, isTop: Bool) throws {
        try database.update(
            table: ChatEntity.tableName,
            on: ChatEntity.Properties.isTop,
            with: isTop,
            where: ChatEntity.Properties.id == chatId &&
                   ChatEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 设置免打扰
    func setDnd(_ chatId: String, ownerId: Int64, isDnd: Bool) throws {
        try database.update(
            table: ChatEntity.tableName,
            on: ChatEntity.Properties.isDnd,
            with: isDnd,
            where: ChatEntity.Properties.id == chatId &&
                   ChatEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 更新最后一条消息
    func updateLastMessage(_ chatId: String, ownerId: Int64, content: String, sendTime: Int64) throws {
        let row: [ColumnEncodable] = [content, sendTime, sendTime]
        try database.update(
            table: ChatEntity.tableName,
            on: [
                ChatEntity.Properties.lastContent,
                ChatEntity.Properties.lastSendTime,
                ChatEntity.Properties.updateTime
            ],
            with: row,
            where: ChatEntity.Properties.id == chatId &&
                   ChatEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 更新最后内容
    func updateLastContent(_ chatId: String, ownerId: Int64, content: String, sendTime: Int64, updateTime: Int64) throws {
        let row: [ColumnEncodable] = [content, sendTime, updateTime]
        try database.update(
            table: ChatEntity.tableName,
            on: [
                ChatEntity.Properties.lastContent,
                ChatEntity.Properties.lastSendTime,
                ChatEntity.Properties.updateTime
            ],
            with: row,
            where: ChatEntity.Properties.id == chatId &&
                   ChatEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 重置 @消息状态
    func resetAtMessage(_ chatId: String, ownerId: Int64) throws {
        let row: [ColumnEncodable] = [false, false, -1 as Int64]
        try database.update(
            table: ChatEntity.tableName,
            on: [
                ChatEntity.Properties.atMe,
                ChatEntity.Properties.atAll,
                ChatEntity.Properties.lastAtMessageId
            ],
            with: row,
            where: ChatEntity.Properties.id == chatId &&
                   ChatEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 更新会话显示名称和头像
    func updateChatInfo(_ chatId: String, ownerId: Int64, showName: String, headImage: String?) throws {
        let row: [ColumnEncodable?] = [showName, headImage]
        try database.update(
            table: ChatEntity.tableName,
            on: [
                ChatEntity.Properties.showName,
                ChatEntity.Properties.headImage
            ],
            with: row,
            where: ChatEntity.Properties.id == chatId &&
                   ChatEntity.Properties.ownerId == ownerId
        )
    }

    func setCompanyName(_ chatId: String, ownerId: Int64, companyName: String?) throws {
        try database.update(
            table: ChatEntity.tableName,
            on: ChatEntity.Properties.companyName,
            with: companyName,
            where: ChatEntity.Properties.id == chatId &&
                   ChatEntity.Properties.ownerId == ownerId
        )
    }
    
    
    /// 删除会话
    func deleteChat(_ chatId: String, ownerId: Int64) throws {
        try database.delete(
            fromTable: ChatEntity.tableName,
            where: ChatEntity.Properties.id == chatId &&
                   ChatEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 清空当前用户的所有会话
    func clearAllByOwner(_ ownerId: Int64) throws {
        try database.delete(
            fromTable: ChatEntity.tableName,
            where: ChatEntity.Properties.ownerId == ownerId
        )
    }
}
