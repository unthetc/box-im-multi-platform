// Feature/Chat/Data/Model/SystemMessageModels.swift

import Foundation

/// 系统消息
struct SystemMessage: Identifiable, Equatable {
    let id: Int64
    let title: String
    let coverUrl: String?
    let intro: String
    let sendTime: Int64
}

/// 系统消息内容响应
struct SystemMessageContentResponse: Codable {
    let contentType: Int // 0: 富文本, 1: 外部链接


    let richText: String? // Base64 编码的富文本 HTML


    let externLink: String? // 外部链接 URL


}
