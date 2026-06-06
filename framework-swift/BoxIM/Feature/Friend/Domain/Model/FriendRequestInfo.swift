// Feature/Friend/Domain/Model/FriendRequestInfo.swift

import Foundation

struct FriendRequestInfo: Codable {
    let id: Int64
    let sendId: Int64
    let receiveId: Int64
    let message: String?
    let status: Int
}
