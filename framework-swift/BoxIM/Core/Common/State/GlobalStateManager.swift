
import Foundation
import Combine
import AudioToolbox
import AVFoundation

/// 新消息提示事件
struct MessageTipEvent {
    let chatId: String
    let chatName: String
    let messageType: Int
    let content: String
    let isGroup: Bool
}

/// 分享群信息
struct ShareGroupInfo {
    let groupId: Int64
    let groupName: String
    let headImage: String?
}

/// 分享用户名片信息
struct ShareUserCardInfo {
    let userId: Int64
    let nickName: String
    let headImage: String?
}

/// 好友消息事件
struct FriendMessageEvent {
    let type: Int // 消息类型：70-申请, 71-, 72-拒绝, 73-撤回, 80-新好友, 81-删除


    let content: String? // 消息内容


    let sendId: Int64 // 发送者 ID


}

/// globalData 和各 Store 的全局状态
final class GlobalStateManager {
    static let shared = GlobalStateManager()
    
    private init() {}
    
    
    /// 用于存储一次性订阅
    private var cancellables = Set<AnyCancellable>()
    
    // - 未读消息计数
    
    private let totalUnreadCountSubject = CurrentValueSubject<Int, Never>(0)
    var totalUnreadCount: AnyPublisher<Int, Never> {
        totalUnreadCountSubject.eraseToAnyPublisher()
    }
    
    private let friendRequestCountSubject = CurrentValueSubject<Int, Never>(0)
    var friendRequestCount: AnyPublisher<Int, Never> {
        friendRequestCountSubject.eraseToAnyPublisher()
    }
    
    // - 离线消息加载状态
    
    private let isLoadingOfflineMessagesSubject = CurrentValueSubject<Bool, Never>(false)
    var isLoadingOfflineMessages: AnyPublisher<Bool, Never> {
        isLoadingOfflineMessagesSubject.eraseToAnyPublisher()
    }
    
    /// 当前是否正在加载离线消息
    var isLoadingOfflineMessagesValue: Bool {
        isLoadingOfflineMessagesSubject.value
    }
    
    // - 应用初始化状态
    
    private let isAppInitializedSubject = CurrentValueSubject<Bool, Never>(false)
    var isAppInitialized: AnyPublisher<Bool, Never> {
        isAppInitializedSubject.eraseToAnyPublisher()
    }
    
    // - 消息
    
    /// 用于后台返回前台时的轻量级"正在
    /// 与 isLoadingOfflineMessages 不，此状态不阻塞 UI
    private let isSyncingMessagesSubject = CurrentValueSubject<Bool, Never>(false)
    var isSyncingMessages: AnyPublisher<Bool, Never> {
        isSyncingMessagesSubject.eraseToAnyPublisher()
    }
    var isSyncingMessagesValue: Bool {
        isSyncingMessagesSubject.value
    }
    
    // - 刷新事件
    
    private let refreshChatsEventSubject = PassthroughSubject<Void, Never>()
    var refreshChatsEvent: AnyPublisher<Void, Never> {
        refreshChatsEventSubject.eraseToAnyPublisher()
    }
    
    private let refreshFriendsEventSubject = PassthroughSubject<Void, Never>()
    var refreshFriendsEvent: AnyPublisher<Void, Never> {
        refreshFriendsEventSubject.eraseToAnyPublisher()
    }
    
    // - 好友消息事件
    
    /// 好友申请事件
    private let friendRequestEventSubject = PassthroughSubject<FriendMessageEvent, Never>()
    var friendRequestEvent: AnyPublisher<FriendMessageEvent, Never> {
        friendRequestEventSubject.eraseToAnyPublisher()
    }
    
    /// 处理好友相关消息
    func handleFriendMessage(type: Int, content: String?, sendId: Int64) {
        #if DEBUG
        print("[GlobalStateManager] 处理好友消息: type=\(type), sendId=\(sendId)")
        #endif
        
        // 发送好友消息事件
        let event = FriendMessageEvent(type: type, content: content, sendId: sendId)
        friendRequestEventSubject.send(event)
        
        // 根据消息类型更新状态
        switch type {
        case MessageType.friendReqApply.rawValue:
            // 好友申请：增加申请计数，刷新好友申请列表
            incrementFriendRequestCount()
            notifyRefreshFriends()
            
        case MessageType.friendReqRecall.rawValue:
            // 对方撤回好友申请：减少申请计数并刷新好友申请列表/入口
            decrementFriendRequestCount()
            notifyRefreshFriends()

        case MessageType.friendReqApprove.rawValue,
             MessageType.friendReqReject.rawValue:
            // 好友申请被处理：先从服务器，再触发刷新，用户信息页 getFriendById 才能拿到最新状态
            if let friendRepository = AppContainer.shared.resolve(FriendRepository.self) {
                friendRepository.loadFriends()
                    .sink(
                        receiveCompletion: { [weak self] completion in
                            if case .failure(let error) = completion {
                                #if DEBUG
                                print("[GlobalStateManager] 好友申请处理后 loadFriends 失败: \(error)")
                                #endif
                            }
                            // loadFriends 完成后再通知，用户信息页 loadUserInfo 时 getFriendById 才能拿到
                            self?.notifyRefreshFriends()
                        },
                        receiveValue: { _ in }
                    )
                    .store(in: &cancellables)
            } else {
                notifyRefreshFriends()
            }
            
        case MessageType.friendNew.rawValue:
            // 先立即从 content 解析好友信息并添加到本地数据库，无需等待网络请求
            if let friendRepository = AppContainer.shared.resolve(FriendRepository.self) {
                if let jsonContent = content, !jsonContent.isEmpty {
                    if let friendId = friendRepository.addFriendFromJson(jsonContent) {
                        #if DEBUG
                        print("[GlobalStateManager]  新好友已立即添加: friendId=\(friendId)")
                        #endif
                        // 立即触发刷新，让 UI 马上更新
                        notifyRefreshFriends()
                        notifyRefreshChats()
                    } else {
                        #if DEBUG
                        print("[GlobalStateManager]  解析好友信息失败，将依赖后续 loadFriends 同步")
                        #endif
                    }
                }
                
                // 收到新好友后，移除本地“删除覆盖”，避免后续 loadFriends 仍强制 deleted=true
                Self.removeLocallyDeletedFriendId(friendId: sendId)
                
                friendRepository.loadFriends()
                    .sink(
                        receiveCompletion: { [weak self] completion in
                            if case .failure(let error) = completion {
                                #if DEBUG
                                print("[GlobalStateManager] 加载好友列表失败: \(error)")
                                #endif
                            } else {
                                #if DEBUG
                                print("[GlobalStateManager]  好友列表已重新加载")
                                #endif
                                // 在 loadFriends 完成后再次触发刷新，确保数据库完全
                                self?.notifyRefreshFriends()
                            }
                        },
                        receiveValue: { _ in }
                    )
                    .store(in: &cancellables)
            }
            
        case MessageType.friendDel.rawValue:
            // 删除好友
            let ownerId = TokenManager.shared.userId ?? 0
            if ownerId > 0 {
                do {
                    // 记录本地“删除覆盖”，避免 loadFriends 的服务端列表把它写回未删除状态
                    Self.addLocallyDeletedFriendId(friendId: sendId)
                    
                    let friendDAO = BoxImDatabase.shared.friendDAO
                    try friendDAO.deleteFriend(sendId, ownerId: ownerId)
                    
                    // 删除对应私聊会话
                    let chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, sendId)
                    if let chatRepository = AppContainer.shared.resolve(ChatRepository.self) {
                        try? chatRepository.deleteChat(chatId)
                    } else {
                        try? BoxImDatabase.shared.chatDAO.deleteChat(chatId, ownerId: ownerId)
                    }
                    
                    #if DEBUG
                    print("[GlobalStateManager] FRIEND_DEL 本地已软删除: ownerId=\(ownerId), friendId=\(sendId), chatId=\(chatId)")
                    #endif
                } catch {
                    #if DEBUG
                    print("[GlobalStateManager] FRIEND_DEL 本地软删除失败: ownerId=\(ownerId), friendId=\(sendId), error=\(error)")
                    #endif
                }
                
                // 立即刷新 UI
                notifyRefreshFriends()
                notifyRefreshChats()
            }
            
            if let friendRepository = AppContainer.shared.resolve(FriendRepository.self) {
                friendRepository.loadFriends()
                    .sink(
                        receiveCompletion: { [weak self] completion in
                            #if DEBUG
                            if case .failure(let error) = completion {
                                print("[GlobalStateManager] FRIEND_DEL loadFriends 失败: \(error)")
                            } else {
                                print("[GlobalStateManager] FRIEND_DEL loadFriends 成功")
                            }
                            #endif
                            // 无论成功失败，都通知一次刷新，避免网络失败导致 UI 永久不更新
                            self?.notifyRefreshFriends()
                        },
                        receiveValue: { _ in }
                    )
                    .store(in: &cancellables)
            } else {
                notifyRefreshFriends()
            }
            
        default:
            break
        }
    }
    
    /// 增加好友申请计数
    private func incrementFriendRequestCount() {
        let current = friendRequestCountSubject.value
        #if DEBUG
        print("[FriendNav] incrementFriendRequestCount: \(current) -> \(current + 1)")
        #endif
        friendRequestCountSubject.send(current + 1)
    }

    /// 减少好友申请计数
    private func decrementFriendRequestCount() {
        let current = friendRequestCountSubject.value
        let next = max(0, current - 1)
        #if DEBUG
        print("[FriendNav] decrementFriendRequestCount: \(current) -> \(next)")
        #endif
        guard next != current else { return }
        friendRequestCountSubject.send(next)
    }
    
    private let refreshGroupsEventSubject = PassthroughSubject<Void, Never>()
    var refreshGroupsEvent: AnyPublisher<Void, Never> {
        refreshGroupsEventSubject.eraseToAnyPublisher()
    }
    
    // 用户信息刷新事件
    private let refreshUserInfoEventSubject = PassthroughSubject<Void, Never>()
    var refreshUserInfoEvent: AnyPublisher<Void, Never> {
        refreshUserInfoEventSubject.eraseToAnyPublisher()
    }
    
    // - 用户状态事件
    
    private let userBannedEventSubject = PassthroughSubject<String, Never>()
    var userBannedEvent: AnyPublisher<String, Never> {
        userBannedEventSubject.eraseToAnyPublisher()
    }
    
    private let userUnregisteredEventSubject = PassthroughSubject<Void, Never>()
    var userUnregisteredEvent: AnyPublisher<Void, Never> {
        userUnregisteredEventSubject.eraseToAnyPublisher()
    }
    
    private let forceLogoutEventSubject = PassthroughSubject<String, Never>()
    var forceLogoutEvent: AnyPublisher<String, Never> {
        forceLogoutEventSubject.eraseToAnyPublisher()
    }
    
    // - 消息提示事件
    
    private let messageTipEventSubject = PassthroughSubject<MessageTipEvent, Never>()
    var messageTipEvent: AnyPublisher<MessageTipEvent, Never> {
        messageTipEventSubject.eraseToAnyPublisher()
    }
    
    // - 更新方法
    
    func updateTotalUnreadCount(_ count: Int) {
        totalUnreadCountSubject.send(count)
    }
    
    func incrementUnreadCount() {
        totalUnreadCountSubject.send(totalUnreadCountSubject.value + 1)
    }
    
    func updateFriendRequestCount(_ count: Int) {
        // 只有值真正变化时才发布，避免触发不必要的 UI 重绘导致导航闪退
        guard friendRequestCountSubject.value != count else {
            #if DEBUG
            print("[FriendNav] updateFriendRequestCount: value unchanged (\(count)), skipping")
            #endif
            return
        }
        #if DEBUG
        print("[FriendNav] updateFriendRequestCount: \(friendRequestCountSubject.value) -> \(count)")
        #endif
        friendRequestCountSubject.send(count)
    }
    
    func setLoadingOfflineMessages(_ loading: Bool) {
        isLoadingOfflineMessagesSubject.send(loading)
    }
    
    func setAppInitialized(_ initialized: Bool) {
        isAppInitializedSubject.send(initialized)
    }
    
    /// 设置消息
    func setSyncingMessages(_ syncing: Bool) {
        isSyncingMessagesSubject.send(syncing)
    }
    
    // - 刷新通知方法
    
    func notifyRefreshChats() {
        refreshChatsEventSubject.send(())
    }
    
    func notifyRefreshFriends() {
        #if DEBUG
        print("[GlobalStateManager] 触发刷新好友列表")
        #endif
        refreshFriendsEventSubject.send(())
    }
    
    func notifyRefreshGroups() {
        #if DEBUG
        print("[GlobalStateManager] 触发刷新群聊列表")
        #endif
        refreshGroupsEventSubject.send(())
    }
    
    /// 通知刷新用户信息
    /// 当用户资料修改成功后调用，通知"我的"页面刷新显示
    func notifyRefreshUserInfo() {
        #if DEBUG
        print("[GlobalStateManager] 触发刷新用户信息")
        #endif
        refreshUserInfoEventSubject.send(())
    }
    
    // - 用户状态方法
    
    func notifyUserBanned(_ reason: String) {
        #if DEBUG
        print("[GlobalStateManager] 用户被封禁: \(reason)")
        #endif
        userBannedEventSubject.send(reason)
    }
    
    func notifyUserUnregistered() {
        #if DEBUG
        print("[GlobalStateManager] 用户账号已注销(WS 54)")
        #endif
        userUnregisteredEventSubject.send(())
    }
    
    func notifyForceLogout(_ reason: String = "账号在其他设备登录") {
        #if DEBUG
        print("[GlobalStateManager] 强制登出: \(reason)")
        #endif
        forceLogoutEventSubject.send(reason)
    }
    
    // - 消息提示方法
    
    /// 通知新消息提示
    func notifyNewMessage(_ event: MessageTipEvent) {
        #if DEBUG
        print("[GlobalStateManager] 新消息提示: chatId=\(event.chatId), type=\(event.messageType)")
        #endif
        messageTipEventSubject.send(event)
    }
    
    // - 转发消息
    
    /// 要转发的消息列表
    private var _forwardMessages: [Any]? = nil
    var forwardMessages: [Any]? {
        return _forwardMessages
    }
    
    /// 转发选中的用户ID列表
    private var _forwardSelectedUserIds: Set<Int64>? = nil
    var forwardSelectedUserIds: Set<Int64>? {
        return _forwardSelectedUserIds
    }
    
    func setForwardMessages(_ messages: [Any]) {
        _forwardMessages = messages
        #if DEBUG
        print("[GlobalStateManager] [转发] 设置转发消息: \(messages.count) 条")
        #endif
    }
    
    func setForwardSelectedUserIds(_ userIds: Set<Int64>) {
        _forwardSelectedUserIds = userIds
        #if DEBUG
        print("[GlobalStateManager] [转发] 设置选中用户: \(userIds.count) 个")
        #endif
    }
    
    func clearForwardMessages() {
        _forwardMessages = nil
        _forwardSelectedUserIds = nil
        #if DEBUG
        print("[GlobalStateManager] [转发] 清除转发消息")
        #endif
    }
    
    // - 分享群聊
    
    /// 要分享的群信息
    private var _shareGroupInfo: ShareGroupInfo? = nil
    var shareGroupInfo: ShareGroupInfo? {
        return _shareGroupInfo
    }
    
    func setShareGroupInfo(groupId: Int64, groupName: String, headImage: String?) {
        _shareGroupInfo = ShareGroupInfo(groupId: groupId, groupName: groupName, headImage: headImage)
        #if DEBUG
        print("[GlobalStateManager] [分享群聊] 设置群信息: groupId=\(groupId), groupName=\(groupName)")
        #endif
    }
    
    func clearShareGroupInfo() {
        _shareGroupInfo = nil
        #if DEBUG
        print("[GlobalStateManager] [分享群聊] 清除群信息")
        #endif
    }

    // - 分享联系人
    
    /// 要分享的用户信息
    private var _shareUserCardInfo: ShareUserCardInfo? = nil
    var shareUserCardInfo: ShareUserCardInfo? {
        return _shareUserCardInfo
    }
    
    func setShareUserCardInfo(userId: Int64, nickName: String, headImage: String?) {
        _shareUserCardInfo = ShareUserCardInfo(userId: userId, nickName: nickName, headImage: headImage)
        #if DEBUG
        print("[GlobalStateManager] [分享联系人] 设置用户信息: userId=\(userId), nickName=\(nickName)")
        #endif
    }
    
    func clearShareUserCardInfo() {
        _shareUserCardInfo = nil
        #if DEBUG
        print("[GlobalStateManager] [分享联系人] 清除用户信息")
        #endif
    }
    
    // - 群置顶消息
    
    /// 群置顶消息更新事件
    /// groupId, value: topMessageId
    private let groupTopMessageEventSubject = PassthroughSubject<(Int64, Int64?), Never>()
    var groupTopMessageEvent: AnyPublisher<(Int64, Int64?), Never> {
        groupTopMessageEventSubject.eraseToAnyPublisher()
    }
    
    /// 通知群置顶消息更新
    func notifyGroupTopMessageChanged(groupId: Int64, messageId: Int64?) {
        #if DEBUG
        print("[GlobalStateManager] [置顶消息] 通知更新: groupId=\(groupId), messageId=\(messageId?.description ?? "nil")")
        #endif
        groupTopMessageEventSubject.send((groupId, messageId))
    }
    
    // - 消息提示音
    
    /// 上次播放提示音的时间
    private var lastPlayAudioTime: TimeInterval = 0
    
    /// 消息提示音播放器
    private var audioTipPlayer: AVAudioPlayer?
    
    /// 初始化消息提示音
    private func setupAudioTip() {
        // 加载提示音文件
        let extensions = ["mp3", "wav", "m4a", "caf"]
        for ext in extensions {
            if let url = Bundle.main.url(forResource: "tip", withExtension: ext) {
                audioTipPlayer = try? AVAudioPlayer(contentsOf: url)
                audioTipPlayer?.prepareToPlay()
                #if DEBUG
                print("[GlobalStateManager] 已加载消息提示音: tip.\(ext)")
                #endif
                break
            }
        }
        
        #if DEBUG
        if audioTipPlayer == nil {
            print("[GlobalStateManager]  未找到消息提示音文件 (tip.mp3/wav/m4a/caf)")
        }
        #endif
    }
    
    /// 播放消息提示音
    /// 条件：用户设置开启了提示音 && 播放间隔 > 1秒
    func playAudioTip() {
        // 检查用户是否开启了消息提示音
        let isAudioTipEnabled = UserDefaults.standard.object(forKey: "isAudioTip") as? Bool ?? true
        guard isAudioTipEnabled else {
            #if DEBUG
            print("[GlobalStateManager] 消息提示音已关闭")
            #endif
            return
        }
        
        // 播放间隔必须大于1秒
        let currentTime = Date().timeIntervalSince1970
        let interval = currentTime - lastPlayAudioTime
        guard interval > 1.0 else {
            #if DEBUG
            print("[GlobalStateManager] 提示音播放间隔太短: \(String(format: "%.2f", interval))s")
            #endif
            return
        }
        
        // 懒加载提示音
        if audioTipPlayer == nil {
            setupAudioTip()
        }
        
        // 更新播放时间
        lastPlayAudioTime = currentTime
        
        // 播放提示音
        if let player = audioTipPlayer {
            player.currentTime = 0 // 重置到开头


            player.play()
            #if DEBUG
            print("[GlobalStateManager]  播放消息提示音")
            #endif
        } else {
            // 无提示音文件，播放系统提示音
            AudioServicesPlaySystemSound(1007) // 系统消息提示音


            #if DEBUG
            print("[GlobalStateManager]  播放系统提示音 (1007)")
            #endif
        }
    }
    
    // - 清理方法
    
    func clear() {
        #if DEBUG
        print("[GlobalStateManager] 清理全局状态")
        #endif
        totalUnreadCountSubject.send(0)
        friendRequestCountSubject.send(0)
        isLoadingOfflineMessagesSubject.send(false)
        isSyncingMessagesSubject.send(false) // 重置


        _forwardMessages = nil
        _forwardSelectedUserIds = nil
        _shareGroupInfo = nil
        _shareUserCardInfo = nil
    }
}

// - Local deletion override 

extension GlobalStateManager {
    static let locallyDeletedFriendIdsKey = "locallyDeletedFriendIds"
    
    static func addLocallyDeletedFriendId(friendId: Int64) {
        var set = Set(UserDefaults.standard.array(forKey: locallyDeletedFriendIdsKey) as? [Int64] ?? [])
        set.insert(friendId)
        UserDefaults.standard.set(Array(set), forKey: locallyDeletedFriendIdsKey)
        #if DEBUG
        print("[GlobalStateManager] locallyDeletedFriendIds +\(friendId) -> \(set.count)")
        #endif
    }
    
    static func removeLocallyDeletedFriendId(friendId: Int64) {
        var set = Set(UserDefaults.standard.array(forKey: locallyDeletedFriendIdsKey) as? [Int64] ?? [])
        set.remove(friendId)
        UserDefaults.standard.set(Array(set), forKey: locallyDeletedFriendIdsKey)
        #if DEBUG
        print("[GlobalStateManager] locallyDeletedFriendIds -\(friendId) -> \(set.count)")
        #endif
    }
    
    static func isLocallyDeleted(friendId: Int64) -> Bool {
        let list = UserDefaults.standard.array(forKey: locallyDeletedFriendIdsKey) as? [Int64] ?? []
        return list.contains(friendId)
    }
}
