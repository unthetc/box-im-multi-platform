
import Foundation
import Combine

/// 应用状态管理器
final class AppStateManager {
    static let shared = AppStateManager()
    
    private let tokenManager: TokenManager
    private let webSocketManager: WebSocketManager
    private let messageDispatcher: MessageDispatcher
    private let globalStateManager: GlobalStateManager
    private let chatRepository: ChatRepository
    private let friendRepository: FriendRepository
    private let groupRepository: GroupRepository
    
    private var cancellables = Set<AnyCancellable>()
    
    /// 离线消息拉取超时
    private let offlineFetchTimeout: TimeInterval = 30
    
    private var syncTimeoutWorkItem: DispatchWorkItem?
    
    // - 初始化状态标志
    
    /// 是否是首次初始化
    /// 首次初始化时会阻塞 UI 显示"正在初始化"
    /// 重连时不阻塞 UI，只显示轻量级的"正在
    private var isFirstInitialization = true
    
    /// 是否已调用过 initialize，防止重复调用
    private var hasInitialized = false
    
    private init() {
        tokenManager = TokenManager.shared
        webSocketManager = WebSocketManager.shared
        messageDispatcher = MessageDispatcher.shared
        globalStateManager = GlobalStateManager.shared
        
        // 从依赖注入容器获取 Repository
        chatRepository = AppContainer.shared.resolve(ChatRepository.self)!
        friendRepository = AppContainer.shared.resolve(FriendRepository.self)!
        groupRepository = AppContainer.shared.resolve(GroupRepository.self)!
        
        setupWebSocketListener()
        setupGlobalStateListener()
    }
    
    
    private func setupWebSocketListener() {
        // 监听 WebSocket 连接成功
        webSocketManager.statePublisher
            .sink { [weak self] state in
                #if DEBUG
                print("[AppStateManager] WebSocket state changed: \(state)")
                #endif
                if state == .connected {
                    self?.onWebSocketConnected()
                }
            }
            .store(in: &cancellables)
    }
    
    
    /// 初始化应用
    /// 此方法只应在应用启动时调用一次，内部会检查防止重复调用
    func initialize() {
        // 防止重复初始化
        guard !hasInitialized else {
            #if DEBUG
            print("[AppStateManager] initialize() 已调用过，跳过重复初始化")
            #endif
            return
        }
        hasInitialized = true
        
        #if DEBUG
        print("[AppStateManager] initialize() - 开始首次初始化")
        #endif
        
        // 连接 WebSocket
        webSocketManager.connect()
        
        // 加载本地数据
        loadLocalData()
    }
    
    /// 加载本地数据
    /// 此方法主要触发刷新事件，让 UI 从数据库加载并显示本地数据
    private func loadLocalData() {
        #if DEBUG
        print("[AppStateManager] 加载本地数据（触发刷新事件）")
        #endif
        
        // 触发刷新事件，让 UI 从数据库加载本地数据
        // 由于使用了事件驱动机制
        // 这些方法会自动从数据库加载数据，这里只需要触发刷新事件即可
        
        // 刷新会话列表
        globalStateManager.notifyRefreshChats()
        
        // 刷新好友列表
        globalStateManager.notifyRefreshFriends()
        
        // 刷新群组列表
        globalStateManager.notifyRefreshGroups()
        
        // 刷新未读消息计数
        refreshTotalUnreadCount()
        
    }
    
    /// WebSocket 连接成功后的处理
    /// 区分首次初始化和重连
    /// - 首次初始化：阻塞 UI 显示"正在初始化"
    /// - 重连：后台静默，只显示轻量级"正在，不阻塞 UI
    private func onWebSocketConnected() {
        #if DEBUG
        print("[AppStateManager] onWebSocketConnected - isFirstInitialization=\(isFirstInitialization)")
        #endif
        
        if isFirstInitialization {
            // 首次初始化：阻塞 UI 显示"正在初始化"
            #if DEBUG
            print("[AppStateManager] 首次初始化 - 阻塞 UI 加载离线消息")
            #endif
            messageDispatcher.setAppInitialized(false)
            messageDispatcher.setLoadingOfflineMessages(true)
            globalStateManager.setAppInitialized(false)
            globalStateManager.setLoadingOfflineMessages(true)
        } else {
            // 重连：后台静默，不阻塞 UI
            // 只设置 isSyncingMessages 显示轻量级提示
            #if DEBUG
            print("[AppStateManager] 重连 - 后台静默同步离线消息")
            #endif
            globalStateManager.setSyncingMessages(true)
            scheduleSyncTimeout()
            // 不设置 isAppInitialized = false，避免阻塞 UI
        }
        
        // 拉取离线消息
        pullOfflineMessages()
    }
    
    /// 拉取离线消息
    private func pullOfflineMessages() {
        let startTime = Date()
        var privateMessages: [WsMessageData] = []
        var groupMessages: [WsMessageData] = []
        
        // chatStore.privateMsgMaxId/groupMsgMaxId
        // 从数据库和持久化存储中获取最大 ID，取两者的最大值
        // 这样即使退出登录清空了数据库，也能使用之前保存的最大 ID
        guard let userId = tokenManager.userId else {
            #if DEBUG
            print("[AppStateManager] userId 为空，跳过加载离线消息")
            #endif
            finishOfflineMessageLoading()
            return
        }
        
        do {
            let dbPrivateMaxId = try chatRepository.getMaxPrivateMessageId()
            let dbGroupMaxId = try chatRepository.getMaxGroupMessageId()
            let savedPrivateMaxId = tokenManager.getMaxPrivateMessageId(userId: userId)
            let savedGroupMaxId = tokenManager.getMaxGroupMessageId(userId: userId)
            
            let maxPrivateId = max(dbPrivateMaxId, savedPrivateMaxId)
            let maxGroupId = max(dbGroupMaxId, savedGroupMaxId)
            
            #if DEBUG
            print("[AppStateManager] 数据库ID: privateMax=\(dbPrivateMaxId), groupMax=\(dbGroupMaxId)")
            print("[AppStateManager] 持久化ID: privateMax=\(savedPrivateMaxId), groupMax=\(savedGroupMaxId)")
            print("[AppStateManager] Loading offline messages: privateMinId=\(maxPrivateId), groupMinId=\(maxGroupId)")
            #endif
            
            // 并行加载私聊和群聊离线消息
            let privatePublisher: AnyPublisher<[WsMessageData], Error> = networkService.requestPublisher(BoxIMAPI.loadPrivateOffline(minId: maxPrivateId))
            let groupPublisher: AnyPublisher<[WsMessageData], Error> = networkService.requestPublisher(BoxIMAPI.loadGroupOffline(minId: maxGroupId))
            
            Publishers.Zip(privatePublisher, groupPublisher)
                .timeout(.seconds(Int(offlineFetchTimeout)), scheduler: DispatchQueue.main)
                .receive(on: DispatchQueue.main)
                .sink(
                    receiveCompletion: { [weak self] completion in
                        switch completion {
                        case .failure(let error):
                            #if DEBUG
                            print("[AppStateManager] Load offline messages error: \(error)")
                            #endif
                            self?.finishOfflineMessageLoading()
                        case .finished:
                            break
                        }
                    },
                    receiveValue: { [weak self] privateMessages, groupMessages in
                        #if DEBUG
                        print("[AppStateManager] Received offline messages: private=\(privateMessages.count), group=\(groupMessages.count)")
                        #endif
                        self?.processOfflineMessages(privateMessages: privateMessages, groupMessages: groupMessages, startTime: startTime)
                        self?.finishOfflineMessageLoading()
                    }
                )
                .store(in: &cancellables)
            
        } catch {
            #if DEBUG
            print("[AppStateManager] Get max message ID error: \(error)")
            #endif
            finishOfflineMessageLoading()
        }
    }
    
    /// 处理离线消息
    /// 使用批量处理方法，提升性能
    private func processOfflineMessages(privateMessages: [WsMessageData], groupMessages: [WsMessageData], startTime: Date) {
        guard let userId = tokenManager.userId else { return }
        
        do {
            // 批量处理私聊离线消息
            if !privateMessages.isEmpty {
                try chatRepository.processOfflineMessages(privateMessages, isGroup: false)
                
                // chatStore.insertMessage 中更新 privateMsgMaxId
                // 保存最大消息 ID 到持久化存储
                // id 是可选类型，需要先过滤掉 nil 值
                let privateIds: [Int64] = privateMessages.compactMap { $0.id }
                if let maxId = privateIds.max(), maxId > 0 {
                    tokenManager.saveMaxPrivateMessageId(userId: userId, maxId: maxId)
                }
            }
            
            // 批量处理群聊离线消息
            if !groupMessages.isEmpty {
                try chatRepository.processOfflineMessages(groupMessages, isGroup: true)
                
                // chatStore.insertMessage 中更新 groupMsgMaxId
                // 保存最大消息 ID 到持久化存储
                // id 是可选类型，需要先过滤掉 nil 值
                let groupIds: [Int64] = groupMessages.compactMap { $0.id }
                if let maxId = groupIds.max(), maxId > 0 {
                    tokenManager.saveMaxGroupMessageId(userId: userId, maxId: maxId)
                }
            }
            
            #if DEBUG
            let totalTime = Date().timeIntervalSince(startTime)
            print("[AppStateManager] Processed \(privateMessages.count) private messages and \(groupMessages.count) group messages in \(totalTime)s")
            #endif
        } catch {
            #if DEBUG
            print("[AppStateManager] Process offline messages error: \(error)")
            #endif
        }
    }
    
    /// 完成离线消息加载
    /// 区分首次初始化和重连的完成处理
    private func finishOfflineMessageLoading() {
        #if DEBUG
        print("[AppStateManager] finishOfflineMessageLoading - isFirstInitialization=\(isFirstInitialization)")
        #endif
        
        if isFirstInitialization {
            // 首次初始化完成：解除 UI 阻塞
            globalStateManager.setLoadingOfflineMessages(false)
            messageDispatcher.setLoadingOfflineMessages(false)
            
            // 设置应用初始化完成
            globalStateManager.setAppInitialized(true)
            messageDispatcher.setAppInitialized(true)
            
            // 标记首次初始化已完成，后续重连不再阻塞 UI
            isFirstInitialization = false
            
            #if DEBUG
            print("[AppStateManager] 首次初始化完成，后续重连将不再阻塞 UI")
            #endif
        } else {
            syncTimeoutWorkItem?.cancel()
            syncTimeoutWorkItem = nil
            globalStateManager.setSyncingMessages(false)
            
            #if DEBUG
            print("[AppStateManager] 重连同步完成")
            #endif
        }
        
        // 刷新缓冲区消息
        messageDispatcher.flushBufferedMessages()
        
        // 刷新未读消息计数
        refreshTotalUnreadCount()
        
        // 触发会话刷新事件
        globalStateManager.notifyRefreshChats()
        
        // 将 notifyRefreshFriends/Groups 移到网络请求完成后
        // 避免 ViewModel 收到事件时数据库还没更新，导致重复发起网络请求
        syncFriendsAndGroups()
    }
    
    private func setupGlobalStateListener() {
        // 监听刷新事件，更新未读消息计数
        globalStateManager.refreshChatsEvent
            .sink { [weak self] _ in
                self?.refreshTotalUnreadCount()
            }
            .store(in: &cancellables)
        
        // 监听 WebSocket 异地登录强制下线事件
        // > forceLogoutPublisher
        // 行为：弹出提示并退出到登录页
        messageDispatcher.forceLogoutPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in
                #if DEBUG
                print("[AppStateManager] 收到 WebSocket 强制下线事件（cmd=2）")
                #endif
                self?.globalStateManager.notifyForceLogout("账号在其他设备登录")
            }
            .store(in: &cancellables)
    }
    
    /// 刷新总未读消息计数
    private func refreshTotalUnreadCount() {
        do {
            let totalUnread = try chatRepository.getTotalUnreadCount()
            globalStateManager.updateTotalUnreadCount(totalUnread)
        } catch {
            #if DEBUG
            print("[AppStateManager] Refresh total unread count error: \(error)")
            #endif
        }
    }
    
    /// 网络请求完成后再发送刷新事件，避免 ViewModel 重复发起网络请求
    private func syncFriendsAndGroups() {
        friendRepository.loadFriends()
            .sink(
                receiveCompletion: { [weak self] completion in
                    // 无论成功失败都发送刷新事件，确保 UI 能读取到最新数据
                    self?.globalStateManager.notifyRefreshFriends()
                    #if DEBUG
                    if case .failure(let error) = completion {
                        print("[AppStateManager] syncFriends 失败: \(error)")
                    } else {
                        print("[AppStateManager] syncFriends 完成，已发送 notifyRefreshFriends")
                    }
                    #endif
                },
                receiveValue: { _ in }
            )
            .store(in: &cancellables)

        groupRepository.loadGroups()
            .sink(
                receiveCompletion: { [weak self] completion in
                    // 无论成功失败都发送刷新事件，确保 UI 能读取到最新数据
                    self?.globalStateManager.notifyRefreshGroups()
                    #if DEBUG
                    if case .failure(let error) = completion {
                        print("[AppStateManager] syncGroups 失败: \(error)")
                    } else {
                        print("[AppStateManager] syncGroups 完成，已发送 notifyRefreshGroups")
                    }
                    #endif
                },
                receiveValue: { _ in }
            )
            .store(in: &cancellables)
        
        // 加载表情包专辑
        StickerManager.shared.loadAlbums()
            .sink(
                receiveCompletion: { _ in },
                receiveValue: { _ in }
            )
            .store(in: &cancellables)
    }
    
    
    /// 退出登录
    /// - Parameter clearLocalData: 是否清空本地聊天记录
    /// 默认 false：只清除内存状态和登录态，保留本地消息，避免未读计数与消息列表不一致
    func logout(clearLocalData: Bool) {
        #if DEBUG
        print("[AppStateManager] Logout - 开始清除用户内存状态")
        #endif

        PushCidReporter.shared.removeOnLogout()
        
        let userId = tokenManager.userId
        
        // 1. 断开 WebSocket
        webSocketManager.disconnect()
        
        // 2. 清空消息缓冲区和 handler pending
        messageDispatcher.clearBuffers()
        messageDispatcher.resetHandlerReady()
        
        globalStateManager.clear()
        
        // 4. 清理本地数据
        do {
            // 始终清除内存消息缓存
            messageCacheManager.clearAll()
            
            if clearLocalData, let uid = userId {
                // 用户选择清空聊天记录：清除数据库 + 清除离线消息游标
                BoxImDatabase.shared.cleanDatabase(ownerId: uid)
                tokenManager.clearMaxMessageIds(userId: uid)
                #if DEBUG
                print("[AppStateManager] Logout - 已清空本地数据库和离线消息游标（ownerId=\(uid)）")
                #endif
            } else {
                #if DEBUG
                print("[AppStateManager] Logout - 仅清除内存缓存，保留本地数据库数据")
                #endif
            }
        } catch {
            #if DEBUG
            print("[AppStateManager] Logout - 清除缓存/数据库失败: \(error)")
            #endif
        }
        
        // 5. 清空 Token
        tokenManager.clearTokens()
        
        // 6. 重置状态
        messageDispatcher.setAppInitialized(false)
        globalStateManager.setAppInitialized(false)
        
        // 7. 重置初始化标志，以便下次登录时能正常初始化
        isFirstInitialization = true
        hasInitialized = false
        
        #if DEBUG
        print("[AppStateManager] Logout - 完成（数据库数据已保留）")
        #endif
    }
    
    /// 仅重置初始化标志
    /// 重新登录后会执行完整的 initialize
    func resetInitializationFlag() {
        isFirstInitialization = true
        hasInitialized = false
    }

    // - Offline sync fallback 

    private var offlineSyncInFlight = false

    /// - 覆盖“WS 看似已连接但后台期间存在断档”的情况
    /// - 不阻塞 UI
    func requestOfflineSync(reason: String) {
        guard tokenManager.isLoggedIn else { return }
        if offlineSyncInFlight { return }
        if globalStateManager.isLoadingOfflineMessagesValue { return }
        if globalStateManager.isSyncingMessagesValue { return }

        offlineSyncInFlight = true
        #if DEBUG
        print("[AppStateManager] [离线消息兜底] requestOfflineSync reason=\(reason)")
        #endif

        // 仅在 WS 业务已登录时做补拉；否则等待正常 onWebSocketConnected 触发
        guard webSocketManager.currentState == .connected else {
            offlineSyncInFlight = false
            return
        }

        globalStateManager.setSyncingMessages(true)
        let delays: [TimeInterval] = [0, 2, 5, 10]
        var attempt = 0

        func runAttempt() {
            let delay = delays[min(attempt, delays.count - 1)]
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self = self else { return }
                attempt += 1
                self.pullOfflineMessagesWithFinish { success in
                    #if DEBUG
                    print("[AppStateManager] [离线消息兜底] attempt=\(attempt) success=\(success) reason=\(reason)")
                    #endif
                    if success || attempt >= delays.count {
                        self.globalStateManager.setSyncingMessages(false)
                        self.offlineSyncInFlight = false
                        return
                    }
                    runAttempt()
                }
            }
        }

        runAttempt()
    }

    /// 在不改变初始化状态的前提下复用离线拉取逻辑
    private func pullOfflineMessagesWithFinish(_ completion: @escaping (Bool) -> Void) {
        let startTime = Date()
        guard let userId = tokenManager.userId else {
            completion(false)
            return
        }

        do {
            let dbPrivateMaxId = try chatRepository.getMaxPrivateMessageId()
            let dbGroupMaxId = try chatRepository.getMaxGroupMessageId()
            let savedPrivateMaxId = tokenManager.getMaxPrivateMessageId(userId: userId)
            let savedGroupMaxId = tokenManager.getMaxGroupMessageId(userId: userId)
            let maxPrivateId = max(dbPrivateMaxId, savedPrivateMaxId)
            let maxGroupId = max(dbGroupMaxId, savedGroupMaxId)

            let privatePublisher: AnyPublisher<[WsMessageData], Error> = networkService.requestPublisher(BoxIMAPI.loadPrivateOffline(minId: maxPrivateId))
            let groupPublisher: AnyPublisher<[WsMessageData], Error> = networkService.requestPublisher(BoxIMAPI.loadGroupOffline(minId: maxGroupId))

            Publishers.Zip(privatePublisher, groupPublisher)
                .timeout(.seconds(Int(offlineFetchTimeout)), scheduler: DispatchQueue.main)
                .receive(on: DispatchQueue.main)
                .sink(
                    receiveCompletion: { completionState in
                        if case .failure = completionState {
                            completion(false)
                        }
                    },
                    receiveValue: { [weak self] privateMessages, groupMessages in
                        guard let self = self else { return }
                        self.processOfflineMessages(privateMessages: privateMessages, groupMessages: groupMessages, startTime: startTime)
                        self.messageDispatcher.flushBufferedMessages()
                        self.refreshTotalUnreadCount()
                        self.globalStateManager.notifyRefreshChats()
                        completion(true)
                    }
                )
                .store(in: &cancellables)
        } catch {
            completion(false)
        }
    }
    
    // - Sync Timeout
    
    private func scheduleSyncTimeout() {
        syncTimeoutWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            if self.globalStateManager.isSyncingMessagesValue {
                #if DEBUG
                print("[AppStateManager] ⚠️ isSyncingMessages 超时 (\(self.offlineFetchTimeout)s)，强制清除")
                #endif
                self.globalStateManager.setSyncingMessages(false)
            }
        }
        syncTimeoutWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + offlineFetchTimeout, execute: workItem)
    }
    
    
    var networkService: NetworkService {
        return NetworkService.shared
    }
    
    private var messageCacheManager: MessageCacheManager {
        return AppContainer.shared.resolve(MessageCacheManager.self)!
    }
}
