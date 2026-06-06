import Foundation
import Combine

/// ChatBoxViewModel 扩展：群聊上下文
extension ChatBoxViewModel {
    // - Group Role

    private var groupContextService: GroupChatContextService { GroupChatContextService() }
    
    /// 加载群聊角色和成员数量
    func loadGroupRole() {
        guard isGroupChat,
              let chat = chat else { return }
        
        let groupId = chat.targetId

        if let snapshot = groupContextService.loadLocalRoleSnapshot(groupId: groupId, currentUserId: currentUserId) {
            isGroupOwner = snapshot.isOwner
            isQuitGroup = snapshot.isQuit
            isGroupManager = snapshot.isManager
            memberCount = snapshot.activeMemberCount

            // 群聊限制状态
            // - activeMembers 中能直接拿到当前用户是否被禁言
            // - groupEntity 提供全员禁言、封禁、解散等状态
            isMuted = snapshot.activeMembers
                .first(where: { $0.userId == currentUserId })?
                .isMuted ?? false

            if let groupRepository = AppContainer.shared.resolve(GroupRepository.self),
               let groupEntity = try? groupRepository.getGroupById(groupId) {
                isAllMuted = groupEntity.isAllMuted
                groupDissolve = groupEntity.dissolve
                isGroupBanned = groupEntity.isBanned
                groupBanReason = groupEntity.reason ?? ""
                groupOwnerUserIdForBadges = groupEntity.creatorId
            }

            let allForAvatars = snapshot.allMembersIncludingQuit
            if !allForAvatars.isEmpty {
                applyGroupMemberCachesForMessages(from: allForAvatars)
            }

            // 从服务器，确保本地数据库有最新群成员，以支持 @ 功能等
            syncGroupMembers(groupId: groupId)

            // 好友列表更新后重新合并头像
            groupChatFriendAvatarRefreshCancellable?.cancel()
            if let friendRepo = AppContainer.shared.resolve(FriendRepository.self) {
                groupChatFriendAvatarRefreshCancellable = friendRepo.observeFriends()
                    .receive(on: DispatchQueue.main)
                    .sink { [weak self] friends in
                        guard let self,
                              self.isGroupChat,
                              let chat = self.chat else { return }
                        let gid = chat.targetId
                        // 构建好友头像回退表：只做一次遍历，后续 applyGroupMemberCaches 时不再 per-member 查 DB
                        var next: [Int64: String] = [:]
                        next.reserveCapacity(friends.count)
                        for f in friends {
                            let id = f.id
                            let h = (f.headImage ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                            if !h.isEmpty {
                                next[id] = h
                            }
                        }
                        self.friendAvatarFallbackByUserId = next
                        self.friendAvatarFallbackRevision &+= 1
                        let all = self.groupContextService.getGroupMembersIncludingQuit(groupId: gid)
                        self.applyGroupMemberCachesForMessages(from: all)
                    }
            }
        }
    }
    
    private func applyGroupMemberCachesForMessages(from members: [GroupMemberEntity]) {
        // 幂等，不要重复构建 map
        let firstId = members.first?.userId ?? 0
        let lastId = members.last?.userId ?? 0
        let key = "\(members.count)|\(firstId)|\(lastId)|\(friendAvatarFallbackRevision)"
        if key == lastAppliedGroupMemberCacheKey { return }
        lastAppliedGroupMemberCacheKey = key

        groupMemberAvatars = groupContextService.buildAvatarMap(
            members: members,
            friendAvatarFallbackByUserId: friendAvatarFallbackByUserId
        )
        groupMemberDisplayNames = groupContextService.buildDisplayNameMap(members: members)
        var mgr: [Int64: Bool] = [:]
        for m in members {
            mgr[m.userId] = m.isManager
        }
        groupMemberIsManagerByUserId = mgr
    }
    
    private func syncGroupMembers(groupId: Int64) {
        guard let publisher = groupContextService.syncGroupMembers(groupId: groupId) else {
            // 无法获取 repository 时也要关闭 Loading
            isLoading = false
            return
        }
        
        publisher
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    // 无论成功失败，都要关闭 Loading
                    self?.isLoading = false
                    
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[ChatBoxViewModel] 同步群成员失败: \(error)")
                        #endif
                    }
                },
                receiveValue: { [weak self] activeMembers in
                    guard let self else { return }
                    
                    // 人数为未退出成员
                    self.memberCount = activeMembers.count

                    // 群角色在本地数据/服务器返回后可能发生变化
                    // 需要在，避免停留在旧权限上
                    self.isGroupManager = activeMembers
                        .first(where: { $0.userId == self.currentUserId })?
                        .isManager ?? false

                    // 更新禁言/全员禁言/封禁/解散状态
                    self.isMuted = activeMembers
                        .first(where: { $0.userId == self.currentUserId })?
                        .isMuted ?? false

                    if let groupRepository = AppContainer.shared.resolve(GroupRepository.self),
                       let groupEntity = try? groupRepository.getGroupById(groupId) {
                        self.isAllMuted = groupEntity.isAllMuted
                        self.groupDissolve = groupEntity.dissolve
                        self.isGroupBanned = groupEntity.isBanned
                        self.groupBanReason = groupEntity.reason ?? ""
                        self.groupOwnerUserIdForBadges = groupEntity.creatorId
                    }

                    let allForAvatars = self.groupContextService.getGroupMembersIncludingQuit(groupId: groupId)
                        .isEmpty ? activeMembers : self.groupContextService.getGroupMembersIncludingQuit(groupId: groupId)
                    self.applyGroupMemberCachesForMessages(from: allForAvatars)
                    
                    #if DEBUG
                    let avatarCount = self.groupMemberAvatars.count
                    print("[ChatBoxViewModel] 群成员同步完成: 未退出=\(activeMembers.count) 人, 头像缓存(含退出)=\(avatarCount) 个")
                    #endif
                }
            )
            .store(in: &cancellables)
    }
    
    // - Top Message
    
    /// 置顶消息
    func topMessage(messageId: Int64) {
        guard let chat = chat,
              chat.type == ChatEntity.TYPE_GROUP else { return }
        
        let groupId = chat.targetId
        
        NetworkService.shared.requestPublisher(
            BoxIMAPI.setTopMessage(groupId: groupId, messageId: messageId)
        )
        .receive(on: DispatchQueue.main)
        .sink(
            receiveCompletion: { completion in
                if case .failure(let error) = completion {
                    #if DEBUG
                    print("[ChatBoxViewModel] Top message error: \(error)")
                    #endif
                }
            },
            receiveValue: { (_: EmptyResponse) in
                #if DEBUG
                print("[ChatBoxViewModel] Top message success")
                #endif
            }
        )
        .store(in: &cancellables)
    }
    
    /// 从 API 加载群置顶消息
    func loadGroupTopMessage(groupId: Int64) {
        guard let publisher = groupContextService.getGroupTopMessageId(groupId: groupId) else { return }
        publisher.receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { _ in },
                receiveValue: { [weak self] messageId in
                    guard let self else { return }
                    
                    if let mid = messageId, mid > 0 {
                        if let msg = self.messages.first(where: { $0.id == mid }) {
                            self.groupTopMessage = msg
                        } else {
                            do {
                                let all = try self.chatRepository.getMessages(chatId: self.chatId)
                                if let msg = all.first(where: { $0.id == mid }) {
                                    self.groupTopMessage = msg
                                }
                            } catch { }
                        }
                    } else {
                        self.groupTopMessage = nil
                    }
                }
            )
            .store(in: &cancellables)
    }
    
    func observeGroupTopMessage() {
        GlobalStateManager.shared.groupTopMessageEvent
            .receive(on: DispatchQueue.main)
            .sink { [weak self] eventGroupId, messageId in
                guard let self,
                      self.chat?.type == ChatEntity.TYPE_GROUP,
                      self.chat?.targetId == eventGroupId else { return }
                
                if let mid = messageId, mid > 0 {
                    if let msg = self.messages.first(where: { $0.id == mid }) {
                        self.groupTopMessage = msg
                    } else {
                        if let msg = try? self.chatRepository
                            .getMessages(chatId: self.chatId)
                            .first(where: { $0.id == mid }) {
                            self.groupTopMessage = msg
                        }
                    }
                } else {
                    self.groupTopMessage = nil
                }
            }
            .store(in: &cancellables)
    }
    
    /// 移除置顶消息
    func removeTopMessage() {
        guard let chat = chat, chat.type == ChatEntity.TYPE_GROUP else { return }
        
        NetworkService.shared.requestPublisher(
            BoxIMAPI.removeTopMessage(groupId: chat.targetId)
        )
        .receive(on: DispatchQueue.main)
        .sink(
            receiveCompletion: { _ in },
            receiveValue: { [weak self] (_: EmptyResponse) in
                self?.groupTopMessage = nil
            }
        )
        .store(in: &cancellables)
    }
    
    /// 隐藏置顶消息
    func hideTopMessage() {
        guard let chat = chat, chat.type == ChatEntity.TYPE_GROUP else { return }
        
        NetworkService.shared.requestPublisher(
            BoxIMAPI.hideTopMessage(groupId: chat.targetId)
        )
        .receive(on: DispatchQueue.main)
        .sink(
            receiveCompletion: { _ in },
            receiveValue: { [weak self] (_: EmptyResponse) in
                self?.groupTopMessage = nil
            }
        )
        .store(in: &cancellables)
    }
    
    /// 定位到指定消息
    func locateMessage(_ message: MessageEntity) {
        scrollToMessage(messageId: message.id)
    }
}

