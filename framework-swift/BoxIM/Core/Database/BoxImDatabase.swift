// Core/Database/BoxImDatabase.swift

import Foundation
import WCDBSwift

/// 数据库
final class BoxImDatabase {
    static let shared = BoxImDatabase()
    
    private let database: Database
    
    private init() {
        // 数据库路径
        let dbPath = FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)
            .first!
            .appendingPathComponent("boxim.db")
            .path
        
        database = Database(at: dbPath)
        
        // 创建表
        createTables()
    }
    
    // - Create Tables
    
    private func createTables() {
        do {
            try database.create(table: MessageEntity.tableName, of: MessageEntity.self)
            try database.create(table: ChatEntity.tableName, of: ChatEntity.self)
            try database.create(table: DraftEntity.tableName, of: DraftEntity.self)
            try database.create(table: FavoriteEntity.tableName, of: FavoriteEntity.self)
            try database.create(table: FriendEntity.tableName, of: FriendEntity.self)
            try database.create(table: FriendRequestEntity.tableName, of: FriendRequestEntity.self)
            try database.create(table: GroupEntity.tableName, of: GroupEntity.self)
            try database.create(table: GroupMemberEntity.tableName, of: GroupMemberEntity.self)
        } catch {
            #if DEBUG
            print("[Database] Create tables error: \(error)")
            #endif
        }
    }
    
    // - Database Access
    
    var db: Database {
        return database
    }
    
    // - DAO Access
    
    lazy var messageDAO: MessageDAO = {
        MessageDAO(database: database)
    }()
    
    lazy var chatDAO: ChatDAO = {
        ChatDAO(database: database)
    }()
    
    lazy var draftDAO: DraftDAO = {
        DraftDAO(database: database)
    }()

    lazy var favoriteDAO: FavoriteDAO = {
        FavoriteDAO(database: database)
    }()

    lazy var friendDAO: FriendDAO = {
        FriendDAO(database: database)
    }()
    
    lazy var groupDAO: GroupDAO = {
        GroupDAO(database: database)
    }()
    
    lazy var friendRequestDAO: FriendRequestDAO = {
        FriendRequestDAO(database: database)
    }()
    
    // - Clean Database
    
    /// 清理数据库
    func cleanDatabase(ownerId: Int64) {
        do {
            try database.delete(fromTable: MessageEntity.tableName,
                               where: MessageEntity.Properties.ownerId == ownerId)
            try database.delete(fromTable: ChatEntity.tableName,
                               where: ChatEntity.Properties.ownerId == ownerId)
            try database.delete(fromTable: DraftEntity.tableName,
                               where: DraftEntity.Properties.ownerId == ownerId)
            try database.delete(fromTable: FavoriteEntity.tableName,
                               where: FavoriteEntity.Properties.ownerId == ownerId)
            try database.delete(fromTable: FriendEntity.tableName,
                               where: FriendEntity.Properties.ownerId == ownerId)
            try database.delete(fromTable: FriendRequestEntity.tableName,
                               where: FriendRequestEntity.Properties.ownerId == ownerId)
            try database.delete(fromTable: GroupEntity.tableName,
                               where: GroupEntity.Properties.ownerId == ownerId)
            try database.delete(fromTable: GroupMemberEntity.tableName,
                               where: GroupMemberEntity.Properties.ownerId == ownerId)
        } catch {
            #if DEBUG
            print("[Database] Clean database error: \(error)")
            #endif
        }
    }
}
