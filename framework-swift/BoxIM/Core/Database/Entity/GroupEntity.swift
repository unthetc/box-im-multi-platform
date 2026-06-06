// Core/Database/Entity/GroupEntity.swift

import Foundation
import WCDBSwift

/// 群组实体
final class GroupEntity: TableCodable {
    static let tableName = "groups"
    
    var id: Int64 = 0
    var ownerId: Int64 = 0 // 当前登录用户ID


    var name: String = ""
    var headImage: String? = nil
    var headImageThumb: String? = nil
    var creatorId: Int64 = 0 // 群主ID


    var notice: String? = nil // 群公告


    var remarkGroupName: String? = nil
    var isDnd: Bool = false // 免打扰


    var isTop: Bool = false // 置顶


    var isMuted: Bool = false // 我是否被禁言


    var isAllMuted: Bool = false // 全员禁言


    var isAllowInvite: Bool = true // 允许普通成员邀请好友


    var isAllowShareCard: Bool = true // 允许普通成员分享名片


    var quit: Bool = false // 是否已退出


    var dissolve: Bool = false // 群聊是否已解散


    var isBanned: Bool = false // 群聊是否被封禁


    var reason: String? = nil // 封禁原因


    var memberCount: Int = 0 // 成员数


    
    // - Computed Properties
    
    /// 优先显示备注名，其次显示群名，如果都为空则显示默认值
    var showGroupName: String {
        if let remark = remarkGroupName, !remark.isEmpty {
            return remark
        }
        if !name.isEmpty {
            return name
        }
        // 如果 name 也为空，返回默认值
        return "群聊 \(id)"
    }
    
    enum CodingKeys: String, CodingTableKey {
        typealias Root = GroupEntity
        
        case id
        case ownerId
        case name
        case headImage
        case headImageThumb
        case creatorId
        case notice
        case remarkGroupName
        case isDnd
        case isTop
        case isMuted
        case isAllMuted
        case isAllowInvite
        case isAllowShareCard
        case quit
        case dissolve
        case isBanned
        case reason
        case memberCount
        
        static var objectRelationalMapping = TableBinding(CodingKeys.self) {
            BindColumnConstraint(.id, isPrimary: true)
            BindColumnConstraint(.ownerId, isNotNull: true)
            BindColumnConstraint(.name, isNotNull: true)
            BindColumnConstraint(.creatorId, isNotNull: true)
            // 唯一索引
            BindIndex(CodingKeys.id, CodingKeys.ownerId, namedWith: "_id_ownerId", isUnique: true)
        }
    }
}
