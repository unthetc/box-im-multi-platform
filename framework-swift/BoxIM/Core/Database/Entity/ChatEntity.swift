// Core/Database/Entity/ChatEntity.swift

import Foundation
import WCDBSwift

/// 会话实体
final class ChatEntity: TableCodable {
    static let tableName = "chats"
    
    var id: String = "" // "${type}_${targetId}"


    var ownerId: Int64 = 0 // 当前登录用户ID


    var type: String = "" // PRIVATE, GROUP, SYSTEM


    var targetId: Int64 = 0
    var showName: String = ""
    var headImage: String? = nil
    var lastContent: String? = nil
    var lastSendTime: Int64 = 0
    var unreadCount: Int = 0
    var isDnd: Bool = false // 免打扰


    var isTop: Bool = false // 置顶


    var atMe: Bool = false // 有人@我


    var atAll: Bool = false // @全体


    var lastAtMessageId: Int64 = -1
    var sendNickName: String? = nil // 最后消息发送者昵称


    var companyName: String? = nil // 公司名称


    var isOnline: Bool = false // 在线状态


    var updateTime: Int64 = 0
    
    enum CodingKeys: String, CodingTableKey {
        typealias Root = ChatEntity
        
        case id
        case ownerId
        case type
        case targetId
        case showName
        case headImage
        case lastContent
        case lastSendTime
        case unreadCount
        case isDnd
        case isTop
        case atMe
        case atAll
        case lastAtMessageId
        case sendNickName
        case companyName
        case isOnline
        case updateTime
        
        static var objectRelationalMapping = TableBinding(CodingKeys.self) {
            BindColumnConstraint(.id, isPrimary: true)
            BindColumnConstraint(.ownerId, isNotNull: true)
            BindColumnConstraint(.type, isNotNull: true)
            BindColumnConstraint(.targetId, isNotNull: true)
            BindColumnConstraint(.showName, isNotNull: true)
            BindColumnConstraint(.lastSendTime, isNotNull: true)
            // 唯一索引
            BindIndex(CodingKeys.id, CodingKeys.ownerId, namedWith: "_id_ownerId", isUnique: true)
            // 查询索引
            BindIndex(CodingKeys.ownerId, CodingKeys.isTop, CodingKeys.lastSendTime, namedWith: "_ownerId_isTop_lastSendTime")
        }
    }
    
    // - Type Constants
    
    static let TYPE_PRIVATE = "PRIVATE"
    static let TYPE_GROUP = "GROUP"
    static let TYPE_SYSTEM = "SYSTEM"
    
    /// 生成会话ID
    static func createChatId(_ type: String, _ targetId: Int64) -> String {
        return "\(type)_\(targetId)"
    }
}

extension ChatEntity {
    /// 列表/搜索等展示用名称：`showName` 为空时避免整行空白
    var displayTitleForList: String {
        let trimmed = showName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        switch type {
        case ChatEntity.TYPE_GROUP:
            return L("chat_box_group")
        case ChatEntity.TYPE_PRIVATE:
            return String(format: L("user_with_id"), targetId)
        case ChatEntity.TYPE_SYSTEM:
            return L("chat_default")
        default:
            return id.isEmpty ? L("chat_default") : id
        }
    }
}
