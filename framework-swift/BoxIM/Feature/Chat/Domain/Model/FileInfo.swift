// Feature/Chat/Domain/Model/FileInfo.swift

import Foundation

struct FileInfo: Identifiable {
    let id = UUID()
    let messageId: Int64
    let name: String
    let size: Int64
    let url: String?
    let sendTime: Int64
}
