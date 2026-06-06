// Core/Database/Entity/FavoriteEntity.swift

import Foundation
import WCDBSwift

/// 收藏实体
/// 设计目标：收藏内容尽量轻量，不重建复杂内容结构
/// 通过复用来源消息的 `messageType`与 `preview` 来支撑收藏中心列表展示与搜索
final class FavoriteEntity: TableCodable {
    static let tableName = "favorites"

    var id: Int64? = nil

    /// 当前登录用户ID
    var ownerId: Int64 = 0

    /// 会话 ID
    var chatId: String = ""

    /// 来源消息 ID
    var messageId: Int64 = 0

    /// 来源消息类型
    var sourceMessageType: Int = 0

    /// 收藏预览文本
    var preview: String = ""

    /// 来源消息内容快照
    var messageContent: String = ""

    /// 来源消息本地媒体路径
    var localPath: String? = nil

    /// 来源消息发送者
    var sendId: Int64 = 0

    /// 来源消息发送时间
    var sendTime: Int64 = 0

    /// 来源消息状态
    var status: Int = 0

    /// 收藏时间
    var createdAt: Int64 = 0

    enum CodingKeys: String, CodingTableKey {
        typealias Root = FavoriteEntity

        case id
        case ownerId
        case chatId
        case messageId
        case sourceMessageType
        case preview
        case messageContent
        case localPath
        case sendId
        case sendTime
        case status
        case createdAt

        static var objectRelationalMapping = TableBinding(CodingKeys.self) {
            // 自增主键
            BindColumnConstraint(.id, isPrimary: true, isAutoIncrement: true)

            BindColumnConstraint(.ownerId, isNotNull: true)
            BindColumnConstraint(.chatId, isNotNull: true)
            BindColumnConstraint(.messageId, isNotNull: true)
            BindColumnConstraint(.sourceMessageType, isNotNull: true)
            BindColumnConstraint(.preview, isNotNull: true)
            BindColumnConstraint(.messageContent, isNotNull: true)
            BindColumnConstraint(.createdAt, isNotNull: true)

            // localPath 允许为空
            BindIndex(CodingKeys.ownerId, CodingKeys.createdAt, namedWith: "_ownerId_createdAt")
            BindIndex(CodingKeys.ownerId, CodingKeys.sourceMessageType, namedWith: "_ownerId_messageType")
            BindIndex(CodingKeys.ownerId, CodingKeys.sendTime, namedWith: "_ownerId_sendTime")

            // 常用：收藏列表按 createdAt 与过滤 messageType
            // 由于存在唯一索引 ownerId+chatId+messageId，createdAt/senderId 索引足够支撑列表排序与展示

            // 这里保留最小集合；如你后续遇到索引名冲突再调整命名策略

            BindIndex(CodingKeys.ownerId, CodingKeys.chatId, CodingKeys.messageId, namedWith: "_unique_favorite", isUnique: true)
        }
    }
}

