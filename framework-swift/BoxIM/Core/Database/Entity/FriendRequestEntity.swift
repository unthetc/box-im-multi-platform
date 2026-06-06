// Core/Database/Entity/FriendRequestEntity.swift

import Foundation
import WCDBSwift

/// 好友申请实体
final class FriendRequestEntity: TableCodable {
    static let tableName = "friend_requests"
    
    var id: Int64 = 0
    var ownerId: Int64 = 0 // 当前登录用户ID


    var sendId: Int64 = 0 // 申请人ID


    var sendNickName: String = "" // 申请人昵称


    var sendHeadImage: String? = nil // 申请人头像


    var recvId: Int64 = 0 // 接收人ID


    var recvNickName: String? = nil // 接收人昵称


    var recvHeadImage: String? = nil // 接收人头像


    var remark: String? = nil // 申请备注


    var status: Int = 0
    var createTime: Int64 = 0
    
    /// 唯一标识符
    var uniqueId: String {
        return "\(id)_\(sendId)_\(recvId)"
    }
    
    enum CodingKeys: String, CodingTableKey {
        typealias Root = FriendRequestEntity
        
        case id
        case ownerId
        case sendId
        case sendNickName
        case sendHeadImage
        case recvId
        case recvNickName
        case recvHeadImage
        case remark
        case status
        case createTime
        
        static var objectRelationalMapping = TableBinding(CodingKeys.self) {
            BindColumnConstraint(.id, isPrimary: true)
            BindColumnConstraint(.ownerId, isNotNull: true)
            BindColumnConstraint(.sendId, isNotNull: true)
            BindColumnConstraint(.sendNickName, isNotNull: true)
            BindColumnConstraint(.recvId, isNotNull: true)
            BindColumnConstraint(.createTime, isNotNull: true)
            // 唯一索引
            BindIndex(CodingKeys.id, CodingKeys.ownerId, namedWith: "_id_ownerId", isUnique: true)
            // 查询索引
            BindIndex(CodingKeys.ownerId, CodingKeys.status, namedWith: "_ownerId_status")
        }
    }
    
    // - Status Constants
    
    static let STATUS_PENDING = 1
    static let STATUS_ACCEPTED = 2
    static let STATUS_REJECTED = 3
}
