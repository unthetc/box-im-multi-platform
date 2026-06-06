// Core/Database/DAO/GroupDAO.swift

import Foundation
import WCDBSwift

/// 群组 DAO
final class GroupDAO {
    private let database: Database
    
    init(database: Database) {
        self.database = database
    }
    
    // - Group Query
    
    /// 获取所有群组
    func getAllGroups(ownerId: Int64) throws -> [GroupEntity] {
        return try database.getObjects(
            on: GroupEntity.Properties.all,
            fromTable: GroupEntity.tableName,
            where: GroupEntity.Properties.ownerId == ownerId &&
                   GroupEntity.Properties.quit == false,
            orderBy: [GroupEntity.Properties.name.order(.ascending)]
        )
    }
    
    /// 根据 ID 获取群组
    func getGroupById(_ groupId: Int64, ownerId: Int64) throws -> GroupEntity? {
        return try database.getObject(
            on: GroupEntity.Properties.all,
            fromTable: GroupEntity.tableName,
            where: GroupEntity.Properties.id == groupId &&
                   GroupEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 搜索群组
    func searchGroups(ownerId: Int64, keyword: String) throws -> [GroupEntity] {
        return try database.getObjects(
            on: GroupEntity.Properties.all,
            fromTable: GroupEntity.tableName,
            where: GroupEntity.Properties.ownerId == ownerId &&
                   GroupEntity.Properties.quit == false &&
                   (GroupEntity.Properties.name.like("%\(keyword)%") ||
                    GroupEntity.Properties.remarkGroupName.like("%\(keyword)%")),
            orderBy: [GroupEntity.Properties.name.order(.ascending)]
        )
    }
    
    // - Group Insert/Update
    
    /// 插入或更新群组
    func insertGroup(_ group: GroupEntity) throws {
        try database.insertOrReplace(group, intoTable: GroupEntity.tableName)
    }
    
    /// 批量插入群组
    func insertGroups(_ groups: [GroupEntity]) throws {
        try database.insertOrReplace(groups, intoTable: GroupEntity.tableName)
    }
    
    /// 更新群组
    func updateGroup(_ group: GroupEntity) throws {
        try database.update(
            table: GroupEntity.tableName,
            on: GroupEntity.Properties.all,
            with: group,
            where: GroupEntity.Properties.id == group.id &&
                   GroupEntity.Properties.ownerId == group.ownerId
        )
    }
    
    /// 更新群备注名
    func updateRemark(_ groupId: Int64, ownerId: Int64, remark: String?) throws {
        try database.update(
            table: GroupEntity.tableName,
            on: GroupEntity.Properties.remarkGroupName,
            with: remark,
            where: GroupEntity.Properties.id == groupId &&
                   GroupEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 设置置顶
    func setTop(_ groupId: Int64, ownerId: Int64, isTop: Bool) throws {
        try database.update(
            table: GroupEntity.tableName,
            on: GroupEntity.Properties.isTop,
            with: isTop,
            where: GroupEntity.Properties.id == groupId &&
                   GroupEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 设置免打扰
    func setDnd(_ groupId: Int64, ownerId: Int64, isDnd: Bool) throws {
        try database.update(
            table: GroupEntity.tableName,
            on: GroupEntity.Properties.isDnd,
            with: isDnd,
            where: GroupEntity.Properties.id == groupId &&
                   GroupEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 退出群组
    func quitGroup(_ groupId: Int64, ownerId: Int64) throws {
        try database.update(
            table: GroupEntity.tableName,
            on: GroupEntity.Properties.quit,
            with: true,
            where: GroupEntity.Properties.id == groupId &&
                   GroupEntity.Properties.ownerId == ownerId
        )
    }
    
    // - Member Query
    
    /// 获取群成员列表
    func getGroupMembers(_ groupId: Int64, ownerId: Int64) throws -> [GroupMemberEntity] {
        return try database.getObjects(
            on: GroupMemberEntity.Properties.all,
            fromTable: GroupMemberEntity.tableName,
            where: GroupMemberEntity.Properties.groupId == groupId &&
                   GroupMemberEntity.Properties.ownerId == ownerId &&
                   GroupMemberEntity.Properties.quit == false,
            orderBy: [
                GroupMemberEntity.Properties.isManager.order(.descending),
                GroupMemberEntity.Properties.nickName.order(.ascending)
            ]
        )
    }
    
    /// 获取群成员— `group.members`，用于聊天消息/记录中的发送者头像
    func getGroupMembersIncludingQuit(_ groupId: Int64, ownerId: Int64) throws -> [GroupMemberEntity] {
        return try database.getObjects(
            on: GroupMemberEntity.Properties.all,
            fromTable: GroupMemberEntity.tableName,
            where: GroupMemberEntity.Properties.groupId == groupId &&
                   GroupMemberEntity.Properties.ownerId == ownerId,
            orderBy: [
                GroupMemberEntity.Properties.isManager.order(.descending),
                GroupMemberEntity.Properties.nickName.order(.ascending)
            ]
        )
    }
    
    /// 获取群成员
    func getGroupMember(_ groupId: Int64, userId: Int64, ownerId: Int64) throws -> GroupMemberEntity? {
        return try database.getObject(
            on: GroupMemberEntity.Properties.all,
            fromTable: GroupMemberEntity.tableName,
            where: GroupMemberEntity.Properties.groupId == groupId &&
                   GroupMemberEntity.Properties.userId == userId &&
                   GroupMemberEntity.Properties.ownerId == ownerId
        )
    }
    
    // - Member Insert/Update
    
    /// 插入群成员
    func insertGroupMember(_ member: GroupMemberEntity) throws {
        try database.insertOrReplace(member, intoTable: GroupMemberEntity.tableName)
    }
    
    /// 批量插入群成员
    func insertGroupMembers(_ members: [GroupMemberEntity]) throws {
        try database.insertOrReplace(members, intoTable: GroupMemberEntity.tableName)
    }
    
    /// 更新群成员
    func updateGroupMember(_ member: GroupMemberEntity) throws {
        try database.update(
            table: GroupMemberEntity.tableName,
            on: GroupMemberEntity.Properties.all,
            with: member,
            where: GroupMemberEntity.Properties.groupId == member.groupId &&
                   GroupMemberEntity.Properties.userId == member.userId &&
                   GroupMemberEntity.Properties.ownerId == member.ownerId
        )
    }
    
    /// 删除群成员
    func deleteGroupMember(_ groupId: Int64, userId: Int64, ownerId: Int64) throws {
        try database.delete(
            fromTable: GroupMemberEntity.tableName,
            where: GroupMemberEntity.Properties.groupId == groupId &&
                   GroupMemberEntity.Properties.userId == userId &&
                   GroupMemberEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 删除群的所有成员
    func deleteAllGroupMembers(_ groupId: Int64, ownerId: Int64) throws {
        try database.delete(
            fromTable: GroupMemberEntity.tableName,
            where: GroupMemberEntity.Properties.groupId == groupId &&
                   GroupMemberEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 删除群
    func deleteGroup(_ groupId: Int64, ownerId: Int64) throws {
        // 先删除群成员
        try deleteAllGroupMembers(groupId, ownerId: ownerId)
        // 再删除群
        try database.delete(
            fromTable: GroupEntity.tableName,
            where: GroupEntity.Properties.id == groupId &&
                   GroupEntity.Properties.ownerId == ownerId
        )
    }
    
    /// 标记群为已退出
    func markGroupQuit(_ groupId: Int64, ownerId: Int64) throws {
        try database.update(
            table: GroupEntity.tableName,
            on: GroupEntity.Properties.quit,
            with: true,
            where: GroupEntity.Properties.id == groupId &&
                   GroupEntity.Properties.ownerId == ownerId
        )
    }
    
    
    /// 清空当前用户的所有群组
    func clearAllByOwner(_ ownerId: Int64) throws {
        try database.delete(
            fromTable: GroupEntity.tableName,
            where: GroupEntity.Properties.ownerId == ownerId
        )
        try database.delete(
            fromTable: GroupMemberEntity.tableName,
            where: GroupMemberEntity.Properties.ownerId == ownerId
        )
    }
}
