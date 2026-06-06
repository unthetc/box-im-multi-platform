// Feature/Group/Domain/ViewModel/GroupManagerViewModel.swift

import Foundation
import Combine

@MainActor
final class GroupManagerViewModel: ObservableObject {
    @Published var members: [GroupMemberDisplay] = []
    @Published var group: GroupEntity?
    @Published var isLoading: Bool = true
    @Published var errorMessage: String?

    var ownerMember: GroupMemberDisplay? {
        guard let group = group else { return nil }
        return members.first { $0.userId == group.creatorId }
    }

    var managerMembers: [GroupMemberDisplay] {
        guard let group = group else { return [] }
        return members.filter { $0.isManager && $0.userId != group.creatorId }
    }

    var managerIds: Set<Int64> {
        Set(managerMembers.map { $0.userId })
    }

    private let groupId: Int64
    private let groupRepository: GroupRepository
    private let networkService: NetworkService
    private var cancellables = Set<AnyCancellable>()

    init(
        groupId: Int64,
        groupRepository: GroupRepository,
        networkService: NetworkService,
        initialMembers: [GroupMemberDisplay] = []
    ) {
        self.groupId = groupId
        self.groupRepository = groupRepository
        self.networkService = networkService
        if !initialMembers.isEmpty {
            self.members = initialMembers
            self.isLoading = false
        }
    }

    func loadData() {
        cancellables.removeAll()

        do {
            group = try groupRepository.getGroupById(groupId)
        } catch {
        }

        if members.isEmpty {
            isLoading = true
            loadMembersFromLocal()
            refreshMembersFromServer(retryAfterDelay: false)
            return
        }

        // 群资料页已，避免再次 sync 导致主线程卡死
        isLoading = false
    }

    func addManagers(userIds: [Int64]) {
        guard !userIds.isEmpty else { return }

        let request = ManagerRequest(groupId: groupId, userIds: userIds)
        networkService.requestPublisher(BoxIMAPI.addManagers(request))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure = completion {
                        self?.errorMessage = L("manager_add_failed")
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    self?.refreshMembersFromServer(retryAfterDelay: true)
                }
            )
            .store(in: &cancellables)
    }

    func removeManager(member: GroupMemberDisplay) {
        let request = ManagerRequest(groupId: groupId, userIds: [member.userId])
        networkService.requestPublisher(BoxIMAPI.removeManagers(request))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure = completion {
                        self?.errorMessage = L("manager_remove_failed")
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    self?.refreshMembersFromServer(retryAfterDelay: true)
                }
            )
            .store(in: &cancellables)
    }

    func clearError() {
        errorMessage = nil
    }

    private func loadMembersFromLocal() {
        do {
            let groupMembers = try groupRepository.getGroupMembers(groupId: groupId)
            let ownerId = group?.creatorId ?? -1
            members = groupMembers.map { member in
                GroupMemberDisplay(
                    id: member.userId,
                    userId: member.userId,
                    showNickName: member.showNickName ?? member.remarkNickName ?? member.nickName,
                    headImage: member.headImage,
                    isManager: member.isManager,
                    online: member.online,
                    isMuted: member.isMuted
                )
            }.sortedByGroupRole(ownerId: ownerId)
        } catch {
        }
    }

    private func refreshMembersFromServer(retryAfterDelay: Bool) {
        groupRepository.syncGroupMembers(groupId: groupId)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure = completion {
                        self?.loadMembersFromLocal()
                    }
                },
                receiveValue: { [weak self] members in
                    guard let self = self else { return }
                    self.group = try? self.groupRepository.getGroupById(self.groupId)
                    let ownerId = self.group?.creatorId ?? -1
                    self.members = members.map { member in
                        GroupMemberDisplay(
                            id: member.userId,
                            userId: member.userId,
                            showNickName: member.showNickName ?? member.remarkNickName ?? member.nickName,
                            headImage: member.headImage,
                            isManager: member.isManager,
                            online: member.online,
                            isMuted: member.isMuted
                        )
                    }.sortedByGroupRole(ownerId: ownerId)

                    // 管理员/禁言等权限变更后，通知聊天页实时刷新
                    if let globalStateManager = AppContainer.shared.resolve(GlobalStateManager.self) {
                        globalStateManager.notifyRefreshGroups()
                        globalStateManager.notifyRefreshChats()
                    }
                }
            )
            .store(in: &cancellables)

        if retryAfterDelay {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
                self?.refreshMembersFromServer(retryAfterDelay: false)
            }
        }
    }
}
