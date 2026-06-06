// Core/Database/Entity/DraftEntity.swift

import Foundation
import WCDBSwift

/// 聊天草稿
final class DraftEntity: TableCodable {
    static let tableName = "drafts"

    /// chatId
    var id: String = ""
    /// 当前登录用户ID
    var ownerId: Int64 = 0
    /// 草稿内容
    var content: String = ""
    /// 更新时间
    var updateTime: Int64 = 0

    enum CodingKeys: String, CodingTableKey {
        typealias Root = DraftEntity

        case id
        case ownerId
        case content
        case updateTime

        static var objectRelationalMapping = TableBinding(CodingKeys.self) {
            BindColumnConstraint(.id, isPrimary: true)
            BindColumnConstraint(.ownerId, isNotNull: true)
            BindColumnConstraint(.content, isNotNull: true)
            BindColumnConstraint(.updateTime, isNotNull: true)
            BindIndex(CodingKeys.id, CodingKeys.ownerId, namedWith: "_id_ownerId", isUnique: true)
            BindIndex(CodingKeys.ownerId, namedWith: "_ownerId")
            BindIndex(CodingKeys.ownerId, CodingKeys.updateTime, namedWith: "_ownerId_updateTime")
        }
    }
}

