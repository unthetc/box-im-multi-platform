
import Foundation
import WCDBSwift

final class FriendDAO {
    private let database: Database
    
    init(database: Database) {
        self.database = database
    }
    
    
    /// 获取所有好友
    func getAllFriends(ownerId: Int64) throws -> [FriendEntity] {
        return try database.getObjects(
            on: FriendEntity.Properties.all,
            fromTable: FriendEntity.tableName,
            where: FriendEntity.Properties.ownerId == ownerId &&
                   FriendEntity.Properties.deleted == false,
            orderBy: [FriendEntity.Properties.nickName.order(.ascending)]
        )
    }
    
    /// 根据 ID 获取好友
    func getFriendById(_ friendId: Int64, ownerId: Int64) throws -> FriendEntity? {
        return try database.getObject(
            on: FriendEntity.Properties.all,
            fromTable: FriendEntity.tableName,
            where: FriendEntity.Properties.id == friendId &&
                   FriendEntity.Properties.ownerId == ownerId &&
                   FriendEntity.Properties.deleted == false
        )
    }
    
    /// 搜索好友
    func searchFriends(ownerId: Int64, keyword: String) throws -> [FriendEntity] {
        return try database.getObjects(
            on: FriendEntity.Properties.all,
            fromTable: FriendEntity.tableName,
            where: FriendEntity.Properties.ownerId == ownerId &&
                   FriendEntity.Properties.deleted == false &&
                   (FriendEntity.Properties.nickName.like("%\(keyword)%") ||
                    FriendEntity.Properties.remarkNickName.like("%\(keyword)%")),
            orderBy: [FriendEntity.Properties.nickName.order(.ascending)]
        )
    }
    
    
    /// 插入或更新好友
    func insertFriend(_ friend: FriendEntity) throws {
        try database.insertOrReplace(friend, intoTable: FriendEntity.tableName)
    }
    
    /// 批量插入好友
    func insertFriends(_ friends: [FriendEntity]) throws {
        try database.insertOrReplace(friends, intoTable: FriendEntity.tableName)
    }
    
    
    /// 更新好友
    func updateFriend(_ friend: FriendEntity) throws {
        try database.update(
            table: FriendEntity.tableName,
            on: FriendEntity.Properties.all,
            with: friend,
            where: FriendEntity.Properties.id == friend.id &&
                   FriendEntity.Properties.ownerId == friend.ownerId
        )
    }
    
    /// 更新好友备注
    func updateRemark(_ friendId: Int64, ownerId: Int64, remark: String?) throws {
        try database.update(
            table: FriendEntity.tableName,
            on: FriendEntity.Properties.remarkNickName,
            with: remark,
            where: FriendEntity.Properties.id == friendId &&
                   FriendEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 设置置顶
    func setTop(_ friendId: Int64, ownerId: Int64, isTop: Bool) throws {
        try database.update(
            table: FriendEntity.tableName,
            on: FriendEntity.Properties.isTop,
            with: isTop,
            where: FriendEntity.Properties.id == friendId &&
                   FriendEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 设置免打扰
    func setDnd(_ friendId: Int64, ownerId: Int64, isDnd: Bool) throws {
        try database.update(
            table: FriendEntity.tableName,
            on: FriendEntity.Properties.isDnd,
            with: isDnd,
            where: FriendEntity.Properties.id == friendId &&
                   FriendEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 更新在线状态
    func updateOnlineStatus(_ friendId: Int64, ownerId: Int64, online: Bool) throws {
        try database.update(
            table: FriendEntity.tableName,
            on: FriendEntity.Properties.online,
            with: online,
            where: FriendEntity.Properties.id == friendId &&
                   FriendEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 删除好友
    func deleteFriend(_ friendId: Int64, ownerId: Int64) throws {
        try database.update(
            table: FriendEntity.tableName,
            on: FriendEntity.Properties.deleted,
            with: true,
            where: FriendEntity.Properties.id == friendId &&
                   FriendEntity.Properties.ownerId == ownerId
        )
    }
    
    
    /// 清空当前用户的所有好友
    func clearAllByOwner(_ ownerId: Int64) throws {
        try database.delete(
            fromTable: FriendEntity.tableName,
            where: FriendEntity.Properties.ownerId == ownerId
        )
    }
}
