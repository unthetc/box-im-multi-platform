// Feature/Friend/Data/Repository/FriendRepository.swift

import Foundation
import Combine

/// 好友 Repository
final class FriendRepository {
    private let friendDAO: FriendDAO
    private let friendRequestDAO: FriendRequestDAO
    private let tokenManager: TokenManager
    private let networkService: NetworkService
    private let messageDispatcher: MessageDispatcher
    
    private var cancellables = Set<AnyCancellable>()
    
    init(
        friendDAO: FriendDAO,
        friendRequestDAO: FriendRequestDAO,
        tokenManager: TokenManager,
        networkService: NetworkService,
        messageDispatcher: MessageDispatcher
    ) {
        self.friendDAO = friendDAO
        self.friendRequestDAO = friendRequestDAO
        self.tokenManager = tokenManager
        self.networkService = networkService
        self.messageDispatcher = messageDispatcher
        
        setupMessageHandling()
    }
    
    // - Owner ID
    
    var ownerId: Int64 {
        return tokenManager.userId ?? 0
    }
    
    // - Observe Friends
    
    /// 监听好友列表
    /// 使用事件驱动机制，移除 Timer.publish 轮询
    func observeFriends() -> AnyPublisher<[FriendEntity], Never> {
        let globalStateManager = GlobalStateManager.shared
        let currentOwnerId = self.ownerId
        let dao = self.friendDAO
        
        #if DEBUG
        print("[FriendRepository] observeFriends() - ownerId: \(currentOwnerId)")
        #endif
        
        // 初始加载
        let initialFriends: [FriendEntity]
        do {
            initialFriends = try dao.getAllFriends(ownerId: currentOwnerId)
            #if DEBUG
            print("[FriendRepository] 初始加载好友列表: \(initialFriends.count) 条")
            #endif
        } catch {
            #if DEBUG
            print("[FriendRepository] 初始加载好友列表失败: \(error)")
            #endif
            initialFriends = []
        }
        
        // 使用 Merge 合并初始数据和刷新事件触发的数据
        let initialPublisher = Just(initialFriends).eraseToAnyPublisher()
        
        let refreshPublisher = globalStateManager.refreshFriendsEvent
            .map { [weak dao] _ -> [FriendEntity] in
                guard let dao = dao else { return [] }
                do {
                    let friends = try dao.getAllFriends(ownerId: currentOwnerId)
                    #if DEBUG
                    print("[FriendRepository] 刷新事件触发，重新加载好友列表: \(friends.count) 条")
                    #endif
                    return friends
                } catch {
                    #if DEBUG
                    print("[FriendRepository] 刷新加载好友列表失败: \(error)")
                    #endif
                    return []
                }
            }
            .eraseToAnyPublisher()
        
        // 移除 removeDuplicates，确保每次刷新事件都能触发 UI 更新
        // 好友删除/添加后需要立即反映在 UI 上，removeDuplicates 可能会阻止这种更新
        return Publishers.Merge(initialPublisher, refreshPublisher)
            .eraseToAnyPublisher()
    }
    
    // - Load Friends
    
    /// 加载好友列表
    func loadFriends() -> AnyPublisher<Void, Error> {
        return networkService.requestPublisher(BoxIMAPI.getFriendList)
            .handleEvents(receiveOutput: { [weak self] (friends: [Friend]) in
                guard let self = self else { return }
                // 存储到数据库
                // this.friendMap.clear; friends.forEach)
                // 先清空该用户的好友再插入，确保已删除的好友不会残留，数据与服务器完全一致
                do {
                    // 先清空当前用户的所有好友
                    try self.friendDAO.clearAllByOwner(self.ownerId)
                    
                    let entities = friends.map { friend -> FriendEntity in
                        let entity = FriendEntity()
                        entity.id = friend.id
                        entity.ownerId = self.ownerId
                        // 优先使用服务器返回的 showNickName
                        // friend.showNickName = friend.remarkNickName ? friend.remarkNickName: friend.nickName
                        // FriendResponse.showNickName
                        // nickName 字段用于存储用户的显示名称，确保不为空
                        if let showName = friend.showNickName, !showName.isEmpty {
                            entity.nickName = showName
                        } else {
                            let nn = friend.nickName ?? ""
                            entity.nickName = nn.isEmpty ? "用户\(friend.id)" : nn
                        }
                        // 优先使用缩略图
                        entity.headImage = friend.avatarUrl
                        entity.remarkNickName = friend.remarkNickName
                        entity.online = friend.online ?? false
                        entity.isDnd = friend.isDnd ?? false
                        entity.isTop = friend.isTop ?? false
                        entity.companyName = friend.companyName
                        // 保存删除标记
                        // 如果本地已收到 FRIEND_DEL，则以本地“删除覆盖”为准，避免服务端列表短暂不一致导致好友被写回
                        let locallyDeleted = GlobalStateManager.isLocallyDeleted(friendId: friend.id)
                        entity.deleted = (friend.deleted ?? false) || locallyDeleted
                        
                        return entity
                    }
                    try self.friendDAO.insertFriends(entities)
                    
                    let chatDAO = BoxImDatabase.shared.chatDAO
                    for entity in entities {
                        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, entity.id)
                        // 计算显示名称：优先备注名，其次昵称
                        let displayName = (entity.remarkNickName?.isEmpty == false) ? entity.remarkNickName! : entity.nickName
                        try? chatDAO.updateChatInfo(chatId, ownerId: self.ownerId, showName: displayName, headImage: entity.headImage)
                        if let chat = try? chatDAO.getChatById(chatId, ownerId: self.ownerId) {
                            if chat.isDnd != entity.isDnd {
                                try? chatDAO.setDnd(chatId, ownerId: self.ownerId, isDnd: entity.isDnd)
                            }
                            if chat.isTop != entity.isTop {
                                try? chatDAO.setTop(chatId, ownerId: self.ownerId, isTop: entity.isTop)
                            }
                            if chat.companyName != entity.companyName {
                                try? chatDAO.setCompanyName(chatId, ownerId: self.ownerId, companyName: entity.companyName)
                            }
                        }
                    }
                    
                    // 触发会话列表刷新
                    let globalStateManager = AppContainer.shared.resolve(GlobalStateManager.self)!
                    globalStateManager.notifyRefreshChats()
                    
                    #if DEBUG
                    print("[FriendRepository]  保存好友列表成功: \(entities.count) 人，已同步更新会话名称")
                    #endif
                } catch {
                    #if DEBUG
                    print("[FriendRepository] Insert friends error: \(error)")
                    #endif
                }
            })
            .map { (_: [Friend]) -> Void in () }
            .eraseToAnyPublisher()
    }
    
    // - Search User
    
    /// 搜索用户
    func searchUser(keyword: String) -> AnyPublisher<[UserInfo], Error> {
        return networkService.requestPublisher(BoxIMAPI.searchUser(keyword: keyword))
    }
    
    // - Search Friends 
    
    /// 从数据库获取所有好友
    func getAllFriendsFromDatabase() -> [FriendEntity] {
        do {
            return try friendDAO.getAllFriends(ownerId: ownerId)
        } catch {
            #if DEBUG
            print("[FriendRepository] 从数据库获取好友失败: \(error)")
            #endif
            return []
        }
    }
    
    /// 本地搜索好友
    func searchFriends(keyword: String) -> [FriendEntity] {
        do {
            return try friendDAO.searchFriends(ownerId: ownerId, keyword: keyword)
        } catch {
            return []
        }
    }
    
    // - Add Friend
    
    /// 发送好友申请
    func sendFriendRequest(friendId: Int64, message: String?) -> AnyPublisher<EmptyResponse, Error> {
        let request = AddFriendRequest(friendId: friendId, message: message)
        return networkService.requestPublisher(BoxIMAPI.addFriend(request))
    }
    
    // - Friend Request
    
    /// 获取好友申请列表
    func loadFriendRequests() -> AnyPublisher<[FriendRequestEntity], Error> {
        // 调用 API 获取好友申请列表
        return Future { [weak self] promise in
            guard let self = self else {
                promise(.failure(NSError(domain: "FriendRepository", code: -1)))
                return
            }
            do {
                let requests = try self.friendRequestDAO.getAllRequests(ownerId: self.ownerId)
                promise(.success(requests))
            } catch {
                promise(.failure(error))
            }
        }
        .eraseToAnyPublisher()
    }
    
    func approveFriendRequest(_ requestId: Int64) -> AnyPublisher<Void, Error> {
        // 调用 API
        return Future { promise in
            promise(.success(()))
        }
        .eraseToAnyPublisher()
    }
    
    /// 拒绝好友申请
    func rejectFriendRequest(_ requestId: Int64) -> AnyPublisher<Void, Error> {
        // 调用 API 拒绝申请
        return Future { promise in
            promise(.success(()))
        }
        .eraseToAnyPublisher()
    }
    
    func acceptFriendRequest(requestId: Int64) -> AnyPublisher<Void, Error> {
        return networkService.requestPublisher(BoxIMAPI.acceptFriendRequest(requestId: requestId))
            .map { (_: EmptyResponse) -> Void in () }
            .eraseToAnyPublisher()
    }
    
    /// 获取待处理好友申请数量
    func getPendingRequestCount() -> Int {
        do {
            return try friendRequestDAO.getPendingCount(ownerId: ownerId)
        } catch {
            return 0
        }
    }
    
    /// 根据 ID 获取好友
    func getFriendById(_ friendId: Int64) throws -> FriendEntity? {
        return try friendDAO.getFriendById(friendId, ownerId: ownerId)
    }
    
    /// 检查是否是好友
    /// 返回 true 表示是好友且未被删除
    func isFriend(_ friendId: Int64) -> Bool {
        do {
            if let friend = try friendDAO.getFriendById(friendId, ownerId: ownerId) {
                // 好友存在且未被删除
                return !friend.deleted
            }
            return false
        } catch {
            #if DEBUG
            print("[FriendRepository] 检查好友关系失败: \(error)")
            #endif
            return false
        }
    }
    
    /// 根据 ID 获取好友申请
    func getRequestById(_ requestId: Int64) throws -> FriendRequestInfo? {
        // 从数据库获取
        return nil
    }
    
    // - Update Friend
    
    /// 更新好友备注
    func updateFriendRemark(_ friendId: Int64, remark: String?) -> AnyPublisher<Void, Error> {
        let request = UpdateFriendRemarkRequest(friendId: friendId, remarkNickName: remark ?? "")
        let currentOwnerId = self.ownerId
        let dao = self.friendDAO

        return networkService.requestPublisher(BoxIMAPI.updateFriend(request))
            .handleEvents(receiveOutput: { (_: Friend) in
                do {
                    // 成功后需要
                    try dao.updateRemark(friendId, ownerId: currentOwnerId, remark: remark)

                    // 确保会话列表与好友备注一致
                    let chatDAO = BoxImDatabase.shared.chatDAO
                    let chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, friendId)
                    let friend = try dao.getFriendById(friendId, ownerId: currentOwnerId)
                    let displayName = (remark?.isEmpty == false)
                        ? (remark ?? "")
                        : (friend?.nickName ?? "用户\(friendId)")
                    try? chatDAO.updateChatInfo(chatId, ownerId: currentOwnerId, showName: displayName, headImage: friend?.headImage)

                    let globalStateManager = AppContainer.shared.resolve(GlobalStateManager.self)!
                    globalStateManager.notifyRefreshFriends()
                    globalStateManager.notifyRefreshChats()
                } catch {
                    #if DEBUG
                    print("[FriendRepository] updateFriendRemark 本地更新失败: \(error)")
                    #endif
                }
            })
            .map { (_: Friend) -> Void in () }
            .eraseToAnyPublisher()
    }
    
    /// 删除好友
    func deleteFriend(_ friendId: Int64) -> AnyPublisher<Void, Error> {
        let currentOwnerId = self.ownerId
        let dao = self.friendDAO
        
        return networkService.requestPublisher(BoxIMAPI.deleteFriend(friendId: friendId))
            .handleEvents(receiveOutput: { (_: EmptyResponse) in
                // 软删除好友
                do {
                    try dao.deleteFriend(friendId, ownerId: currentOwnerId)
                    // 触发好友列表刷新
                    if let globalStateManager = AppContainer.shared.resolve(GlobalStateManager.self) {
                        globalStateManager.notifyRefreshFriends()
                    }
                    #if DEBUG
                    print("[FriendRepository]  已删除好友: friendId=\(friendId)，已触发刷新")
                    #endif
                } catch {
                    #if DEBUG
                    print("[FriendRepository] Delete friend error: \(error)")
                    #endif
                }
            })
            .map { (_: EmptyResponse) -> Void in () }
            .eraseToAnyPublisher()
    }
    
    // - Message Handling
    
    private func setupMessageHandling() {
        // 监听系统消息中的好友相关消息
        messageDispatcher.systemMessagePublisher
            .sink { _ in
                // 处理好友相关系统消息
                // - FRIEND_REQ_APPLY: 添加申请
                // - FRIEND_REQ_APPROVE/REJECT/RECALL: 删除申请
                // - FRIEND_NEW: 添加好友
                // - FRIEND_DEL: 删除好友
            }
            .store(in: &cancellables)
    }
    
    // - Add Friend From JSON
    
    /// 从 JSON 立即添加好友到本地数据库
    /// 收到 FRIEND_NEW 消息时调用，无需等待网络请求
    /// - Parameter jsonString: 好友信息 JSON 字符串
    /// - Returns: 添加成功返回好友ID，失败返回 nil
    func addFriendFromJson(_ jsonString: String) -> Int64? {
        let currentOwnerId = self.ownerId
        guard currentOwnerId != 0 else { return nil }
        
        do {
            // 解析 JSON
            guard let data = jsonString.data(using: .utf8) else {
                #if DEBUG
                print("[FriendRepository] 无法转换 JSON 字符串为 Data")
                #endif
                return nil
            }
            
            let decoder = JSONDecoder()
            let friend = try decoder.decode(Friend.self, from: data)
            
            #if DEBUG
            print("[FriendRepository] [新好友] 解析成功: id=\(friend.id), nickName=\(friend.nickName), displayName=\(friend.displayName)")
            #endif
            
            // 转换为数据库实体
            let entity = FriendEntity()
            entity.id = friend.id
            entity.ownerId = currentOwnerId
            // 优先使用 displayName
            let baseNick = friend.nickName ?? ""
            entity.nickName = friend.displayName.isEmpty ? baseNick : friend.displayName
            // 优先使用缩略图
            entity.headImage = friend.avatarUrl
            entity.remarkNickName = friend.remarkNickName
            entity.online = friend.online ?? false
            entity.isDnd = friend.isDnd ?? false
            entity.isTop = friend.isTop ?? false
            entity.companyName = friend.companyName
            entity.deleted = friend.deleted ?? false
            
            // 保存到数据库
            try friendDAO.insertFriend(entity)
            
            // chatStore.updateChatFromUser updateChatInfo
            let chatDAO = BoxImDatabase.shared.chatDAO
            let chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, friend.id)
            try? chatDAO.updateChatInfo(chatId, ownerId: currentOwnerId, showName: entity.nickName, headImage: entity.headImage)
            
            #if DEBUG
            print("[FriendRepository] [新好友]  已添加到数据库并更新会话: friendId=\(friend.id), chatId=\(chatId)")
            #endif
            
            return friend.id
        } catch {
            #if DEBUG
            print("[FriendRepository] [新好友] 解析或保存失败: \(error), json=\(jsonString)")
            #endif
            return nil
        }
    }
    
    /// 更新好友信息
    /// 当好友修改头像或昵称时，更新本地好友数据
    func updateFriendInfo(friendId: Int64, nickName: String?, headImage: String?) {
        do {
            guard let existing = try friendDAO.getFriendById(friendId, ownerId: ownerId) else {
                return
            }
            
            // 只有信息有变化时才更新
            let newNickName = nickName ?? existing.nickName
            let newHeadImage = headImage ?? existing.headImage
            
            if existing.nickName != newNickName || existing.headImage != newHeadImage {
                existing.nickName = newNickName
                existing.headImage = newHeadImage
                try friendDAO.updateFriend(existing)
                
                #if DEBUG
                print("[FriendRepository] updateFriendInfo: friendId=\(friendId), nickName: \(existing.nickName) -> \(newNickName)")
                #endif
            }
        } catch {
            #if DEBUG
            print("[FriendRepository] updateFriendInfo 失败: friendId=\(friendId), error=\(error)")
            #endif
        }
    }
}

// - Friend Model 

struct Friend: Codable {
    let id: Int64
    let nickName: String?
    let headImage: String?
    let headImageThumb: String? // 缩略图


    let remarkNickName: String?
    let showNickName: String? // 服务器返回的显示名称


    /// 服务端部分条目可能返回 null，解码失败会导致整表加载失败
    let online: Bool?
    let isDnd: Bool?
    let isTop: Bool?
    let companyName: String?
    let deleted: Bool? // 服务器返回的删除标记



    enum CodingKeys: String, CodingKey {
        case id, nickName, headImage, headImageThumb, remarkNickName, showNickName
        case online, isDnd, isTop, companyName, deleted
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int64.self, forKey: .id)
        nickName = try container.decodeIfPresent(String.self, forKey: .nickName)
        headImage = try container.decodeIfPresent(String.self, forKey: .headImage)
        headImageThumb = try container.decodeIfPresent(String.self, forKey: .headImageThumb)
        remarkNickName = try container.decodeIfPresent(String.self, forKey: .remarkNickName)
        showNickName = try container.decodeIfPresent(String.self, forKey: .showNickName)
        online = container.decodeBoolFlexible(forKey: .online)
        isDnd = container.decodeBoolFlexible(forKey: .isDnd)
        isTop = container.decodeBoolFlexible(forKey: .isTop)
        companyName = try container.decodeIfPresent(String.self, forKey: .companyName)
        deleted = container.decodeBoolFlexible(forKey: .deleted)
    }
    
    /// 获取头像 URL
    var avatarUrl: String? {
        // 优先使用缩略图，其次原图
        if let thumb = headImageThumb, !thumb.isEmpty {
            return thumb
        }
        return headImage
    }
    
    /// 获取显示名称
    var displayName: String {
        // 优先使用服务器返回的 showNickName
        if let showName = showNickName, !showName.isEmpty {
            return showName
        }
        // 其次使用备注名
        if let remark = remarkNickName, !remark.isEmpty {
            return remark
        }
        // 最后使用昵称
        return nickName ?? ""
    }
}
