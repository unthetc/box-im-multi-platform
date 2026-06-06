// Core/Database/DAO/FriendRequestDAO.swift

import Foundation
import WCDBSwift

/// 好友申请 DAO
final class FriendRequestDAO {
    private let database: Database
    
    init(database: Database) {
        self.database = database
    }
    
    
    /// 获取所有申请
    func getAllRequests(ownerId: Int64) throws -> [FriendRequestEntity] {
        return try database.getObjects(
            on: FriendRequestEntity.Properties.all,
            fromTable: FriendRequestEntity.tableName,
            where: FriendRequestEntity.Properties.ownerId == ownerId,
            orderBy: [FriendRequestEntity.Properties.createTime.order(.descending)]
        )
    }
    
    /// 获取待处理申请数量
    func getPendingCount(ownerId: Int64) throws -> Int {
        let result: Value? = try database.getValue(
            on: FriendRequestEntity.Properties.id.count(),
            fromTable: FriendRequestEntity.tableName,
            where: FriendRequestEntity.Properties.ownerId == ownerId &&
                   FriendRequestEntity.Properties.status == FriendRequestEntity.STATUS_PENDING
        )
        return Int(result?.int64Value ?? 0)
    }
    
    /// 根据 ID 获取申请
    func getRequestById(_ requestId: Int64, ownerId: Int64) throws -> FriendRequestEntity? {
        return try database.getObject(
            on: FriendRequestEntity.Properties.all,
            fromTable: FriendRequestEntity.tableName,
            where: FriendRequestEntity.Properties.id == requestId &&
                   FriendRequestEntity.Properties.ownerId == ownerId
        )
    }
    
    
    /// 插入申请
    func insertRequest(_ request: FriendRequestEntity) throws {
        try database.insertOrReplace(request, intoTable: FriendRequestEntity.tableName)
    }
    
    /// 批量插入申请
    func insertRequests(_ requests: [FriendRequestEntity]) throws {
        try database.insertOrReplace(requests, intoTable: FriendRequestEntity.tableName)
    }
    
    
    /// 更新申请
    func updateRequest(_ request: FriendRequestEntity) throws {
        try database.update(
            table: FriendRequestEntity.tableName,
            on: FriendRequestEntity.Properties.all,
            with: request,
            where: FriendRequestEntity.Properties.id == request.id &&
                   FriendRequestEntity.Properties.ownerId == request.ownerId
        )
    }
    
    /// 更新申请状态
    func updateRequestStatus(_ requestId: Int64, ownerId: Int64, status: Int) throws {
        try database.update(
            table: FriendRequestEntity.tableName,
            on: FriendRequestEntity.Properties.status,
            with: status,
            where: FriendRequestEntity.Properties.id == requestId &&
                   FriendRequestEntity.Properties.ownerId == ownerId
        )
    }
    
    
    /// 删除申请
    func deleteRequest(_ requestId: Int64, ownerId: Int64) throws {
        try database.delete(
            fromTable: FriendRequestEntity.tableName,
            where: FriendRequestEntity.Properties.id == requestId &&
                   FriendRequestEntity.Properties.ownerId == ownerId
        )
    }
    
    
    /// 清空当前用户的所有申请
    func clearAllByOwner(_ ownerId: Int64) throws {
        try database.delete(
            fromTable: FriendRequestEntity.tableName,
            where: FriendRequestEntity.Properties.ownerId == ownerId
        )
    }
}
