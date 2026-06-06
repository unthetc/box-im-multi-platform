// Feature/Group/Domain/ViewModel/GroupMemberListViewModel.swift

import Foundation
import Combine

@MainActor
final class GroupMemberListViewModel: ObservableObject {
    @Published var members: [GroupMemberDisplay] = []
    @Published var group: GroupEntity?
    @Published var searchText: String = ""
    @Published var isLoading: Bool = true

    var filteredMembers: [GroupMemberDisplay] {
        if searchText.isEmpty {
            return members
        } else {
            return members.filter { $0.showNickName.localizedCaseInsensitiveContains(searchText) }
        }
    }

    var currentUserId: Int64 {
        tokenManager.userId ?? 0
    }

    private let groupId: Int64
    private let groupRepository: GroupRepository
    private let tokenManager: TokenManager
    private var cancellables = Set<AnyCancellable>()

    init(
        groupId: Int64,
        groupRepository: GroupRepository,
        tokenManager: TokenManager,
        initialMembers: [GroupMemberDisplay] = []
    ) {
        self.groupId = groupId
        self.groupRepository = groupRepository
        self.tokenManager = tokenManager
        if !initialMembers.isEmpty {
            self.members = initialMembers
            self.isLoading = false
        }
    }

    func loadData() {
        cancellables.removeAll()
        if members.isEmpty {
            isLoading = true
        }

        do {
            group = try groupRepository.getGroupById(groupId)
        } catch {
            #if DEBUG
            print("[GroupMemberListViewModel] Load group error: \(error)")
            #endif
        }

        if members.isEmpty {
            loadMembersFromLocal()
            syncMembersFromServer()
            return
        }

        // 群资料页已带入成员：不再重复 sync，避免与 GroupInfoViewModel 并发写库 + 大批量 @Published 刷新卡死
        isLoading = false
    }

    private func loadMembersFromLocal() {
        do {
            let groupMembers = try groupRepository.getGroupMembers(groupId: groupId)
            guard !groupMembers.isEmpty else { return }
            applyMembers(groupMembers)
            isLoading = false
            #if DEBUG
            print("[GroupMemberListViewModel] 从本地加载群成员: \(groupMembers.count) 人")
            #endif
        } catch {
            #if DEBUG
            print("[GroupMemberListViewModel] Load local members error: \(error)")
            #endif
        }
    }

    private func syncMembersFromServer() {
        groupRepository.syncGroupMembers(groupId: groupId)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[GroupMemberListViewModel] 同步群成员失败: \(error)")
                        #endif
                    }
                },
                receiveValue: { [weak self] members in
                    guard let self = self else { return }
                    self.applyMembers(members)
                    self.isLoading = false
                    #if DEBUG
                    print("[GroupMemberListViewModel] 群成员同步完成: \(members.count) 人")
                    #endif
                }
            )
            .store(in: &cancellables)
    }

    private func applyMembers(_ groupMembers: [GroupMemberEntity]) {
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
    }
}
