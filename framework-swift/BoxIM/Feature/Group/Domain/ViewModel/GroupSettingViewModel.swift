// Feature/Group/Domain/ViewModel/GroupSettingViewModel.swift

import Foundation
import Combine

@MainActor
final class GroupSettingViewModel: ObservableObject {
    let groupId: Int64

    @Published var groupInfo: GroupEntity?
    @Published var members: [GroupMemberInfo] = []
    @Published var isDnd: Bool = false
    @Published var isTop: Bool = false
    @Published var isOwner: Bool = false
    @Published var isLoading = false

    private let networkService = NetworkService.shared
    private let groupRepository: GroupRepository
    private var cancellables = Set<AnyCancellable>()

    init(groupId: Int64) {
        self.groupId = groupId
        self.groupRepository = AppContainer.shared.resolve(GroupRepository.self)!
    }

    func loadGroupInfo() {
        isLoading = true

        if let group = try? groupRepository.getGroupById(groupId) {
            self.groupInfo = group
            self.isDnd = group.isDnd
            self.isTop = group.isTop
            self.isOwner = group.ownerId == TokenManager.shared.userId
        }

        networkService.requestPublisher(BoxIMAPI.getGroupInfo(groupId: groupId))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] _ in
                    self?.isLoading = false
                },
                receiveValue: { [weak self] (info: GroupDetailResponse) in
                    self?.members = info.members ?? []
                }
            )
            .store(in: &cancellables)
    }

    func updateDnd() {
    }

    func updateTop() {
    }

    func clearChatHistory() {
    }

    func quitGroup(completion: @escaping () -> Void) {
        networkService.requestPublisher(BoxIMAPI.quitGroup(groupId: groupId))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { _ in
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    guard let self = self else { return }

                    if let groupRepository = AppContainer.shared.resolve(GroupRepository.self) {
                        try? groupRepository.markGroupQuit(self.groupId)
                    }
                    if let chatRepository = AppContainer.shared.resolve(ChatRepository.self) {
                        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, self.groupId)
                        try? chatRepository.deleteChat(chatId)
                    }

                    GlobalStateManager.shared.notifyRefreshGroups()
                    GlobalStateManager.shared.notifyRefreshChats()

                    completion()
                }
            )
            .store(in: &cancellables)
    }

    func dismissGroup(completion: @escaping () -> Void) {
        networkService.requestPublisher(BoxIMAPI.dismissGroup(groupId: groupId))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { _ in
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    guard let self = self else { return }

                    if let groupRepository = AppContainer.shared.resolve(GroupRepository.self) {
                        try? groupRepository.deleteGroup(self.groupId)
                    }
                    if let chatRepository = AppContainer.shared.resolve(ChatRepository.self) {
                        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, self.groupId)
                        try? chatRepository.deleteChat(chatId)
                    }

                    GlobalStateManager.shared.notifyRefreshGroups()
                    GlobalStateManager.shared.notifyRefreshChats()

                    completion()
                }
            )
            .store(in: &cancellables)
    }
}
