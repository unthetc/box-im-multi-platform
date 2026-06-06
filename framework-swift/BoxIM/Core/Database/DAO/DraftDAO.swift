// Core/Database/DAO/DraftDAO.swift

import Foundation
import WCDBSwift

final class DraftDAO {
    private let database: Database

    init(database: Database) {
        self.database = database
    }

    func getDraft(chatId: String, ownerId: Int64) throws -> DraftEntity? {
        return try database.getObject(
            on: DraftEntity.Properties.all,
            fromTable: DraftEntity.tableName,
            where: DraftEntity.Properties.id == chatId &&
                DraftEntity.Properties.ownerId == ownerId
        )
    }

    func getAllDrafts(ownerId: Int64) throws -> [DraftEntity] {
        return try database.getObjects(
            on: DraftEntity.Properties.all,
            fromTable: DraftEntity.tableName,
            where: DraftEntity.Properties.ownerId == ownerId,
            orderBy: [DraftEntity.Properties.updateTime.order(.descending)]
        )
    }

    func upsertDraft(chatId: String, ownerId: Int64, content: String, updateTime: Int64) throws {
        let entity = DraftEntity()
        entity.id = chatId
        entity.ownerId = ownerId
        entity.content = content
        entity.updateTime = updateTime
        try database.insertOrReplace(entity, intoTable: DraftEntity.tableName)
    }

    func deleteDraft(chatId: String, ownerId: Int64) throws {
        try database.delete(
            fromTable: DraftEntity.tableName,
            where: DraftEntity.Properties.id == chatId &&
                DraftEntity.Properties.ownerId == ownerId
        )
    }

    func clearAllByOwner(_ ownerId: Int64) throws {
        try database.delete(
            fromTable: DraftEntity.tableName,
            where: DraftEntity.Properties.ownerId == ownerId
        )
    }
}

