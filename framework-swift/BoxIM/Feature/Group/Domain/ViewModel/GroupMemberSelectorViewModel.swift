
import Foundation
import Combine

@MainActor
final class GroupMemberSelectorViewModel: ObservableObject {
    let groupId: Int64
    let action: GroupMemberSelectorAction

    @Published var members: [GroupMemberDisplay] = []
    @Published var selectedUserIds: Set<Int64> = []
    @Published var isLoading: Bool = false

    private let groupRepository: GroupRepository
    private let groupDAO: GroupDAO
    private let tokenManager: TokenManager
    private var cancellables = Set<AnyCancellable>()

    init(
        groupId: Int64,
        action: GroupMemberSelectorAction,
        groupRepository: GroupRepository,
        groupDAO: GroupDAO,
        tokenManager: TokenManager
    ) {
        self.groupId = groupId
        self.action = action
        self.groupRepository = groupRepository
        self.groupDAO = groupDAO
        self.tokenManager = tokenManager
    }

    func loadMembers() {
        let ownerId = tokenManager.userId ?? 0

        do {
            let groupMembers = try groupDAO.getGroupMembers(groupId, ownerId: ownerId)
            prepareMembers(groupMembers, ownerId: ownerId)

            groupRepository.syncGroupMembers(groupId: groupId)
                .receive(on: DispatchQueue.main)
                .sink(
                    receiveCompletion: { [weak self] completion in
                        self?.isLoading = false
                        if case .failure = completion {
                        }
                    },
                    receiveValue: { [weak self] updatedMembers in
                        guard let self = self else { return }
                        self.prepareMembers(updatedMembers, ownerId: ownerId)
                    }
                )
                .store(in: &cancellables)
        } catch {
            isLoading = true
            groupRepository.syncGroupMembers(groupId: groupId)
                .receive(on: DispatchQueue.main)
                .sink(
                    receiveCompletion: { [weak self] completion in
                        self?.isLoading = false
                    },
                    receiveValue: { [weak self] groupMembers in
                        guard let self = self else { return }
                        self.prepareMembers(groupMembers, ownerId: ownerId)
                    }
                )
                .store(in: &cancellables)
        }
    }

    private func prepareMembers(_ groupMembers: [GroupMemberEntity], ownerId: Int64) {
        let currentUserId = ownerId

        var filteredMembers: [GroupMemberEntity] = []

        let group = try? groupDAO.getGroupById(groupId, ownerId: ownerId)
        let groupOwnerId = group?.creatorId ?? 0

        switch action {
        case .remove:
            var hideIds: Set<Int64> = [currentUserId, groupOwnerId]
            if groupOwnerId != currentUserId {
                let managerIds = groupMembers.filter { $0.isManager }.map { $0.userId }
                hideIds.formUnion(managerIds)
            }
            filteredMembers = groupMembers.filter { !hideIds.contains($0.userId) }

        case .mute:
            var hideIds: Set<Int64> = [currentUserId, groupOwnerId]
            if groupOwnerId != currentUserId {
                let managerIds = groupMembers.filter { $0.isManager }.map { $0.userId }
                hideIds.formUnion(managerIds)
            }
            let mutedIds = Set(groupMembers.filter { $0.isMuted }.map { $0.userId })
            filteredMembers = groupMembers.filter { !hideIds.contains($0.userId) && !mutedIds.contains($0.userId) }

        case .unmute:
            var hideIds: Set<Int64> = []
            if groupOwnerId != currentUserId {
                let managerIds = groupMembers.filter { $0.isManager }.map { $0.userId }
                hideIds.formUnion(managerIds)
            }
            filteredMembers = groupMembers.filter { $0.isMuted && !hideIds.contains($0.userId) }
        }

        self.members = filteredMembers.map { member in
            GroupMemberDisplay(
                id: member.userId,
                userId: member.userId,
                showNickName: self.getDisplayName(member: member),
                headImage: member.headImage,
                isManager: member.isManager,
                online: member.online,
                isMuted: member.isMuted
            )
        }
    }

    func toggleSelection(_ userId: Int64) {
        if selectedUserIds.contains(userId) {
            selectedUserIds.remove(userId)
        } else {
            selectedUserIds.insert(userId)
        }
    }

    private func getDisplayName(member: GroupMemberEntity) -> String {
        if let showNickName = member.showNickName, !showNickName.isEmpty {
            return showNickName
        }
        if let remarkNickName = member.remarkNickName, !remarkNickName.isEmpty {
            return remarkNickName
        }
        if !member.nickName.isEmpty {
            return member.nickName
        }
        return String(format: L("user_with_id"), member.userId)
    }
}
