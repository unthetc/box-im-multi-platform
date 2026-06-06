// Core/Database/Entity/GroupMemberEntity.swift

import Foundation
import WCDBSwift

/// 群成员实体
final class GroupMemberEntity: TableCodable {
    static let tableName = "group_members"
    
    var id: Int64? = nil // 自增主键，使用 isAutoIncrement


    var groupId: Int64 = 0
    var userId: Int64 = 0
    var ownerId: Int64 = 0 // 当前登录用户ID


    var nickName: String = ""
    var headImage: String? = nil
    var remarkNickName: String? = nil
    var showNickName: String? = nil // 显示名称


    var isManager: Bool = false // 是否管理员


    var isMuted: Bool = false // 是否被禁言


    var online: Bool = false
    var quit: Bool = false // 是否已退出


    
    enum CodingKeys: String, CodingTableKey {
        typealias Root = GroupMemberEntity
        
        case id
        case groupId
        case userId
        case ownerId
        case nickName
        case headImage
        case remarkNickName
        case showNickName
        case isManager
        case isMuted
        case online
        case quit
        
        static var objectRelationalMapping = TableBinding(CodingKeys.self) {
            // 自增主键
            BindColumnConstraint(.id, isPrimary: true, isAutoIncrement: true)
            BindColumnConstraint(.nickName, isNotNull: true)
            // 唯一索引
            // 确保
            BindIndex(CodingKeys.groupId, CodingKeys.userId, CodingKeys.ownerId, namedWith: "_unique_member", isUnique: true)
            // 查询索引
            BindIndex(CodingKeys.ownerId, CodingKeys.groupId, namedWith: "_ownerId_groupId")
        }
    }
}
