// Feature/Group/Domain/ViewModel/GroupInfoViewModel.swift

import Foundation
import Combine

@MainActor
final class GroupInfoViewModel: ObservableObject {
    let groupId: Int64
    private let joinToken: GroupJoinToken?

    @Published var group: GroupEntity?
    @Published var members: [GroupMemberDisplay] = []
    @Published var isDnd: Bool = false
    @Published var isTop: Bool = false
    @Published var isOwner: Bool = false
    @Published var isManager: Bool = false
    @Published var isQuit: Bool = false
    @Published var isAllowInvite: Bool = true
    @Published var isAllowShareCard: Bool = true
    @Published var ownerName: String = ""
    @Published var myNickName: String? = nil
    @Published var isJoining: Bool = false
    @Published var joinErrorMessage: String? = nil

    private let groupRepository: GroupRepository
    private let groupDAO: GroupDAO
    private let chatDAO: ChatDAO
    private let tokenManager: TokenManager
    private let networkService: NetworkService
    private var cancellables = Set<AnyCancellable>()

    private var ownerId: Int64 {
        tokenManager.userId ?? 0
    }

    init(
        groupId: Int64,
        joinToken: GroupJoinToken? = nil,
        groupRepository: GroupRepository,
        groupDAO: GroupDAO,
        chatDAO: ChatDAO,
        tokenManager: TokenManager,
        networkService: NetworkService
    ) {
        self.groupId = groupId
        self.joinToken = joinToken
        self.groupRepository = groupRepository
        self.groupDAO = groupDAO
        self.chatDAO = chatDAO
        self.tokenManager = tokenManager
        self.networkService = networkService
    }

    func loadGroupInfo() {
        self.group = nil
        self.members = []
        self.isDnd = false
        self.isTop = false
        self.isOwner = false
        self.isManager = false
        self.isQuit = false
        self.isAllowInvite = true
        self.isAllowShareCard = true
        self.ownerName = ""
        self.myNickName = nil

        let chatRepository = AppContainer.shared.resolve(ChatRepository.self)!
        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, groupId)
        var hasChat = false
        if let chat = try? chatRepository.getChatById(chatId) {
            hasChat = true
            self.isDnd = chat.isDnd
            self.isTop = chat.isTop
            #if DEBUG
            print("[GroupInfoViewModel] 从会话加载状态: chatId=\(chatId), isDnd=\(chat.isDnd), isTop=\(chat.isTop)")
            #endif
        }

        do {
            if let localGroup = try groupDAO.getGroupById(groupId, ownerId: ownerId) {
                self.group = localGroup

                if !hasChat {
                    self.isDnd = localGroup.isDnd
                    self.isTop = localGroup.isTop
                    #if DEBUG
                    print("[GroupInfoViewModel] 从群组加载状态（会话不存在）: isDnd=\(localGroup.isDnd), isTop=\(localGroup.isTop)")
                    #endif
                }

                self.isQuit = localGroup.quit
                self.isOwner = localGroup.creatorId == ownerId
                self.isAllowInvite = self.isOwner || self.isManager || localGroup.isAllowInvite
                self.isAllowShareCard = self.isOwner || self.isManager || localGroup.isAllowShareCard

                let groupMembers = try groupDAO.getGroupMembers(groupId, ownerId: ownerId)
                self.members = groupMembers.map { member in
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

                if let owner = groupMembers.first(where: { $0.userId == localGroup.creatorId }) {
                    self.ownerName = self.getDisplayName(member: owner)
                }

                if let me = groupMembers.first(where: { $0.userId == ownerId }) {
                    self.myNickName = self.getDisplayName(member: me)
                }

                if let me = groupMembers.first(where: { $0.userId == ownerId }) {
                    self.isManager = me.isManager
                }
            } else {
                self.group = nil
                self.members = []
                self.isOwner = false
                self.isManager = false
                self.isQuit = true
                self.isAllowInvite = false
                self.isAllowShareCard = false
            }
        } catch {
            #if DEBUG
            print("[GroupInfoViewModel] Load group info error: \(error)")
            #endif
        }

        groupRepository.getGroupInfo(groupId)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    #if DEBUG
                    if case .failure(let error) = completion {
                        print("[GroupInfoViewModel] 刷新群资料失败: \(error)")
                    }
                    #endif
                },
                receiveValue: { [weak self] entity in
                    guard let self = self else { return }
                    self.group = entity
                    self.isQuit = entity.quit
                    self.isOwner = entity.creatorId == self.ownerId
                    self.isAllowInvite = self.isOwner || self.isManager || entity.isAllowInvite
                    self.isAllowShareCard = self.isOwner || self.isManager || entity.isAllowShareCard
                    self.syncGroupMembers()
                }
            )
            .store(in: &cancellables)
    }

    private func syncGroupMembers() {
        #if DEBUG
        print("[GroupInfoViewModel] 开始同步群成员: groupId=\(groupId)")
        #endif

        groupRepository.syncGroupMembers(groupId: groupId)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[GroupInfoViewModel]  同步群成员失败: \(error)")
                        #endif
                        self?.loadMembersFromLocal()
                    }
                },
                receiveValue: { [weak self] members in
                    guard let self = self else { return }

                    #if DEBUG
                    print("[GroupInfoViewModel]  收到群成员数据: \(members.count) 人")
                    #endif

                    let ownerId = self.group?.creatorId ?? -1
                    self.members = members.map { member in
                        GroupMemberDisplay(
                            id: member.userId,
                            userId: member.userId,
                            showNickName: self.getDisplayName(member: member),
                            headImage: member.headImage,
                            isManager: member.isManager,
                            online: member.online,
                            isMuted: member.isMuted
                        )
                    }.sortedByGroupRole(ownerId: ownerId)

                    if let group = self.group,
                       let owner = members.first(where: { $0.userId == group.creatorId }) {
                        self.ownerName = self.getDisplayName(member: owner)
                    }

                    if let me = members.first(where: { $0.userId == self.ownerId }) {
                        self.myNickName = self.getDisplayName(member: me)
                        self.isManager = me.isManager
                    }

                    if let g = self.group {
                        self.isAllowInvite = self.isOwner || self.isManager || g.isAllowInvite
                        self.isAllowShareCard = self.isOwner || self.isManager || g.isAllowShareCard
                    }

                    // 权限/禁言等状态变化后，通知聊天页实时刷新
                    if let globalStateManager = AppContainer.shared.resolve(GlobalStateManager.self) {
                        globalStateManager.notifyRefreshGroups()
                        globalStateManager.notifyRefreshChats()
                    }

                    #if DEBUG
                    print("[GroupInfoViewModel]  群成员同步完成: \(members.count) 人, UI已更新")
                    #endif
                }
            )
            .store(in: &cancellables)
    }

    func joinGroup() {
        guard !isJoining else { return }
        isJoining = true
        joinErrorMessage = nil

        let publisher: AnyPublisher<GroupEntity, Error>
        if let token = joinToken {
            publisher = groupRepository.joinGroupByToken(
                groupId,
                token: BizTokenResponse(token: token.token, type: token.type, expiredIn: token.expiredIn)
            )
        } else {
            publisher = groupRepository.joinGroup(groupId)
        }

        publisher
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    guard let self = self else { return }
                    self.isJoining = false
                    if case .failure(let error) = completion {
                        if case APIError.serverError(let message) = error {
                            let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
                            self.joinErrorMessage = trimmed.isEmpty
                                ? ((error as? LocalizedError)?.errorDescription ?? error.localizedDescription)
                                : trimmed
                        } else {
                            self.joinErrorMessage = (error as? LocalizedError)?.errorDescription
                                ?? error.localizedDescription
                        }
                    }
                },
                receiveValue: { [weak self] _ in
                    guard let self = self else { return }
                    self.loadGroupInfo()
                }
            )
            .store(in: &cancellables)
    }

    private func loadMembersFromLocal() {
        do {
            let groupMembers = try groupDAO.getGroupMembers(groupId, ownerId: ownerId)
            if !groupMembers.isEmpty {
                let ownerId = self.group?.creatorId ?? -1
                self.members = groupMembers.map { member in
                    GroupMemberDisplay(
                        id: member.userId,
                        userId: member.userId,
                        showNickName: self.getDisplayName(member: member),
                        headImage: member.headImage,
                        isManager: member.isManager,
                        online: member.online,
                        isMuted: member.isMuted
                    )
                }.sortedByGroupRole(ownerId: ownerId)
                #if DEBUG
                print("[GroupInfoViewModel]  从本地加载群成员: \(groupMembers.count) 人")
                #endif
            }
        } catch {
            #if DEBUG
            print("[GroupInfoViewModel]  从本地加载群成员失败: \(error)")
            #endif
        }
    }

    func toggleDnd() {
        let newIsDnd = !isDnd
        let request = GroupDndRequest(groupId: groupId, isDnd: newIsDnd)
        networkService.requestPublisher(BoxIMAPI.setGroupDnd(request))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[GroupInfoViewModel] Set DND error: \(error)")
                        #endif
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    guard let self = self else { return }
                    do {
                        try self.groupDAO.setDnd(self.groupId, ownerId: self.ownerId, isDnd: newIsDnd)
                        self.isDnd = newIsDnd

                        let chatRepository = AppContainer.shared.resolve(ChatRepository.self)!
                        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, self.groupId)
                        try chatRepository.setDndChat(chatId, isDnd: newIsDnd)

                        let globalStateManager = AppContainer.shared.resolve(GlobalStateManager.self)!
                        globalStateManager.notifyRefreshChats()

                        #if DEBUG
                        print("[GroupInfoViewModel]  同步更新会话免打扰: chatId=\(chatId), isDnd=\(newIsDnd)")
                        #endif
                    } catch {
                        #if DEBUG
                        print("[GroupInfoViewModel]  更新群组免打扰失败: \(error)")
                        #endif
                    }
                }
            )
            .store(in: &cancellables)
    }

    func toggleTop() {
        let newIsTop = !isTop
        let request = GroupTopRequest(groupId: groupId, isTop: newIsTop)
        networkService.requestPublisher(BoxIMAPI.setGroupTop(request))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[GroupInfoViewModel] Set top error: \(error)")
                        #endif
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    guard let self = self else { return }
                    do {
                        try self.groupDAO.setTop(self.groupId, ownerId: self.ownerId, isTop: newIsTop)
                        self.isTop = newIsTop

                        let chatRepository = AppContainer.shared.resolve(ChatRepository.self)!
                        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, self.groupId)
                        try chatRepository.setTopChat(chatId, isTop: newIsTop)

                        let globalStateManager = AppContainer.shared.resolve(GlobalStateManager.self)!
                        globalStateManager.notifyRefreshChats()

                        #if DEBUG
                        print("[GroupInfoViewModel]  同步更新会话置顶: chatId=\(chatId), isTop=\(newIsTop)")
                        #endif
                    } catch {
                        #if DEBUG
                        print("[GroupInfoViewModel]  更新群组置顶失败: \(error)")
                        #endif
                    }
                }
            )
            .store(in: &cancellables)
    }

    func quitGroup(completion: @escaping () -> Void) {
        networkService.requestPublisher(BoxIMAPI.quitGroup(groupId: groupId))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { result in
                    if case .failure(let error) = result {
                        #if DEBUG
                        print("[GroupInfoViewModel] 退出群聊失败: \(error)")
                        #endif
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    guard let self = self else { return }

                    if let groupRepository = AppContainer.shared.resolve(GroupRepository.self) {
                        do {
                            try groupRepository.markGroupQuit(self.groupId)
                            #if DEBUG
                            print("[GroupInfoViewModel] 已标记群聊为退出: groupId=\(self.groupId)")
                            #endif
                        } catch {
                            #if DEBUG
                            print("[GroupInfoViewModel] 标记群聊退出失败: \(error)")
                            #endif
                        }
                    }

                    if let chatRepository = AppContainer.shared.resolve(ChatRepository.self) {
                        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, self.groupId)
                        do {
                            try chatRepository.deleteChat(chatId)
                            #if DEBUG
                            print("[GroupInfoViewModel] 已删除会话: chatId=\(chatId)")
                            #endif
                        } catch {
                            #if DEBUG
                            print("[GroupInfoViewModel] 删除会话失败: \(error)")
                            #endif
                        }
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
                receiveCompletion: { result in
                    if case .failure(let error) = result {
                        #if DEBUG
                        print("[GroupInfoViewModel] 解散群聊失败: \(error)")
                        #endif
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    guard let self = self else { return }

                    if let groupRepository = AppContainer.shared.resolve(GroupRepository.self) {
                        do {
                            try groupRepository.deleteGroup(self.groupId)
                            #if DEBUG
                            print("[GroupInfoViewModel] 已删除本地群聊数据: groupId=\(self.groupId)")
                            #endif
                        } catch {
                            #if DEBUG
                            print("[GroupInfoViewModel] 删除本地群聊数据失败: \(error)")
                            #endif
                        }
                    }

                    if let chatRepository = AppContainer.shared.resolve(ChatRepository.self) {
                        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, self.groupId)
                        do {
                            try chatRepository.deleteChat(chatId)
                            #if DEBUG
                            print("[GroupInfoViewModel] 已删除会话: chatId=\(chatId)")
                            #endif
                        } catch {
                            #if DEBUG
                            print("[GroupInfoViewModel] 删除会话失败: \(error)")
                            #endif
                        }
                    }

                    GlobalStateManager.shared.notifyRefreshGroups()
                    GlobalStateManager.shared.notifyRefreshChats()

                    completion()
                }
            )
            .store(in: &cancellables)
    }

    func removeMembers(userIds: [Int64]) {
        guard !userIds.isEmpty else { return }

        #if DEBUG
        print("[GroupInfoViewModel] 移除成员: userIds=\(userIds)")
        #endif

        networkService.requestPublisher(BoxIMAPI.removeMembers(groupId: groupId, userIds: userIds))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[GroupInfoViewModel]  移除成员失败: \(error)")
                        #endif
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    guard let self = self else { return }
                    #if DEBUG
                    print("[GroupInfoViewModel]  移除成员成功，刷新群成员列表")
                    #endif
                    self.members.removeAll { member in userIds.contains(member.userId) }
                    self.syncGroupMembers()
                }
            )
            .store(in: &cancellables)
    }

    func muteMembers(userIds: [Int64], isMuted: Bool) {
        guard !userIds.isEmpty else { return }

        #if DEBUG
        print("[GroupInfoViewModel] \(isMuted ? "禁言" : "取消禁言")成员: userIds=\(userIds)")
        #endif

        let request = MuteMembersRequest(groupId: groupId, userIds: userIds, isMuted: isMuted)
        networkService.requestPublisher(BoxIMAPI.muteMembers(request))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[GroupInfoViewModel]  \(isMuted ? "禁言" : "取消禁言")失败: \(error)")
                        #endif
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    guard let self = self else { return }
                    #if DEBUG
                    print("[GroupInfoViewModel]  \(isMuted ? "禁言" : "取消禁言")成功，刷新群成员列表")
                    #endif
                    self.members = self.members.map { member in
                        if userIds.contains(member.userId) {
                            var updated = member
                            updated.isMuted = isMuted
                            return updated
                        }
                        return member
                    }
                    self.syncGroupMembers()
                }
            )
            .store(in: &cancellables)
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
        return "用户\(member.userId)"
    }

    func clearChatHistory() {
        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, groupId)

        #if DEBUG
        print("[GroupInfoViewModel] 开始清空聊天记录: chatId=\(chatId), groupId=\(groupId)")
        #endif

        do {
            let chatRepository = AppContainer.shared.resolve(ChatRepository.self)!
            try chatRepository.deleteAllMessages(chatId: chatId)

            try chatDAO.resetUnreadCount(chatId, ownerId: ownerId)

            let updateTime = Int64(Date().timeIntervalSince1970 * 1000)
            try chatDAO.updateLastContent(chatId, ownerId: ownerId, content: "", sendTime: 0, updateTime: updateTime)

            GlobalStateManager.shared.notifyRefreshChats()

            #if DEBUG
            print("[GroupInfoViewModel]  清空聊天记录成功: chatId=\(chatId)")
            #endif
        } catch {
            #if DEBUG
            print("[GroupInfoViewModel]  清空聊天记录失败: chatId=\(chatId), error=\(error)")
            #endif
        }
    }
}
