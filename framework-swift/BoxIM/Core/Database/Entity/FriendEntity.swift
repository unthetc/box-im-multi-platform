// Core/Database/Entity/FriendEntity.swift

import Foundation
import WCDBSwift

/// 好友实体
final class FriendEntity: TableCodable {
    static let tableName = "friends"
    
    var id: Int64 = 0 // 好友的用户ID


    var ownerId: Int64 = 0 // 当前登录用户ID


    var nickName: String = ""
    var headImage: String? = nil
    var remarkNickName: String? = nil
    var online: Bool = false
    var isDnd: Bool = false
    var isTop: Bool = false
    var companyName: String? = nil // 公司名称


    var deleted: Bool = false
    
    /// 显示名称- Friend.showName
    var showName: String {
        if let remark = remarkNickName, !remark.isEmpty {
            return remark
        }
        if !nickName.isEmpty {
            return nickName
        }
        return "用户\(id)"
    }
    
    enum CodingKeys: String, CodingTableKey {
        typealias Root = FriendEntity
        
        case id
        case ownerId
        case nickName
        case headImage
        case remarkNickName
        case online
        case isDnd
        case isTop
        case companyName
        case deleted
        
        static var objectRelationalMapping = TableBinding(CodingKeys.self) {
            BindColumnConstraint(.id, isPrimary: true)
            BindColumnConstraint(.ownerId, isNotNull: true)
            BindColumnConstraint(.nickName, isNotNull: true)
            // 唯一索引
            BindIndex(CodingKeys.id, CodingKeys.ownerId, namedWith: "_id_ownerId", isUnique: true)
        }
    }
}
