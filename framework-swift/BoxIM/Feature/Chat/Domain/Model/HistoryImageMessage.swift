// Feature/Chat/Domain/Model/HistoryImageMessage.swift

import Foundation

struct HistoryImageMessage: Identifiable {
    let id: Int64
    let type: Int
    let originUrl: String?
    let thumbUrl: String?
    let coverUrl: String?
    let videoUrl: String?
    let localPath: String?
    let sendTime: Int64
}
