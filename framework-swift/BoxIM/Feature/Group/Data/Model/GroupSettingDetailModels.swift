// Feature/Group/Data/Model/GroupSettingDetailModels.swift

import Foundation

struct GroupDetailResponse: Codable {
    let id: Int64
    let name: String
    let headImage: String?
    let ownerId: Int64
    let members: [GroupMemberInfo]?
}

struct GroupMemberInfo: Codable, Identifiable {
    let id: Int64
    let groupId: Int64
    let userId: Int64
    let nickName: String?
    let showNickName: String?
    let headImage: String?
    let role: Int?
    let online: Bool?

    var displayName: String {
        if let showNickName = showNickName, !showNickName.isEmpty {
            return showNickName
        }
        if let nickName = nickName, !nickName.isEmpty {
            return nickName
        }
        return String(format: L("user_with_id"), userId)
    }
}
