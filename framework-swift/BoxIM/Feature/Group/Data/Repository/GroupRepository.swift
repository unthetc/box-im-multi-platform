// Feature/Group/Data/Repository/GroupRepository.swift

import Foundation
import Combine

/// 群组 Repository
final class GroupRepository {
    private let groupDAO: GroupDAO
    private let tokenManager: TokenManager
    private let networkService: NetworkService
    private let messageDispatcher: MessageDispatcher
    
    private var cancellables = Set<AnyCancellable>()
    
    init(
        groupDAO: GroupDAO,
        tokenManager: TokenManager,
        networkService: NetworkService,
        messageDispatcher: MessageDispatcher
    ) {
        self.groupDAO = groupDAO
        self.tokenManager = tokenManager
        self.networkService = networkService
        self.messageDispatcher = messageDispatcher
        
        setupMessageHandling()
    }
    
    // - Owner ID
    
    var ownerId: Int64 {
        return tokenManager.userId ?? 0
    }

    private func syncExistingGroupChatWithGroupEntity(_ entity: GroupEntity) {
        let chatDAO = BoxImDatabase.shared.chatDAO
        let oid = entity.ownerId
        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, entity.id)
        guard let chat = try? chatDAO.getChatById(chatId, ownerId: oid) else { return }
        try? chatDAO.updateChatInfo(chatId, ownerId: oid, showName: entity.showGroupName, headImage: entity.headImageThumb ?? entity.headImage)
        if chat.isDnd != entity.isDnd {
            try? chatDAO.setDnd(chatId, ownerId: oid, isDnd: entity.isDnd)
        }
        if chat.isTop != entity.isTop {
            try? chatDAO.setTop(chatId, ownerId: oid, isTop: entity.isTop)
        }
    }
    
    // - Observe Groups
    
    /// 监听群组列表
    /// 使用事件驱动机制，移除 Timer.publish 轮询
    func observeGroups() -> AnyPublisher<[GroupEntity], Never> {
        let globalStateManager = GlobalStateManager.shared
        let tokenManager = self.tokenManager
        let dao = self.groupDAO
        
        // 获取当前 ownerId
        func getCurrentOwnerId() -> Int64 {
            return tokenManager.userId ?? 0
        }
        
        #if DEBUG
        print("[GroupRepository] observeGroups() - ownerId: \(getCurrentOwnerId())")
        #endif
        
        // 初始加载
        let initialGroups: [GroupEntity]
        do {
            initialGroups = try dao.getAllGroups(ownerId: getCurrentOwnerId())
            #if DEBUG
            print("[GroupRepository] 初始加载群组列表: \(initialGroups.count) 条")
            #endif
        } catch {
            #if DEBUG
            print("[GroupRepository] 初始加载群组列表失败: \(error)")
            #endif
            initialGroups = []
        }
        
        // 使用 Merge 合并初始数据和刷新事件触发的数据
        let initialPublisher = Just(initialGroups).eraseToAnyPublisher()
        
        let refreshPublisher = globalStateManager.refreshGroupsEvent
            .map { [weak dao] _ -> [GroupEntity] in
                guard let dao = dao else { return [] }
                // 每次刷新时动态获取 ownerId
                let ownerId = getCurrentOwnerId()
                do {
                    let groups = try dao.getAllGroups(ownerId: ownerId)
                    #if DEBUG
                    print("[GroupRepository] 刷新事件触发，ownerId=\(ownerId)，重新加载群组列表: \(groups.count) 条")
                    #endif
                    return groups
                } catch {
                    #if DEBUG
                    print("[GroupRepository] 刷新加载群组列表失败: \(error)")
                    #endif
                    return []
                }
            }
            .eraseToAnyPublisher()
        
        // 移除 removeDuplicates，确保每次刷新事件都能更新 UI
        // 数据量较小，不需要去重优化
        return Publishers.Merge(initialPublisher, refreshPublisher)
            .eraseToAnyPublisher()
    }
    
    // - Search Groups
    
    /// 搜索群组
    func searchGroups(keyword: String) -> [GroupEntity] {
        do {
            return try groupDAO.searchGroups(ownerId: ownerId, keyword: keyword)
        } catch {
            return []
        }
    }
    
    /// 根据 ID 获取群组
    func getGroupById(_ groupId: Int64) throws -> GroupEntity? {
        return try groupDAO.getGroupById(groupId, ownerId: ownerId)
    }

    func getAllGroupsFromDatabase() -> [GroupEntity] {
        do {
            return try groupDAO.getAllGroups(ownerId: ownerId)
        } catch {
            return []
        }
    }
    
    /// 从服务器获取群置顶消息 ID
    func getGroupTopMessageId(_ groupId: Int64) -> AnyPublisher<Int64?, Error> {
        return networkService.requestPublisher(BoxIMAPI.getGroupInfo(groupId: groupId))
            .map { (group: GroupResponse) -> Int64? in
                return group.topMessage?.id
            }
            .eraseToAnyPublisher()
    }
    
    // - Load Groups
    
    func loadGroups() -> AnyPublisher<Void, Error> {
        let currentOwnerId = self.ownerId // 当前登录用户ID


        return networkService.requestPublisher(BoxIMAPI.getGroupList)
            .handleEvents(receiveOutput: { [weak self] (groups: [GroupResponse]) in
                #if DEBUG
                print("[GroupRepository] API 返回群组数量: \(groups.count)")
                #endif
                // 存储到数据库
                do {
                    let entities = groups.map { group -> GroupEntity in
                        let entity = GroupEntity()
                        entity.id = group.id
                        // ownerId 是当前登录用户ID，不是群主ID
                        entity.ownerId = currentOwnerId
                        entity.name = group.showGroupName ?? group.name
                        entity.headImage = group.headImage
                        entity.headImageThumb = group.headImageThumb
                        // API 返回的 ownerId 是群主ID，存到 creatorId
                        entity.creatorId = group.ownerId ?? 0
                        entity.notice = group.notice
                        entity.remarkGroupName = group.remarkGroupName
                        entity.memberCount = group.memberCount ?? 0
                        entity.isDnd = group.isDnd ?? false
                        entity.isTop = group.isTop ?? false
                        entity.isMuted = group.isMuted ?? false
                        entity.isAllMuted = group.isAllMuted ?? false
                        entity.isAllowInvite = group.isAllowInvite ?? true
                        entity.isAllowShareCard = group.isAllowShareCard ?? true
                        entity.quit = group.quit ?? false
                        entity.dissolve = group.dissolve ?? false
                        entity.isBanned = group.isBanned ?? false
                        entity.reason = group.reason
                        return entity
                    }
                    try self?.groupDAO.insertGroups(entities)
                    #if DEBUG
                    print("[GroupRepository] 群组数据存储成功: \(entities.count) 条")
                    #endif
                    
                    // 群列表人数回填
                    // 1) 优先使用 group/list 返回的 memberCount
                    // 2) 若为 0，先用本地已
                    // 3) 仍为 0 时，主动拉取该群 /group/members/{id} 并回写，避免必须先进入群聊才显示人数
                    guard let dao = self?.groupDAO, let ownerId = self?.ownerId, let self = self else { return }
                    for entity in entities {
                        var count = entity.memberCount
                        if count <= 0 {
                            do {
                                let localMembers = try dao.getGroupMembers(entity.id, ownerId: ownerId)
                                if localMembers.count > 0 {
                                    count = localMembers.count
                                    entity.memberCount = count
                                    try? dao.updateGroup(entity)
                                }
                            } catch { }
                        }
                        if count <= 0 {
                            try? dao.deleteAllGroupMembers(entity.id, ownerId: ownerId)
                            let groupRef = entity
                            self.syncGroupMembers(groupId: groupRef.id)
                                .receive(on: DispatchQueue.main)
                                .sink(
                                    receiveCompletion: { _ in },
                                    receiveValue: { members in
                                        // syncGroupMembers 内部已 insert，返回的是 DB 中 getGroupMembers
                                        let updatedCount = members.count
                                        groupRef.memberCount = updatedCount
                                        try? dao.updateGroup(groupRef)
                                        GlobalStateManager.shared.notifyRefreshGroups()
                                    }
                                )
                                .store(in: &self.cancellables)
                        }
                    }
                    
                    let chatDAO = BoxImDatabase.shared.chatDAO
                    for entity in entities {
                        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, entity.id)
                        // 使用 showGroupName 计算属性
                        try? chatDAO.updateChatInfo(chatId, ownerId: ownerId, showName: entity.showGroupName, headImage: entity.headImageThumb ?? entity.headImage)
                        if let chat = try? chatDAO.getChatById(chatId, ownerId: ownerId) {
                            if chat.isDnd != entity.isDnd {
                                try? chatDAO.setDnd(chatId, ownerId: ownerId, isDnd: entity.isDnd)
                            }
                            if chat.isTop != entity.isTop {
                                try? chatDAO.setTop(chatId, ownerId: ownerId, isTop: entity.isTop)
                            }
                        }
                    }
                    
                    // 触发会话列表刷新
                    let globalStateManager = AppContainer.shared.resolve(GlobalStateManager.self)!
                    globalStateManager.notifyRefreshChats()
                    
                    #if DEBUG
                    print("[GroupRepository]  群组数据存储成功: \(entities.count) 条，已同步更新会话名称")
                    #endif
                } catch {
                    #if DEBUG
                    print("[GroupRepository] Insert groups error: \(error)")
                    #endif
                }
            })
            .map { _ in () }
            .eraseToAnyPublisher()
    }
    
    // - Create Group
    
    /// 创建群组
    func createGroup(name: String, headImage: String?, memberIds: [Int64]) -> AnyPublisher<GroupEntity, Error> {
        let currentOwnerId = self.ownerId
        let dao = self.groupDAO
        let request = CreateGroupRequest(name: name, headImage: headImage, memberIds: memberIds)
        
        return networkService.requestPublisher(BoxIMAPI.createGroup(request))
            .map { (group: GroupResponse) -> GroupEntity in
                let entity = GroupEntity()
                entity.id = group.id
                entity.ownerId = currentOwnerId // 当前登录用户ID


                // 优先使用 showGroupName，其次 name
                entity.name = group.showGroupName ?? group.name
                entity.headImage = group.headImage
                entity.headImageThumb = group.headImageThumb
                entity.creatorId = group.ownerId ?? 0 // API 返回的 ownerId 是群主ID


                entity.notice = group.notice
                entity.remarkGroupName = group.remarkGroupName
                entity.isDnd = group.isDnd ?? false
                entity.isTop = group.isTop ?? false
                entity.isMuted = group.isMuted ?? false
                entity.isAllMuted = group.isAllMuted ?? false
                entity.isAllowInvite = group.isAllowInvite ?? true
                entity.isAllowShareCard = group.isAllowShareCard ?? true
                entity.quit = group.quit ?? false
                entity.dissolve = group.dissolve ?? false
                entity.isBanned = group.isBanned ?? false
                entity.reason = group.reason
                
                // 存储到数据库
                do {
                    try dao.insertGroup(entity)
                } catch {
                    #if DEBUG
                    print("[GroupRepository] Insert group error: \(error)")
                    #endif
                }
                
                return entity
            }
            .eraseToAnyPublisher()
    }
    
    // - Get Group Info
    
    /// 获取群组信息
    func getGroupInfo(_ groupId: Int64) -> AnyPublisher<GroupEntity, Error> {
        let currentOwnerId = self.ownerId
        let dao = self.groupDAO
        
        return networkService.requestPublisher(BoxIMAPI.getGroupInfo(groupId: groupId))
            .map { (group: GroupResponse) -> GroupEntity in
                let entity = GroupEntity()
                entity.id = group.id
                entity.ownerId = currentOwnerId // 当前登录用户ID


                // 优先使用 showGroupName，其次 name
                entity.name = group.showGroupName ?? group.name
                entity.headImage = group.headImage
                entity.headImageThumb = group.headImageThumb
                entity.creatorId = group.ownerId ?? 0 // API 返回的 ownerId 是群主ID


                entity.notice = group.notice
                entity.remarkGroupName = group.remarkGroupName
                entity.isDnd = group.isDnd ?? false
                entity.isTop = group.isTop ?? false
                entity.isMuted = group.isMuted ?? false
                entity.isAllMuted = group.isAllMuted ?? false
                entity.isAllowInvite = group.isAllowInvite ?? true
                entity.isAllowShareCard = group.isAllowShareCard ?? true
                entity.quit = group.quit ?? false
                entity.dissolve = group.dissolve ?? false
                entity.isBanned = group.isBanned ?? false
                entity.reason = group.reason
                
                // 更新数据库
                do {
                    try dao.updateGroup(entity)
                } catch {
                    #if DEBUG
                    print("[GroupRepository] Update group error: \(error)")
                    #endif
                }

                self.syncExistingGroupChatWithGroupEntity(entity)
                GlobalStateManager.shared.notifyRefreshChats()
                
                return entity
            }
            .eraseToAnyPublisher()
    }
    
    // - Delete Group
    
    /// 删除本地群聊数据
    func deleteGroup(_ groupId: Int64) throws {
        try BoxImDatabase.shared.groupDAO.deleteGroup(groupId, ownerId: ownerId)
    }
    
    /// 标记群聊为已退出
    func markGroupQuit(_ groupId: Int64) throws {
        try BoxImDatabase.shared.groupDAO.markGroupQuit(groupId, ownerId: ownerId)
    }
    
    /// 主动加入群聊
    func joinGroup(_ groupId: Int64) -> AnyPublisher<GroupEntity, Error> {
        let currentOwnerId = ownerId
        let dao = groupDAO
        
        return networkService.requestPublisher(BoxIMAPI.joinGroup(groupId: groupId))
            .map { (group: GroupResponse) -> GroupEntity in
                let entity = GroupEntity()
                entity.id = group.id
                entity.ownerId = currentOwnerId
                entity.name = group.showGroupName ?? group.name
                entity.headImage = group.headImage
                entity.headImageThumb = group.headImageThumb
                entity.creatorId = group.ownerId ?? 0
                entity.notice = group.notice
                entity.remarkGroupName = group.remarkGroupName
                entity.isDnd = group.isDnd ?? false
                entity.isTop = group.isTop ?? false
                entity.isMuted = group.isMuted ?? false
                entity.isAllMuted = group.isAllMuted ?? false
                entity.isAllowInvite = group.isAllowInvite ?? true
                entity.isAllowShareCard = group.isAllowShareCard ?? true
                entity.quit = group.quit ?? false
                entity.dissolve = group.dissolve ?? false
                entity.isBanned = group.isBanned ?? false
                entity.reason = group.reason
                
                try? dao.insertGroup(entity)
                self.syncExistingGroupChatWithGroupEntity(entity)
                return entity
            }
            .flatMap { [weak self] entity -> AnyPublisher<GroupEntity, Error> in
                guard let self = self else { return Fail(error: NSError(domain: "GroupRepository", code: -1, userInfo: [NSLocalizedDescriptionKey: "self dealloc"])).eraseToAnyPublisher() }
                return self.syncGroupMembers(groupId: groupId)
                    .map { _ in entity }
                    .eraseToAnyPublisher()
            }
            .handleEvents(receiveOutput: { [weak self] _ in
                let globalStateManager = GlobalStateManager.shared
                globalStateManager.notifyRefreshGroups()
                globalStateManager.notifyRefreshChats()
            })
            .eraseToAnyPublisher()
    }

    /// 通过二维码 token 加入群聊
    func joinGroupByToken(_ groupId: Int64, token: BizTokenResponse) -> AnyPublisher<GroupEntity, Error> {
        let currentOwnerId = ownerId
        let dao = groupDAO
        let request = GroupJoinByTokenRequest(groupId: groupId, token: token)
        
        return networkService.requestPublisher(BoxIMAPI.joinGroupByToken(request))
            .map { (group: GroupResponse) -> GroupEntity in
                let entity = GroupEntity()
                entity.id = group.id
                entity.ownerId = currentOwnerId
                entity.name = group.showGroupName ?? group.name
                entity.headImage = group.headImage
                entity.headImageThumb = group.headImageThumb
                entity.creatorId = group.ownerId ?? 0
                entity.notice = group.notice
                entity.remarkGroupName = group.remarkGroupName
                entity.isDnd = group.isDnd ?? false
                entity.isTop = group.isTop ?? false
                entity.isMuted = group.isMuted ?? false
                entity.isAllMuted = group.isAllMuted ?? false
                entity.isAllowInvite = group.isAllowInvite ?? true
                entity.isAllowShareCard = group.isAllowShareCard ?? true
                entity.quit = group.quit ?? false
                entity.dissolve = group.dissolve ?? false
                entity.isBanned = group.isBanned ?? false
                entity.reason = group.reason
                
                try? dao.insertGroup(entity)
                self.syncExistingGroupChatWithGroupEntity(entity)
                return entity
            }
            .flatMap { [weak self] entity -> AnyPublisher<GroupEntity, Error> in
                guard let self = self else {
                    return Fail(error: NSError(domain: "GroupRepository", code: -1, userInfo: [NSLocalizedDescriptionKey: "self dealloc"])).eraseToAnyPublisher()
                }
                return self.syncGroupMembers(groupId: groupId)
                    .map { _ in entity }
                    .eraseToAnyPublisher()
            }
            .handleEvents(receiveOutput: { _ in
                let globalStateManager = GlobalStateManager.shared
                globalStateManager.notifyRefreshGroups()
                globalStateManager.notifyRefreshChats()
            })
            .eraseToAnyPublisher()
    }
    
    // - Get Group Members
    
    func getGroupMembers(groupId: Int64) throws -> [GroupMemberEntity] {
        return try BoxImDatabase.shared.groupDAO.getGroupMembers(groupId, ownerId: ownerId)
    }
    
    /// 含已退出成员
    func getGroupMembersIncludingQuit(groupId: Int64) throws -> [GroupMemberEntity] {
        return try BoxImDatabase.shared.groupDAO.getGroupMembersIncludingQuit(groupId, ownerId: ownerId)
    }
    
    
    /// 从服务器
    /// - Parameter groupId: 群组ID
    /// - Returns: AnyPublisher<[GroupMemberEntity], Error>
    func syncGroupMembers(groupId: Int64) -> AnyPublisher<[GroupMemberEntity], Error> {
        let currentOwnerId = self.ownerId
        let dao = BoxImDatabase.shared.groupDAO
        
        return networkService.requestPublisher(BoxIMAPI.getGroupMembers(groupId: groupId))
            .handleEvents(receiveOutput: { [weak self] (members: [GroupMemberResponse]) in
                #if DEBUG
                print("[GroupRepository] API 返回群成员数量: \(members.count), groupId=\(groupId)")
                #endif
                
                // 将 API 响应转换为实体并保存到数据库
                let entities = members.map { member -> GroupMemberEntity in
                    let entity = GroupMemberEntity()
                    entity.groupId = member.groupId ?? groupId // 如果 API 没返回 groupId，使用请求参数


                    entity.userId = member.userId
                    entity.ownerId = currentOwnerId
                    entity.nickName = member.nickName ?? ""
                    // 优先缩略图
                    if let thumb = member.headImageThumb?.trimmingCharacters(in: .whitespacesAndNewlines), !thumb.isEmpty {
                        entity.headImage = thumb
                    } else {
                        entity.headImage = member.headImage
                    }
                    entity.remarkNickName = member.remarkNickName
                    // 保存服务器返回的 showNickName
                    entity.showNickName = member.showNickName
                    // 兼容两种服务端返回：isManager 或 role
                    entity.isManager = member.isManager ?? ((member.role ?? 0) >= 1)
                    entity.isMuted = member.isMuted ?? false
                    entity.online = member.online ?? false
                    entity.quit = member.quit ?? false
                    return entity
                }
                
                do {
                    try dao.insertGroupMembers(entities)
                    #if DEBUG
                    print("[GroupRepository] 群成员保存成功: \(entities.count) 条")
                    #endif
                } catch {
                    #if DEBUG
                    print("[GroupRepository] 保存群成员失败: \(error)")
                    #endif
                }
            })
            .map { [weak self] (members: [GroupMemberResponse]) -> [GroupMemberEntity] in
                // 返回保存后从数据库读取的数据
                do {
                    return try self?.groupDAO.getGroupMembers(groupId, ownerId: currentOwnerId) ?? []
                } catch {
                    return []
                }
            }
            .eraseToAnyPublisher()
    }
    
    // - Message Handling
    
    private func setupMessageHandling() {
        // 监听系统消息中的群组相关消息
        messageDispatcher.systemMessagePublisher
            .sink { [weak self] msg in
                self?.handleSystemGroupMessage(msg)
            }
            .store(in: &cancellables)
    }

    /// 处理群组相关系统消息
    private func handleSystemGroupMessage(_ msgData: WsMessageData) {
        let type = msgData.type
        
        // 只处理群组状态相关消息
        guard MessageType.isGroup(type) else { return }
        
        switch type {
        case MessageType.groupNew.rawValue:
            handleGroupNew(msgData)
            
        default:
            // 其他群组状态消息后续按需补齐
            break
        }
    }
    
    /// 处理 GROUP_NEW
    private func handleGroupNew(_ msgData: WsMessageData) {
        let currentOwnerId = ownerId
        guard currentOwnerId > 0 else { return }
        guard let content = msgData.content, !content.isEmpty else { return }
        
        guard let data = content.data(using: .utf8) else { return }
        
        do {
            let group = try JSONDecoder().decode(GroupResponse.self, from: data)
            
            let entity = GroupEntity()
            entity.id = group.id
            entity.ownerId = currentOwnerId // 当前登录用户ID


            // 优先使用 showGroupName，其次 name
            entity.name = group.showGroupName ?? group.name
            entity.headImage = group.headImage
            entity.headImageThumb = group.headImageThumb
            entity.creatorId = group.ownerId ?? 0 // API 返回的 ownerId 是群主ID


            entity.notice = group.notice
            entity.remarkGroupName = group.remarkGroupName
            entity.isDnd = group.isDnd ?? false
            entity.isTop = group.isTop ?? false
            entity.isMuted = group.isMuted ?? false
            entity.isAllMuted = group.isAllMuted ?? false
            entity.isAllowInvite = group.isAllowInvite ?? true
            entity.isAllowShareCard = group.isAllowShareCard ?? true
            entity.quit = group.quit ?? false
            entity.dissolve = group.dissolve ?? false
            entity.isBanned = group.isBanned ?? false
            entity.reason = group.reason
            
            try groupDAO.insertGroup(entity)
            
            #if DEBUG
            print("[GroupRepository] GROUP_NEW 处理完成，已插入群组: id=\(entity.id), name=\(entity.showGroupName)")
            #endif
            
            // 通知刷新群列表，UI 将通过 observeGroups 读取最新数据
            GlobalStateManager.shared.notifyRefreshGroups()
            
        } catch {
            #if DEBUG
            print("[GroupRepository] 解析 GROUP_NEW 内容失败: \(error)")
            #endif
        }
    }
}

// - Group Response Model 

struct GroupResponse: Codable {
    let id: Int64
    let name: String
    let ownerId: Int64? // 群主ID可能为 null


    let headImage: String?
    let headImageThumb: String?
    let notice: String?
    let remarkNickName: String?
    let showNickName: String?
    let showGroupName: String?
    let remarkGroupName: String?
    let memberCount: Int?
    // 这些字段可能为 null，需要设为可选类型
    let isDnd: Bool?
    let isTop: Bool?
    let isMuted: Bool?
    let isAllMuted: Bool?
    let isAllowInvite: Bool?
    let isAllowShareCard: Bool?
    let quit: Bool?
    let dissolve: Bool?
    let isBanned: Bool?
    let reason: String?
    let topMessage: TopMessageResponse?

    enum CodingKeys: String, CodingKey {
        case id, name, ownerId, headImage, headImageThumb, notice, remarkNickName, showNickName, showGroupName, remarkGroupName
        case memberCount
        case member_count
        case isDnd, isTop, isMuted, isAllMuted, isAllowInvite, isAllowShareCard, quit, dissolve, isBanned, reason, topMessage
    }
    
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int64.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        ownerId = try c.decodeIfPresent(Int64.self, forKey: .ownerId)
        headImage = try c.decodeIfPresent(String.self, forKey: .headImage)
        headImageThumb = try c.decodeIfPresent(String.self, forKey: .headImageThumb)
        notice = try c.decodeIfPresent(String.self, forKey: .notice)
        remarkNickName = try c.decodeIfPresent(String.self, forKey: .remarkNickName)
        showNickName = try c.decodeIfPresent(String.self, forKey: .showNickName)
        showGroupName = try c.decodeIfPresent(String.self, forKey: .showGroupName)
        remarkGroupName = try c.decodeIfPresent(String.self, forKey: .remarkGroupName)
        memberCount = try c.decodeIfPresent(Int.self, forKey: .memberCount) ?? c.decodeIfPresent(Int.self, forKey: .member_count)
        isDnd = try c.decodeIfPresent(Bool.self, forKey: .isDnd)
        isTop = try c.decodeIfPresent(Bool.self, forKey: .isTop)
        isMuted = try c.decodeIfPresent(Bool.self, forKey: .isMuted)
        isAllMuted = try c.decodeIfPresent(Bool.self, forKey: .isAllMuted)
        isAllowInvite = try c.decodeIfPresent(Bool.self, forKey: .isAllowInvite)
        isAllowShareCard = try c.decodeIfPresent(Bool.self, forKey: .isAllowShareCard)
        quit = try c.decodeIfPresent(Bool.self, forKey: .quit)
        dissolve = try c.decodeIfPresent(Bool.self, forKey: .dissolve)
        isBanned = try c.decodeIfPresent(Bool.self, forKey: .isBanned)
        reason = try c.decodeIfPresent(String.self, forKey: .reason)
        topMessage = try c.decodeIfPresent(TopMessageResponse.self, forKey: .topMessage)
    }
    
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encodeIfPresent(ownerId, forKey: .ownerId)
        try c.encodeIfPresent(headImage, forKey: .headImage)
        try c.encodeIfPresent(headImageThumb, forKey: .headImageThumb)
        try c.encodeIfPresent(notice, forKey: .notice)
        try c.encodeIfPresent(remarkNickName, forKey: .remarkNickName)
        try c.encodeIfPresent(showNickName, forKey: .showNickName)
        try c.encodeIfPresent(showGroupName, forKey: .showGroupName)
        try c.encodeIfPresent(remarkGroupName, forKey: .remarkGroupName)
        try c.encodeIfPresent(memberCount, forKey: .memberCount)
        try c.encodeIfPresent(isDnd, forKey: .isDnd)
        try c.encodeIfPresent(isTop, forKey: .isTop)
        try c.encodeIfPresent(isMuted, forKey: .isMuted)
        try c.encodeIfPresent(isAllMuted, forKey: .isAllMuted)
        try c.encodeIfPresent(isAllowInvite, forKey: .isAllowInvite)
        try c.encodeIfPresent(isAllowShareCard, forKey: .isAllowShareCard)
        try c.encodeIfPresent(quit, forKey: .quit)
        try c.encodeIfPresent(dissolve, forKey: .dissolve)
        try c.encodeIfPresent(isBanned, forKey: .isBanned)
        try c.encodeIfPresent(reason, forKey: .reason)
        try c.encodeIfPresent(topMessage, forKey: .topMessage)
    }
}

struct TopMessageResponse: Codable {
    let id: Int64?
    let content: String?
}

struct GroupMemberResponse: Codable {
    let id: Int64? // 可能是成员记录 ID


    let groupId: Int64? // API 可能不返回此字段


    let userId: Int64
    let nickName: String?
    let headImage: String?
    let headImageThumb: String?
    let remarkNickName: String?
    let isManager: Bool?
    let role: Int? // 0=普通成员, 1=管理员, 2=群主


    let isMuted: Bool?
    let online: Bool?
    let quit: Bool?
    let version: Int64? // 用于增量更新


    let showNickName: String? // 显示名称


}
