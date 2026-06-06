// Feature/Friend/Domain/Model/SearchUserResult.swift

import Foundation

struct SearchUserResult: Codable {
    let id: Int64
    let userName: String
    let nickName: String?
    let headImage: String?
    let sex: Int?
    let signature: String?
    let isBanned: Bool?
    let status: Int?
    let deleted: Bool?
}
