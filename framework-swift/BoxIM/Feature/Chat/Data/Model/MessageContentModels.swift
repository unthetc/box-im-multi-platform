// Feature/Chat/Data/Model/MessageContentModels.swift

import Foundation

/// 图片消息内容
struct ImageJsonContent: Codable {
    let originUrl: String?
    let thumbUrl: String?
    let url: String?
    let width: Int?
    let height: Int?
}

/// 语音消息内容
struct VoiceJsonContent: Codable {
    let url: String?
    let duration: Int
}

/// 视频消息内容
struct VideoJsonContent: Codable {
    let videoUrl: String?
    let coverUrl: String?
    let duration: Int?
}

/// 文件消息内容
struct FileJsonContent: Codable {
    let url: String?
    let name: String?
    let size: Int64
}
