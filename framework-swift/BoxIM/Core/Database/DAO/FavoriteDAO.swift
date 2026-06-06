// Core/Database/DAO/FavoriteDAO.swift

import Foundation
import WCDBSwift

/// 收藏 DAO
final class FavoriteDAO {
    private let database: Database

    init(database: Database) {
        self.database = database
    }


    /// 是否收藏
    func isFavorite(ownerId: Int64, chatId: String, messageId: Int64) throws -> Bool {
        let result: FavoriteEntity? = try database.getObject(
            on: FavoriteEntity.Properties.all,
            fromTable: FavoriteEntity.tableName,
            where: FavoriteEntity.Properties.ownerId == ownerId &&
                FavoriteEntity.Properties.chatId == chatId &&
                FavoriteEntity.Properties.messageId == messageId
        )
        return result != nil
    }

    /// 获取全部收藏
    func getAllFavorites(ownerId: Int64, limit: Int = 500) throws -> [FavoriteEntity] {
        return try database.getObjects(
            on: FavoriteEntity.Properties.all,
            fromTable: FavoriteEntity.tableName,
            where: FavoriteEntity.Properties.ownerId == ownerId,
            orderBy: [
                FavoriteEntity.Properties.createdAt.order(.descending)
            ],
            limit: limit
        )
    }

    // - Insert/Update

    /// 添加收藏：建议先调用 `isFavorite` 做幂等保护；内部执行 replace 保证一致性
    func addFavorite(
        ownerId: Int64,
        chatId: String,
        messageId: Int64,
        sourceMessageType: Int,
        preview: String,
        messageContent: String,
        localPath: String?,
        sendId: Int64,
        sendTime: Int64,
        status: Int,
        createdAt: Int64
    ) throws {
        let entity = FavoriteEntity()
        entity.ownerId = ownerId
        entity.chatId = chatId
        entity.messageId = messageId
        entity.sourceMessageType = sourceMessageType
        entity.preview = preview
        entity.messageContent = messageContent
        entity.localPath = localPath
        entity.sendId = sendId
        entity.sendTime = sendTime
        entity.status = status
        entity.createdAt = createdAt

        // 由于存在唯一索引，insertOrReplace 可直接保证去重与更新
        try database.insertOrReplace(entity, intoTable: FavoriteEntity.tableName)
    }

    /// 移除收藏
    func removeFavorite(ownerId: Int64, chatId: String, messageId: Int64) throws {
        try database.delete(
            fromTable: FavoriteEntity.tableName,
            where: FavoriteEntity.Properties.ownerId == ownerId &&
                FavoriteEntity.Properties.chatId == chatId &&
                FavoriteEntity.Properties.messageId == messageId
        )
    }
}

