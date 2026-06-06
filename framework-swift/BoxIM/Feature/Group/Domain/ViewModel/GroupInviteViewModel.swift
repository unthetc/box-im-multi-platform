// Feature/Group/Domain/ViewModel/GroupInviteViewModel.swift

import Foundation
import Combine

@MainActor
final class GroupInviteViewModel: ObservableObject {
    @Published var friendItems: [FriendSelectItem] = []
    @Published var searchText: String = ""
    @Published var isLoading: Bool = true
    @Published var isInviting: Bool = false
    @Published var errorMessage: String?

    var filteredFriends: [FriendSelectItem] {
        if searchText.isEmpty {
            return friendItems
        } else {
            return friendItems.filter {
                $0.friend.showName.localizedCaseInsensitiveContains(searchText)
            }
        }
    }

    var inviteCount: Int {
        friendItems.filter { $0.isChecked && !$0.isGroupMember }.count
    }

    private let groupId: Int64
    private let groupRepository: GroupRepository
    private let friendRepository: FriendRepository
    private var cancellables = Set<AnyCancellable>()

    init(
        groupId: Int64,
        groupRepository: GroupRepository,
        friendRepository: FriendRepository
    ) {
        self.groupId = groupId
        self.groupRepository = groupRepository
        self.friendRepository = friendRepository

        loadData()
    }

    private func loadData() {
        isLoading = true

        var groupMemberIds: Set<Int64> = []
        do {
            let members = try groupRepository.getGroupMembers(groupId: groupId)
            groupMemberIds = Set(members.filter { !$0.quit }.map { $0.userId })
        } catch {
        }

        friendRepository.observeFriends()
            .prefix(1)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] _ in
                    self?.isLoading = false
                },
                receiveValue: { [weak self] friends in
                    guard let self = self else { return }

                    self.friendItems = friends.map { friend in
                        FriendSelectItem(
                            friend: friend,
                            isGroupMember: groupMemberIds.contains(friend.id),
                            isChecked: groupMemberIds.contains(friend.id)
                        )
                    }
                    self.isLoading = false
                }
            )
            .store(in: &cancellables)
    }

    func toggleFriend(_ friendId: Int64) {
        friendItems = friendItems.map { item in
            if item.friend.id == friendId && !item.isGroupMember {
                return FriendSelectItem(
                    friend: item.friend,
                    isGroupMember: item.isGroupMember,
                    isChecked: !item.isChecked
                )
            }
            return item
        }
    }

    func invite(completion: @escaping () -> Void) {
        let inviteIds = friendItems
            .filter { $0.isChecked && !$0.isGroupMember }
            .map { $0.friend.id }
        inviteMembers(inviteIds, completion: completion)
    }

    func inviteMembers(_ inviteIds: [Int64], completion: @escaping () -> Void) {
        guard !inviteIds.isEmpty else {
            errorMessage = L("error_select_friend")
            return
        }
        isInviting = true

        NetworkService.shared.requestPublisher(BoxIMAPI.inviteMembers(groupId: groupId, userIds: inviteIds))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isInviting = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = String(format: L("error_invite_failed_with_reason"), error.localizedDescription)
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    guard let self = self else { return }
                    self.syncMembersAfterInvite(completion: completion)
                }
            )
            .store(in: &cancellables)
    }

    func clearError() {
        errorMessage = nil
    }

    private func syncMembersAfterInvite(completion: @escaping () -> Void) {
        groupRepository.syncGroupMembers(groupId: groupId)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] _ in
                    guard let self = self else { return }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                        self.groupRepository.syncGroupMembers(groupId: self.groupId)
                            .receive(on: DispatchQueue.main)
                            .sink(
                                receiveCompletion: { _ in
                                    self.isInviting = false
                                    completion()
                                },
                                receiveValue: { _ in }
                            )
                            .store(in: &self.cancellables)
                    }
                },
                receiveValue: { _ in }
            )
            .store(in: &cancellables)
    }
}
