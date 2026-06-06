// Core/Database/Entity/MessageEntity.swift

import Foundation
import WCDBSwift

/// 消息实体
final class MessageEntity: TableCodable {
    static let tableName = "messages"
    
    var id: Int64 = 0
    var ownerId: Int64 = 0 // 当前登录用户ID


    var chatId: String = ""
    var tmpId: String? = nil // 临时ID


    var sendId: Int64 = 0
    var recvId: Int64? = nil
    var groupId: Int64? = nil
    var type: Int = 0
    var content: String = "" // 消息内容

    var sendTime: Int64 = 0
    var status: Int = 0 // 0-发送中 1-已发送 2-已送达 3-已读 4-失败


    var selfSend: Bool = false
    var receipt: Bool = false // 是否回执消息


    var readedCount: Int = 0 // 群消息已读人数


    var receiptOk: Bool = false // 回执消息是否全部已读


    var atUserIds: String? = nil // @用户列表 JSON数组


    var quoteMessageId: Int64? = nil // 引用消息ID


    var quoteMessageJson: String? = nil // 引用消息的完整数据

    var isDeleted: Bool = false // 软删除标记


    var localPath: String? = nil // 本地文件路径


    
    enum CodingKeys: String, CodingTableKey {
        typealias Root = MessageEntity
        
        case id
        case ownerId
        case chatId
        case tmpId
        case sendId
        case recvId
        case groupId
        case type
        case content
        case sendTime
        case status
        case selfSend
        case receipt
        case readedCount
        case receiptOk
        case atUserIds
        case quoteMessageId
        case quoteMessageJson
        case isDeleted
        case localPath
        
        static var objectRelationalMapping = TableBinding(CodingKeys.self) {
            BindColumnConstraint(.id, isPrimary: true)
            BindColumnConstraint(.ownerId, isNotNull: true)
            BindColumnConstraint(.chatId, isNotNull: true)
            BindColumnConstraint(.sendTime, isNotNull: true)
            // 唯一索引
            BindIndex(CodingKeys.id, CodingKeys.ownerId, namedWith: "_id_ownerId", isUnique: true)
            // 查询索引
            BindIndex(CodingKeys.ownerId, CodingKeys.chatId, CodingKeys.sendTime, namedWith: "_ownerId_chatId_sendTime")
            BindIndex(CodingKeys.ownerId, CodingKeys.chatId, CodingKeys.id, namedWith: "_ownerId_chatId_id")
            BindIndex(CodingKeys.sendId, namedWith: "_sendId")
            BindIndex(CodingKeys.type, namedWith: "_type")
            BindIndex(CodingKeys.status, namedWith: "_status")
        }
    }
    
    // - Status Constants
    
    static let STATUS_SENDING = 0
    static let STATUS_SENT = 1
    static let STATUS_DELIVERED = 2
    static let STATUS_READ = 3
    static let STATUS_FAILED = 4
}
