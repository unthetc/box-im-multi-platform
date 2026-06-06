// Feature/Chat/Domain/ViewModel/ChatListViewModel.swift

import Foundation
import Combine
import SwiftUI

enum ChatInitPhase {
    case ready
    case connectingSocket
    case syncingMessages
    case networkSwitching
    case reconnecting
}

/// 聊天列表 ViewModel
@MainActor
final class ChatListViewModel: ObservableObject {
    @Published var chats: [ChatEntity] = []
    @Published var drafts: [String: String] = [:] // > draft content

    @Published var isLoading: Bool = false
    @Published var isConnecting: Bool = false
    @Published var isConnected: Bool = false
    @Published var isInitializing: Bool = false
    @Published var isSyncing: Bool = false // 轻量级


    @Published var initPhase: ChatInitPhase = .ready
    @Published var errorMessage: String?
    @Published var searchText: String = ""
    @Published var showSearch: Bool = false
    @Published var isSearching: Bool = false // 搜索状态


    @Published var searchResults: [MessageSearchResult] = [] // 搜索结果


    
    private let chatRepository: ChatRepository
    private let webSocketManager: WebSocketManager
    private let messageDispatcher: MessageDispatcher
    private let globalStateManager: GlobalStateManager
    private var cancellables = Set<AnyCancellable>()
    private var searchTask: Task<Void, Never>? // 搜索任务


    private var hasEverInitialized = false
    
    init(
        chatRepository: ChatRepository,
        webSocketManager: WebSocketManager,
        messageDispatcher: MessageDispatcher,
        globalStateManager: GlobalStateManager
    ) {
        self.chatRepository = chatRepository
        self.webSocketManager = webSocketManager
        self.messageDispatcher = messageDispatcher
        self.globalStateManager = globalStateManager
        
        #if DEBUG
        print("[ChatListViewModel] 初始化")
        #endif
        
        setupObservers()
    }
    
    
    private func setupObservers() {
        // 监听会话列表
        chatRepository.observeChats()
            .receive(on: DispatchQueue.main)
            .assign(to: &$chats)

        // 初始加载草稿
        loadDrafts()

        // 草稿变化通过 notifyRefreshChats 驱动，监听刷新事件并重载草稿
        globalStateManager.refreshChatsEvent
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.loadDrafts()
            }
            .store(in: &cancellables)
        
        // 监听 WebSocket 连接状态
        webSocketManager.statePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                guard let self = self else { return }
                self.isConnected = state == .connected
                self.isConnecting = state == .connecting || state == .reconnecting
                self.updateInitPhase()
            }
            .store(in: &cancellables)
        
        // 监听离线消息加载状态
        globalStateManager.isLoadingOfflineMessages
            .receive(on: DispatchQueue.main)
            .sink { [weak self] loading in
                guard let self = self else { return }
                self.isLoading = loading
                self.updateInitPhase()
            }
            .store(in: &cancellables)
        
        // 监听应用初始化状态
        globalStateManager.isAppInitialized
            .receive(on: DispatchQueue.main)
            .sink { [weak self] initialized in
                guard let self = self else { return }
                if initialized {
                    self.hasEverInitialized = true
                }
                self.isInitializing = !initialized
                self.updateInitPhase()
            }
            .store(in: &cancellables)
        
        // 监听消息
        globalStateManager.isSyncingMessages
            .receive(on: DispatchQueue.main)
            .sink { [weak self] syncing in
                guard let self = self else { return }
                self.isSyncing = syncing
                self.updateInitPhase()
            }
            .store(in: &cancellables)
        
        // 监听强制下线事件
        globalStateManager.forceLogoutEvent
            .receive(on: DispatchQueue.main)
            .sink { [weak self] reason in
                #if DEBUG
                print("[ChatListViewModel] 收到强制登出事件: \(reason)")
                #endif
                // Token 失效，立即清除本地数据并触发重新登录
                // AppState 会显示登录弹窗，但为了确保立即跳转，这里也触发登出
                // getApp.$vm.exit 会清除数据并跳转登录
                Task { @MainActor in
                    // 清除 Token
                    TokenManager.shared.clearTokens()
                    // 通知 AppState 执行登出
                    NotificationCenter.default.post(name: NSNotification.Name("UserDidLogout"), object: nil)
                }
            }
            .store(in: &cancellables)
        
        // 因为 observeChats 内部已经监听了该事件并自动更新 chats
        // 重复监听会导致死循环
    }

    private func updateInitPhase() {
        if isLoading || isSyncing {
            initPhase = .syncingMessages
            return
        }
        // 冷启动，保持“
        if isInitializing && !hasEverInitialized && isConnected {
            initPhase = .syncingMessages
            return
        }
        if isConnecting && !hasEverInitialized {
            initPhase = .connectingSocket
            return
        }
        if isConnecting && hasEverInitialized {
            initPhase = .networkSwitching
            return
        }
        if !isConnected && hasEverInitialized {
            initPhase = .reconnecting
            return
        }
        if isInitializing {
            initPhase = .connectingSocket
            return
        }
        initPhase = .ready
    }

    private func loadDrafts() {
        guard let ownerId = TokenManager.shared.userId, ownerId > 0 else {
            drafts = [:]
            return
        }
        DispatchQueue.global(qos: .utility).async {
            let list = (try? BoxImDatabase.shared.draftDAO.getAllDrafts(ownerId: ownerId)) ?? []
            let map = Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0.content) })
            DispatchQueue.main.async {
                self.drafts = map
            }
        }
    }
    
    // - Computed Properties
    
    /// 过滤后的会话列表
    var filteredChats: [ChatEntity] {
        let sorted = chats.sorted { (a, b) -> Bool in
            // 置顶优先
            if a.isTop != b.isTop {
                return a.isTop
            }
            // 按时间倒序
            return a.lastSendTime > b.lastSendTime
        }
        
        if searchText.isEmpty {
            return sorted
        }
        
        return sorted.filter { chat in
            // 消息内容命中统一走 searchMessages，并在 DAO 层仅检索文本消息，避免 JSON 内容误命中
            chat.showName.localizedCaseInsensitiveContains(searchText) ||
            (drafts[chat.id]?.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }
    
    
    func refresh() {
        // 触发刷新事件，observeChats 的 Publisher 会自动更新数据
        globalStateManager.notifyRefreshChats()
    }
    
    /// 删除会话
    func deleteChat(_ chat: ChatEntity) {
        do {
            try chatRepository.deleteChat(chat.id)
            // 删除后刷新列表
            globalStateManager.notifyRefreshChats()
            #if DEBUG
            print("[ChatListViewModel] 删除会话: \(chat.id)")
            #endif
        } catch {
            errorMessage = BoxImStrings.localized("operation_failed")
            #if DEBUG
            print("[ChatListViewModel] 删除会话失败: \(error)")
            #endif
        }
    }
    
    /// 置顶/取消置顶会话
    func toggleTopChat(_ chat: ChatEntity) {
        let newIsTop = !chat.isTop
        
        // 解析 chatId 获取类型和目标 ID
        let parts = chat.id.split(separator: "_")
        guard parts.count == 2, let targetId = Int64(parts[1]) else {
            #if DEBUG
            print("[ChatListViewModel] 置顶会话失败: 无效的 chatId=\(chat.id)")
            #endif
            return
        }
        
        let chatType = String(parts[0])
        
        // 调用 API 并
        if chatType == ChatEntity.TYPE_PRIVATE {
            // 私聊：调用好友 API 并
            let request = FriendTopRequest(friendId: targetId, isTop: newIsTop)
            NetworkService.shared.requestPublisher(BoxIMAPI.setFriendTop(request))
                .receive(on: DispatchQueue.main)
                .sink(
                    receiveCompletion: { [weak self] completion in
                        if case .failure(let error) = completion {
                            self?.errorMessage = BoxImStrings.localized("operation_failed")
                            #if DEBUG
                            print("[ChatListViewModel] 置顶会话 API 失败: \(error)")
                            #endif
                        }
                    },
                    receiveValue: { [weak self] (_: EmptyResponse) in
                        // API 成功后，更新本地数据库
                        do {
                            // 1. 更新 ChatEntity
                            try self?.chatRepository.setTopChat(chat.id, isTop: newIsTop)
                            
                            // 2.
                            let friendRepository = AppContainer.shared.resolve(FriendRepository.self)!
                            let friendDAO = BoxImDatabase.shared.friendDAO
                            let ownerId = TokenManager.shared.userId ?? 0
                            try friendDAO.setTop(targetId, ownerId: ownerId, isTop: newIsTop)
                            
                            // 3. 刷新列表
                            self?.globalStateManager.notifyRefreshChats()
                            
                            #if DEBUG
                            print("[ChatListViewModel]  置顶会话成功: chatId=\(chat.id), isTop=\(newIsTop)")
                            #endif
                        } catch {
                            self?.errorMessage = BoxImStrings.localized("operation_failed")
                            #if DEBUG
                            print("[ChatListViewModel]  置顶会话更新本地数据失败: \(error)")
                            #endif
                        }
                    }
                )
                .store(in: &cancellables)
        } else if chatType == ChatEntity.TYPE_GROUP {
            // 群聊：调用群组 API 并
            let request = GroupTopRequest(groupId: targetId, isTop: newIsTop)
            NetworkService.shared.requestPublisher(BoxIMAPI.setGroupTop(request))
                .receive(on: DispatchQueue.main)
                .sink(
                    receiveCompletion: { [weak self] completion in
                        if case .failure(let error) = completion {
                            self?.errorMessage = BoxImStrings.localized("operation_failed")
                            #if DEBUG
                            print("[ChatListViewModel] 置顶会话 API 失败: \(error)")
                            #endif
                        }
                    },
                    receiveValue: { [weak self] (_: EmptyResponse) in
                        // API 成功后，更新本地数据库
                        do {
                            // 1. 更新 ChatEntity
                            try self?.chatRepository.setTopChat(chat.id, isTop: newIsTop)
                            
                            // 2.
                            let groupDAO = BoxImDatabase.shared.groupDAO
                            let ownerId = TokenManager.shared.userId ?? 0
                            try groupDAO.setTop(targetId, ownerId: ownerId, isTop: newIsTop)
                            
                            // 3. 刷新列表
                            self?.globalStateManager.notifyRefreshChats()
                            
                            #if DEBUG
                            print("[ChatListViewModel]  置顶会话成功: chatId=\(chat.id), isTop=\(newIsTop)")
                            #endif
                        } catch {
                            self?.errorMessage = BoxImStrings.localized("operation_failed")
                            #if DEBUG
                            print("[ChatListViewModel]  置顶会话更新本地数据失败: \(error)")
                            #endif
                        }
                    }
                )
                .store(in: &cancellables)
        }
    }
    
    /// 标记已读
    func markAsRead(_ chat: ChatEntity) {
        do {
            try chatRepository.resetUnreadCount(chat.id)
            if chat.type == ChatEntity.TYPE_PRIVATE {
                // 私聊
                if let targetId = Int64(chat.id.replacingOccurrences(of: "PRIVATE_", with: "")) {
                    chatRepository.markPrivateRead(friendId: targetId)
                }
            } else if chat.type == ChatEntity.TYPE_GROUP {
                // 群聊
                if let groupId = Int64(chat.id.replacingOccurrences(of: "GROUP_", with: "")) {
                    chatRepository.markGroupRead(groupId: groupId)
                }
            }
            // 操作后刷新列表
            globalStateManager.notifyRefreshChats()
            #if DEBUG
            print("[ChatListViewModel] 标记已读: \(chat.id)")
            #endif
        } catch {
            errorMessage = BoxImStrings.localized("operation_failed")
            #if DEBUG
            print("[ChatListViewModel] 标记已读失败: \(error)")
            #endif
        }
    }
    
    /// 搜索消息
    func searchMessages(keyword: String) {
        // 取消之前的搜索任务
        searchTask?.cancel()
        
        if keyword.isEmpty {
            isSearching = false
            searchResults = []
            return
        }
        
        searchTask = Task { @MainActor in
            // 防抖：延迟 300ms
            try? await Task.sleep(nanoseconds: 300_000_000)
            
            guard !Task.isCancelled else { return }
            
            isSearching = true
            
            do {
                guard let ownerId = TokenManager.shared.userId else { return }
                let messageDAO = BoxImDatabase.shared.messageDAO
                
                // 1. 获取每个会话的匹配数量
                let matchCounts = try messageDAO.getMatchCountByChat(ownerId: ownerId, keyword: keyword)
                let matchCountsDict = Dictionary(uniqueKeysWithValues: matchCounts.map { ($0.chatId, $0.count) })
                
                // 2. 获取匹配的消息
                let matchedMessages = try messageDAO.searchMessagesGlobal(ownerId: ownerId, keyword: keyword, limit: 100)
                
                // 3. 按会话分组，取每个会话最新的匹配消息
                let messagesByChat = Dictionary(grouping: matchedMessages) { $0.chatId }
                
                // 4. 构建搜索结果
                let results = messagesByChat.compactMap { (chatId, messages) -> MessageSearchResult? in
                    guard let latestMessage = messages.first else { return nil }
                    let chat = chats.first { $0.id == chatId }
                    let count = matchCountsDict[chatId] ?? messages.count
                    
                    // 0=私聊, 1=群聊
                    let chatType: Int
                    if let chat = chat {
                        chatType = chat.type == ChatEntity.TYPE_PRIVATE ? 0 : 1
                    } else {
                        chatType = chatId.hasPrefix("PRIVATE_") ? 0 : 1
                    }
                    
                    return MessageSearchResult(
                        chatId: chatId,
                        chatType: chatType,
                        targetId: chat?.targetId ?? 0,
                        showName: chat?.showName ?? chatId,
                        headImage: chat?.headImage,
                        matchCount: count,
                        latestMessage: MatchedMessage(
                            messageId: latestMessage.id,
                            content: latestMessage.content ?? "",
                            sendTime: latestMessage.sendTime,
                            senderName: "" // MessageEntity 中没有发送者昵称字段


                        )
                    )
                }.sorted { $0.latestMessage.sendTime > $1.latestMessage.sendTime }
                
                guard !Task.isCancelled else { return }
                
                isSearching = false
                searchResults = results
                
                #if DEBUG
                print("[ChatListViewModel] 消息搜索完成: 关键词=\(keyword), 匹配会话=\(results.count)个")
                #endif
            } catch {
                guard !Task.isCancelled else { return }
                
                isSearching = false
                searchResults = []
                errorMessage = BoxImStrings.localized("search_failed")
                
                #if DEBUG
                print("[ChatListViewModel] 消息搜索失败: \(error)")
                #endif
            }
        }
    }
    
    /// 清除搜索结果
    func clearSearchResults() {
        searchTask?.cancel()
        isSearching = false
        searchResults = []
    }
    
    /// 切换免打扰状态
    func toggleDndChat(_ chat: ChatEntity) {
        let newIsDnd = !chat.isDnd
        
        // 解析 chatId 获取类型和目标 ID
        let parts = chat.id.split(separator: "_")
        guard parts.count == 2, let targetId = Int64(parts[1]) else {
            #if DEBUG
            print("[ChatListViewModel] 免打扰失败: 无效的 chatId=\(chat.id)")
            #endif
            return
        }
        
        let chatType = String(parts[0])
        
        // 调用 API 并
        if chatType == ChatEntity.TYPE_PRIVATE {
            // 私聊：调用好友 API 并
            let request = FriendDndRequest(friendId: targetId, isDnd: newIsDnd)
            NetworkService.shared.requestPublisher(BoxIMAPI.setFriendDnd(request))
                .receive(on: DispatchQueue.main)
                .sink(
                    receiveCompletion: { [weak self] completion in
                        if case .failure(let error) = completion {
                            self?.errorMessage = BoxImStrings.localized("operation_failed")
                            #if DEBUG
                            print("[ChatListViewModel] 免打扰 API 失败: \(error)")
                            #endif
                        }
                    },
                    receiveValue: { [weak self] (_: EmptyResponse) in
                        // API 成功后，更新本地数据库
                        do {
                            // 1. 更新 ChatEntity
                            try self?.chatRepository.setDndChat(chat.id, isDnd: newIsDnd)
                            
                            // 2.
                            let friendRepository = AppContainer.shared.resolve(FriendRepository.self)!
                            let friendDAO = BoxImDatabase.shared.friendDAO
                            let ownerId = TokenManager.shared.userId ?? 0
                            try friendDAO.setDnd(targetId, ownerId: ownerId, isDnd: newIsDnd)
                            
                            // 3. 刷新列表
                            self?.globalStateManager.notifyRefreshChats()
                            
                            #if DEBUG
                            print("[ChatListViewModel]  免打扰成功: chatId=\(chat.id), isDnd=\(newIsDnd)")
                            #endif
                        } catch {
                            self?.errorMessage = BoxImStrings.localized("operation_failed")
                            #if DEBUG
                            print("[ChatListViewModel]  免打扰更新本地数据失败: \(error)")
                            #endif
                        }
                    }
                )
                .store(in: &cancellables)
        } else if chatType == ChatEntity.TYPE_GROUP {
            // 群聊：调用群组 API 并
            let request = GroupDndRequest(groupId: targetId, isDnd: newIsDnd)
            NetworkService.shared.requestPublisher(BoxIMAPI.setGroupDnd(request))
                .receive(on: DispatchQueue.main)
                .sink(
                    receiveCompletion: { [weak self] completion in
                        if case .failure(let error) = completion {
                            self?.errorMessage = BoxImStrings.localized("operation_failed")
                            #if DEBUG
                            print("[ChatListViewModel] 免打扰 API 失败: \(error)")
                            #endif
                        }
                    },
                    receiveValue: { [weak self] (_: EmptyResponse) in
                        // API 成功后，更新本地数据库
                        do {
                            // 1. 更新 ChatEntity
                            try self?.chatRepository.setDndChat(chat.id, isDnd: newIsDnd)
                            
                            // 2.
                            let groupDAO = BoxImDatabase.shared.groupDAO
                            let ownerId = TokenManager.shared.userId ?? 0
                            try groupDAO.setDnd(targetId, ownerId: ownerId, isDnd: newIsDnd)
                            
                            // 3. 刷新列表
                            self?.globalStateManager.notifyRefreshChats()
                            
                            #if DEBUG
                            print("[ChatListViewModel]  免打扰成功: chatId=\(chat.id), isDnd=\(newIsDnd)")
                            #endif
                        } catch {
                            self?.errorMessage = BoxImStrings.localized("operation_failed")
                            #if DEBUG
                            print("[ChatListViewModel]  免打扰更新本地数据失败: \(error)")
                            #endif
                        }
                    }
                )
                .store(in: &cancellables)
        }
    }
}

// - Search Result Models

/// 消息搜索结果
struct MessageSearchResult: Identifiable {
    var id: String { chatId } // 计算属性必须使用 var


    let chatId: String
    let chatType: Int // 0=私聊, 1=群聊


    let targetId: Int64 // 好友ID或群ID


    let showName: String // 会话名称


    let headImage: String? // 头像


    let matchCount: Int // 匹配消息数量


    let latestMessage: MatchedMessage // 最新匹配的消息


}

/// 匹配的消息
struct MatchedMessage {
    let messageId: Int64
    let content: String
    let sendTime: Int64
    let senderName: String
}
