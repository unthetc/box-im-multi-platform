import Foundation
import Combine

/// 群聊上下文：群角色/成员缓存/置顶消息相关的“数据获取与计算”抽离
final class GroupChatContextService {
    struct LocalRoleSnapshot {
        let isOwner: Bool
        let isQuit: Bool
        let isManager: Bool
        let activeMemberCount: Int
        let activeMembers: [GroupMemberEntity]
        let allMembersIncludingQuit: [GroupMemberEntity]
    }

    func loadLocalRoleSnapshot(groupId: Int64, currentUserId: Int64) -> LocalRoleSnapshot? {
        guard let groupRepository = AppContainer.shared.resolve(GroupRepository.self) else { return nil }

        let group = try? groupRepository.getGroupById(groupId)
        let isOwner = group?.creatorId == currentUserId
        let isQuit = group?.quit ?? false

        let activeMembers = (try? groupRepository.getGroupMembers(groupId: groupId)) ?? []
        let activeMemberCount = activeMembers.count
        let isManager = activeMembers.first(where: { $0.userId == currentUserId })?.isManager ?? false

        let allMembersIncludingQuit = (try? groupRepository.getGroupMembersIncludingQuit(groupId: groupId)) ?? []

        return LocalRoleSnapshot(
            isOwner: isOwner,
            isQuit: isQuit,
            isManager: isManager,
            activeMemberCount: activeMemberCount,
            activeMembers: activeMembers,
            allMembersIncludingQuit: allMembersIncludingQuit
        )
    }

    func buildAvatarMap(members: [GroupMemberEntity]) -> [Int64: String] {
        var avatarMap: [Int64: String] = [:]
        for member in members {
            if let headImage = member.headImage, !headImage.isEmpty {
                avatarMap[member.userId] = headImage
            }
        }

        // 群成员表头像为空时，用本地好友表补齐
        if let friendRepo = AppContainer.shared.resolve(FriendRepository.self) {
            for member in members {
                let uid = member.userId
                let existing = avatarMap[uid] ?? ""
                if existing.isEmpty {
                    if let friend = try? friendRepo.getFriendById(uid),
                       let h = friend.headImage, !h.isEmpty {
                        avatarMap[uid] = h
                    }
                }
            }
        }

        return avatarMap
    }

    /// 性能优化：当上层已持有“好友头像回退表”时，避免对每个成员做 DB 查询
    func buildAvatarMap(
        members: [GroupMemberEntity],
        friendAvatarFallbackByUserId: [Int64: String]
    ) -> [Int64: String] {
        var avatarMap: [Int64: String] = [:]
        avatarMap.reserveCapacity(members.count)

        for member in members {
            if let headImage = member.headImage, !headImage.isEmpty {
                avatarMap[member.userId] = headImage
            }
        }

        if !friendAvatarFallbackByUserId.isEmpty {
            for member in members {
                let uid = member.userId
                let existing = avatarMap[uid] ?? ""
                if existing.isEmpty, let h = friendAvatarFallbackByUserId[uid], !h.isEmpty {
                    avatarMap[uid] = h
                }
            }
        }

        return avatarMap
    }

    func buildDisplayNameMap(members: [GroupMemberEntity]) -> [Int64: String] {
        var nameMap: [Int64: String] = [:]
        for member in members {
            let remark = (member.remarkNickName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let groupNick = (member.showNickName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let userNick = member.nickName.trimmingCharacters(in: .whitespacesAndNewlines)

            let displayName = !remark.isEmpty ? remark : (!groupNick.isEmpty ? groupNick : userNick)
            if !displayName.isEmpty {
                nameMap[member.userId] = displayName
            }
        }
        return nameMap
    }

    func syncGroupMembers(groupId: Int64) -> AnyPublisher<[GroupMemberEntity], Error>? {
        guard let groupRepository = AppContainer.shared.resolve(GroupRepository.self) else { return nil }
        return groupRepository.syncGroupMembers(groupId: groupId).eraseToAnyPublisher()
    }

    func getGroupMembersIncludingQuit(groupId: Int64) -> [GroupMemberEntity] {
        guard let groupRepository = AppContainer.shared.resolve(GroupRepository.self) else { return [] }
        return (try? groupRepository.getGroupMembersIncludingQuit(groupId: groupId)) ?? []
    }

    func getGroupTopMessageId(groupId: Int64) -> AnyPublisher<Int64?, Error>? {
        guard let groupRepository = AppContainer.shared.resolve(GroupRepository.self) else { return nil }
        return groupRepository.getGroupTopMessageId(groupId).eraseToAnyPublisher()
    }
}

