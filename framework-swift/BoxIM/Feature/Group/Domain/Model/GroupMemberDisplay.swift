// Feature/Group/Domain/Model/GroupMemberDisplay.swift

import Foundation

/// 群成员展示用结构
struct GroupMemberDisplay: Identifiable {
    let id: Int64
    let userId: Int64
    let showNickName: String
    let headImage: String?
    let isManager: Bool
    var online: Bool = false
    var isMuted: Bool = false
}


extension Array where Element == GroupMemberDisplay {
    /// - Parameter groupOwnerId: 群主 userId；未知时可传 `-1`
    func sortedByGroupRole(ownerId groupOwnerId: Int64) -> [GroupMemberDisplay] {
        func tier(_ m: GroupMemberDisplay) -> Int {
            if m.userId == groupOwnerId { return 0 }
            if m.isManager { return 1 }
            return 2
        }
        return sorted { m1, m2 in
            let t1 = tier(m1)
            let t2 = tier(m2)
            if t1 != t2 { return t1 < t2 }
            let c = m1.showNickName.localizedStandardCompare(m2.showNickName)
            if c != .orderedSame { return c == .orderedAscending }
            return m1.userId < m2.userId
        }
    }
}
