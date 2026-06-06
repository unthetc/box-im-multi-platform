// Feature/Chat/Data/Model/MessageModels.swift

import Foundation

/// 发送消息响应
struct SendMessageResponse: Codable {
    let id: Int64
    let sendTime: Int64
    let status: Int
    let content: String? // 服务器可能返回处理后的内容


    let quoteMessage: QuoteMessage? // 引用消息


}

/// 引用消息
struct QuoteMessage: Codable {
    let id: Int64
    let sendId: Int64
    let sendNickName: String?
    let type: Int
    let content: String
    let sendTime: Int64?
    let status: Int? // 消息状态，用于判断是否已撤回


    
    /// 是否已撤回
    var isRecalled: Bool {
        return status == MessageStatus.recall.rawValue
    }
}

/// 离线消息响应
typealias OfflineMessageResponse = WsMessageData
