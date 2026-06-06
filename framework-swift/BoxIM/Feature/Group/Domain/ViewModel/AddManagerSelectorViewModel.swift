// Feature/Group/Domain/ViewModel/AddManagerSelectorViewModel.swift

import Foundation
import Combine

@MainActor
final class AddManagerSelectorViewModel: ObservableObject {
    let groupId: Int64
    let existingManagerIds: Set<Int64>

    @Published var members: [GroupMemberDisplay] = []
    @Published var selectedUserIds: Set<Int64> = []
    @Published var isLoading: Bool = false

    private let groupRepository: GroupRepository
    private let groupDAO: GroupDAO
    private let tokenManager: TokenManager

    init(
        groupId: Int64,
        existingManagerIds: Set<Int64>,
        groupRepository: GroupRepository,
        groupDAO: GroupDAO,
        tokenManager: TokenManager
    ) {
        self.groupId = groupId
        self.existingManagerIds = existingManagerIds
        self.groupRepository = groupRepository
        self.groupDAO = groupDAO
        self.tokenManager = tokenManager
    }

    func loadMembers() {
        let ownerId = tokenManager.userId ?? 0

        do {
            let groupMembers = try groupDAO.getGroupMembers(groupId, ownerId: ownerId)
            let group = try? groupDAO.getGroupById(groupId, ownerId: ownerId)
            let groupOwnerId = group?.creatorId ?? 0

            let hideIds = Set([groupOwnerId]).union(existingManagerIds)

            self.members = groupMembers
                .filter { !hideIds.contains($0.userId) }
                .map { member in
                    GroupMemberDisplay(
                        id: member.userId,
                        userId: member.userId,
                        showNickName: member.showNickName ?? member.remarkNickName ?? member.nickName,
                        headImage: member.headImage,
                        isManager: member.isManager,
                        online: member.online,
                        isMuted: member.isMuted
                    )
                }
        } catch {
        }
    }

    func toggleSelection(_ userId: Int64) {
        if selectedUserIds.contains(userId) {
            selectedUserIds.remove(userId)
        } else {
            selectedUserIds.insert(userId)
        }
    }
}
