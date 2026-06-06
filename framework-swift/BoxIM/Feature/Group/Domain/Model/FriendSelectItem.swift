// Feature/Group/Domain/Model/FriendSelectItem.swift

import Foundation

struct FriendSelectItem: Identifiable {
    let id: Int64
    let friend: FriendEntity
    let isGroupMember: Bool
    let isChecked: Bool

    init(friend: FriendEntity, isGroupMember: Bool, isChecked: Bool) {
        self.id = friend.id
        self.friend = friend
        self.isGroupMember = isGroupMember
        self.isChecked = isChecked
    }
}
