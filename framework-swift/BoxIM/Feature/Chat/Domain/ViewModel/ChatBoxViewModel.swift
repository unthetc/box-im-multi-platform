// Feature/Chat/Domain/ViewModel/ChatBoxViewModel.swift

import Foundation
import Combine
import SwiftUI
import UIKit

/// 聊天界面 ViewModel
@MainActor
final class ChatBoxViewModel: ObservableObject {
    /// 所有消息
    /// 按时间正序排列：[oldest...newest]
    @Published var messages: [MessageEntity] = []

    /// 消息版本号：仅当 `messages` 内容发生变化时递增
    @Published private(set) var messagesRevision: Int = 0
    
    /// 显示限制
    /// 控制显示的消息数量，下拉时增加此值
    @Published var displayLimit: Int = 20
    
    /// 显示的消息列表
    /// 返回最新的 displayLimit 条消息
    var displayedMessages: [MessageEntity] {
        if messages.isEmpty { return [] }
        let startIndex = max(0, messages.count - displayLimit)
        return Array(messages[startIndex...])
    }
    
    @Published var chat: ChatEntity?
    @Published var isLoading: Bool = true // 默认为 true，等待数据加载完成


    @Published var isUploading: Bool = false
    /// 上传进度，用于发送中消息展示进度
    @Published var uploadProgress: [String: Int] = [:]
    @Published var isLoadingMore: Bool = false // 加载更多标志


    @Published var inputText: String = ""
    @Published var showEmojiPanel: Bool = false
    @Published var showToolsPanel: Bool = false
    @Published var isInBottom: Bool = true
    @Published var quoteMessage: MessageEntity? = nil
    @Published var isReceiptMode: Bool = false // 回执消息模式


    @Published var isVoiceMode: Bool = false // 语音输入模式


    @Published var atUserIds: [Int64] = [] // @用户ID列表


    @Published var showAtSelector: Bool = false // 显示@成员选择器


    @Published var errorMessage: String? = nil // 错误消息提示


    @Published var showContactSelector: Bool = false // 显示统一联系人选择器


    @Published var forwardSelectorType: String = "forward_message" // ContactSelectorView.type



    // - 多选模式
    @Published var isMultiSelectMode: Bool = false
    @Published var selectedMessageIds: Set<Int64> = []
    /// 进入多选时的锚点，用于「选择到这里」区间
    @Published var multiSelectRangeAnchorId: Int64? = nil
    
    // 群聊权限相关
    @Published var isGroupOwner: Bool = false
    @Published var isGroupManager: Bool = false
    /// 当前用户是否已退出/被移出该群
    @Published var isQuitGroup: Bool = false
    @Published var myAvatarUrl: String? = nil // 自己的头像 URL



    // 群聊发送限制
    @Published var isMuted: Bool = false // 我是否被禁言


    @Published var isAllMuted: Bool = false // 全员禁言


    @Published var groupDissolve: Bool = false // 群聊是否已解散


    @Published var isGroupBanned: Bool = false // 群聊是否被封禁


    @Published var groupBanReason: String = ""

    /// 私聊：对方封禁
    @Published var peerUserIsBanned: Bool = false
    @Published var peerBanReason: String = ""
    /// 群聊消息条：群主 id
    @Published var groupOwnerUserIdForBadges: Int64 = 0
    /// 群聊消息条：userId -> 是否管理员
    @Published var groupMemberIsManagerByUserId: [Int64: Bool] = [:]
    
    let chatId: String
    let chatRepository: ChatRepository
    let tokenManager: TokenManager
    private let fileUploadManager: FileUploadManager

    var currentUserId: Int64 {
        return tokenManager.userId ?? 0
    }
    
    /// 是否为群聊
    var isGroupChat: Bool {
        return chat?.type == ChatEntity.TYPE_GROUP
    }
    
    /// 是否是好友
    /// 用于检查是否可以发送消息和发起音视频通话
    @Published var isFriend: Bool = true
    
    /// 好友关系被删除的提示信息
    private let notFriendMessage = L("chat_not_friend")
    
    /// 群成员数量
    @Published var memberCount: Int = 0
    
    /// 群成员头像缓存
    @Published var groupMemberAvatars: [Int64: String] = [:]

    /// 群成员显示昵称缓存
    /// 优先级：群成员备注名 > 群昵称 > 用户昵称
    @Published var groupMemberDisplayNames: [Int64: String] = [:]

    /// 群聊：好友头像回退表，避免在 UI 更新路径里对每个成员做 DB 查询
    var friendAvatarFallbackByUserId: [Int64: String] = [:]
    var friendAvatarFallbackRevision: Int = 0

    /// 群聊成员缓存应用的幂等 key：避免在输入等无关更新时重复构建 map 造成瞬时内存尖峰
    var lastAppliedGroupMemberCacheKey: String = ""
    
    /// 群置顶消息
    @Published var groupTopMessage: MessageEntity? = nil
    
    /// 计算标题
    /// 群聊显示人数，私聊只显示名称
    func getTitle() -> String {
        guard let chat = chat else { return L("chat_default") }
        var title = chat.showName
        if isGroupChat && memberCount > 0 {
            title += "(\(memberCount))"
        }
        return title
    }
    
    var cancellables = Set<AnyCancellable>()
    /// 群聊：好友列表变更时刷新「成员空头像 <- 好友头像」合并，单独持有以便 loadChat 重复调用时取消旧订阅
    /// 需要给 `ChatBoxViewModel+Group.swift` 扩展访问
    var groupChatFriendAvatarRefreshCancellable: AnyCancellable?
    
    // observeMessages 内的“新消息/未读/@/displayLimit 决策”已下沉到 ChatMessageStreamService
    private var draftCancellable: AnyCancellable?
    private let draftService = ChatDraftService()
    private lazy var sendUseCase = ChatSendUseCase(chatRepository: chatRepository)
    private lazy var mediaSendUseCase = ChatMediaSendUseCase(chatRepository: chatRepository, fileUploadManager: fileUploadManager)
    private lazy var sessionUseCase = ChatSessionUseCase(chatRepository: chatRepository)
    private let messageStreamService = ChatMessageStreamService()
    
    init(chatId: String, chatRepository: ChatRepository, tokenManager: TokenManager) {
        self.chatId = chatId
        self.chatRepository = chatRepository
        self.tokenManager = tokenManager
        self.fileUploadManager = FileUploadManager.shared
        
        setupDraftSaving()
        
        // 勿在 init 内
        // CombineLatest+Just 会立即向下游发送，loadMyAvatar 会，触发
        // “Publishing changes from within view updates” 甚至卡死
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.observeMessages()
            self.loadMyAvatar()
            self.observeFriendChanges()
            self.observeGroupTopMessage()
            self.observeGroupQuitChanges()
        }
    }
    
    /// 是否已经加载过数据
    private var hasLoadedData = false
    
    /// 异步加载聊天数据；优先展示本地会话与消息，再后台拉群成员等
    func loadChatDataAsync() {
        guard !hasLoadedData else { return }
        hasLoadedData = true
        
        Task { @MainActor in
            // 草稿回填：只在当前输入框为空时回填，避免覆盖用户刚输入的内容
            await loadDraftIfNeeded()
            loadChat()
            loadInitialMessages()
            // 先展示会话与消息，再关闭 Loading，避免长时间白屏
            isLoading = false
            if isGroupChat, let chat = chat {
                loadGroupTopMessage(groupId: chat.targetId)
            }
        }
    }

    private func setupDraftSaving() {
        // 输入变化防抖保存草稿
        draftCancellable = $inputText
            .removeDuplicates()
            .debounce(for: .milliseconds(500), scheduler: DispatchQueue.main)
            .sink { [weak self] text in
                guard let self else { return }
                self.draftService.saveDraft(
                    chatId: self.chatId,
                    ownerId: self.tokenManager.userId ?? 0,
                    content: text
                )
            }
    }

    private func loadDraftIfNeeded() async {
        let ownerId = tokenManager.userId ?? 0
        if let draftText = await draftService.loadDraftTextIfNeeded(
            chatId: chatId,
            ownerId: ownerId,
            currentInputText: inputText
        ) {
            inputText = draftText
        }
    }

    private func clearDraft() {
        draftService.clearDraft(chatId: chatId, ownerId: tokenManager.userId ?? 0)
    }
    
    /// 立即加载初始消息
    /// 解决进入聊天页面时消息不显示的问题
    private func loadInitialMessages() {
        do {
            let loadedMessages = try sessionUseCase.loadInitialMessages(chatId: self.chatId)
            // 反转消息列表
            self.messages = Array(loadedMessages.reversed())
            self.messagesRevision &+= 1
            // 初始只显示最新的 20 条消息
            self.displayLimit = min(20, messages.count)
            #if DEBUG
            print("[ChatBoxViewModel] 初始加载消息: \(self.messages.count) 条, displayLimit=\(self.displayLimit), chatId=\(self.chatId)")
            #endif
        } catch {
            #if DEBUG
            print("[ChatBoxViewModel] Load initial messages error: \(error)")
            #endif
        }
    }
    
    /// 加载自己的头像
    /// 优先从 TokenManager 读取本地缓存的头像，如果没有再通过 API 获取
    private func loadMyAvatar() {
        // 1. 先尝试从 TokenManager 读取本地缓存的头像
        if let cachedHeadImage = tokenManager.headImage, !cachedHeadImage.isEmpty {
            self.myAvatarUrl = cachedHeadImage
            #if DEBUG
            print("[ChatBoxViewModel] 📸 从本地缓存加载自己的头像: headImage=\(cachedHeadImage)")
            #endif
            return
        }
        
        // 2. 本地没有缓存，通过 API 获取
        guard let userId = tokenManager.userId else {
            #if DEBUG
            print("[ChatBoxViewModel] loadMyAvatar: userId 为空，无法加载头像")
            #endif
            return
        }
        
        #if DEBUG
        print("[ChatBoxViewModel] 📸 开始从服务器加载自己的头像: userId=\(userId)")
        #endif
        
        // 使用 getUserInfo API 获取当前用户信息
        NetworkService.shared.requestPublisher(BoxIMAPI.getUserInfo)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[ChatBoxViewModel]  加载自己头像失败: error=\(error)")
                        #endif
                    }
                },
                receiveValue: { [weak self] (user: UserInfo) in
                    self?.myAvatarUrl = user.headImage
                    // 保存到 TokenManager 缓存，下次直接使用
                    self?.tokenManager.headImage = user.headImage
                    self?.tokenManager.nickName = user.nickName
                    #if DEBUG
                    print("[ChatBoxViewModel]  自己的头像加载成功并已缓存: headImage=\(user.headImage ?? "nil")")
                    #endif
                }
            )
            .store(in: &cancellables)
    }
    
    // - Load Chat
    
    private func loadChat() {
        do {
            groupChatFriendAvatarRefreshCancellable?.cancel()
            groupChatFriendAvatarRefreshCancellable = nil
            let ensured = sessionUseCase.ensureChatExistsIfNeeded(chatId: self.chatId)
            chat = ensured.chat
            if let quit = ensured.isQuitGroup { isQuitGroup = quit }

            if ensured.chat?.type != ChatEntity.TYPE_GROUP {
                groupOwnerUserIdForBadges = 0
                groupMemberIsManagerByUserId = [:]
                peerUserIsBanned = false
                peerBanReason = ""
            }
            
            // 加载群聊角色
            loadGroupRole()
            
            // 私聊时加载最新的好友信息并更新会话
            loadFriendInfo()
            
            // 检查好友关系
            checkFriendStatus()
            
            // 标记已读
            // 在聊天界面内就应清理未读数 + @我/@全体标记，否则返回会话列表仍显示红标
            if let chat = chat, (chat.unreadCount > 0 || chat.atMe || chat.atAll) {
                // 解析 chatId 获取类型和目标 ID
                let parts = chatId.split(separator: "_")
                if parts.count == 2, let targetId = Int64(parts[1]) {
                    let chatType = String(parts[0])
                    
                    // 调用 API 标记已读
                    let networkService = NetworkService.shared
                    let api: BoxIMAPI = chatType == ChatEntity.TYPE_PRIVATE ?
                        .markPrivateRead(friendId: targetId) : .markGroupRead(groupId: targetId)
                    
                    // 仅当存在未读时才调用标记已读 API，避免无意义请求
                    if chat.unreadCount > 0 {
                        networkService.requestPublisher(api)
                            .sink(
                                receiveCompletion: { _ in },
                                receiveValue: { (_: EmptyResponse) in }
                            )
                            .store(in: &cancellables)
                    }
                    
                    // 更新本地未读数
                    try chatRepository.resetUnreadCount(self.chatId)
                }
            }
            
            // 群聊时等待 syncGroupMembers 完成后才关闭 Loading
            // 私聊时直接关闭 Loading
            if !isGroupChat {
                isLoading = false
            }
            // 群聊的 isLoading = false 在 syncGroupMembers 回调中设置
        } catch {
            #if DEBUG
            print("[ChatBoxViewModel] Load chat error: \(error)")
            #endif
            // 即使出错也要关闭 Loading
            isLoading = false
        }
    }
    
    /// 检查好友关系状态
    /// 私聊时检查是否仍是好友，用于控制发送消息和发起通话
    private func checkFriendStatus() {
        isFriend = sessionUseCase.checkFriendStatus(chat: chat)
    }
    
    /// 检查是否可以发送消息
    /// 私聊时需要检查好友关系，群聊直接返回 true
    func canSendMessage() -> Bool {
        guard let chat = chat else { return false }
        
        if chat.type == ChatEntity.TYPE_GROUP {
            if isQuitGroup { return false }
            if groupDissolve { return false }
            if isGroupBanned { return false }

            if isAllMuted && !(isGroupOwner || isGroupManager) { return false }

            if isMuted { return false }

            return true
        }
        
        if peerUserIsBanned {
            return false
        }
        
        // 私聊时检查好友关系
        if !isFriend {
            errorMessage = notFriendMessage
            return false
        }
        return true
    }

    func inputNotAllowedTip() -> String {
        if isGroupChat {
            if isQuitGroup { return L("input_group_quit_tip") }
            if groupDissolve { return L("input_group_dissolved_tip") }
            if isGroupBanned {
                let r = groupBanReason.trimmingCharacters(in: .whitespacesAndNewlines)
                return String(format: L("input_group_banned_tip"), r)
            }
            if isAllMuted && !(isGroupOwner || isGroupManager) {
                return L("input_group_all_muted_tip")
            }
            if isMuted { return L("input_group_muted_tip") }
        } else {
            if peerUserIsBanned {
                let r = peerBanReason.trimmingCharacters(in: .whitespacesAndNewlines)
                return String(format: L("chat_user_banned_tip"), r)
            }
        }
        return ""
    }
    
    /// 监听群组刷新
    private func observeGroupQuitChanges() {
        guard let globalStateManager = AppContainer.shared.resolve(GlobalStateManager.self) else { return }
        globalStateManager.refreshGroupsEvent
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self = self else { return }

                // 解析当前 chatId，避免群被退出时 chat 被 delete 导致 self.chat == nil
                let parts = self.chatId.split(separator: "_")
                guard parts.count == 2,
                      String(parts[0]) == ChatEntity.TYPE_GROUP,
                      let groupId = Int64(parts[1]) else { return }

                if let groupRepository = AppContainer.shared.resolve(GroupRepository.self),
                   let group = try? groupRepository.getGroupById(groupId) {
                    self.isQuitGroup = group.quit
                } else {
                    // 本地拿不到群信息时，按“已退出”处理，确保输入栏彻底隐藏
                    self.isQuitGroup = true
                }

                // 停留在聊天页时，群角色变更也要实时生效
                // 统一复用 loadGroupRole，它会读取本地快照并触发成员
                if !self.isQuitGroup {
                    self.loadGroupRole()
                }
            }
            .store(in: &cancellables)
    }
    
    /// 监听好友变化
    /// 当收到好友删除事件时，重新检查好友状态
    private func observeFriendChanges() {
        guard let globalStateManager = AppContainer.shared.resolve(GlobalStateManager.self) else { return }
        
        globalStateManager.refreshFriendsEvent
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.checkFriendStatus()
            }
            .store(in: &cancellables)
    }
    
    /// 加载好友信息并更新会话
    /// 私聊时调用，获取最新的用户信息并
    private func loadFriendInfo() {
        guard let chat = chat, chat.type == ChatEntity.TYPE_PRIVATE else { return }
        
        let targetId = chat.targetId
        let networkService = NetworkService.shared
        
        networkService.requestPublisher(BoxIMAPI.findUser(userId: targetId))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[ChatBoxViewModel] loadFriendInfo 失败: \(error)")
                        #endif
                    }
                },
                receiveValue: { [weak self] (user: UserInfo) in
                    guard let self = self else { return }

                    self.peerUserIsBanned = user.isBanned == true
                    self.peerBanReason = user.reason?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    
                    // 直接使用 headImage，不使用 headImageThumb
                    // 原因：服务器在用户更新头像后，更新了 headImage 但没有
                    // 导致 headImageThumb 返回的是旧头像。待服务器修复后可改回优先使用缩略图
                    let headImage = user.headImage ?? user.headImageThumb
                    let nickName = user.nickName ?? user.userName ?? L("msg_user")
                    
                    // 获取好友备注名
                    var showName = nickName
                    if let friendRepository = AppContainer.shared.resolve(FriendRepository.self),
                       let friend = try? friendRepository.getFriendById(targetId) {
                        // 优先使用备注名
                        if let remark = friend.remarkNickName, !remark.isEmpty {
                            showName = remark
                        }
                        
                        // 更新好友表中的头像和昵称
                        friendRepository.updateFriendInfo(friendId: targetId, nickName: nickName, headImage: headImage)
                    }
                    
                    // 更新会话表中的头像和名称
                    self.chatRepository.updateChatFromUser(userId: targetId, showName: showName, headImage: headImage)
                    
                    // 更新本地 chat 对象
                    self.chat?.showName = showName
                    if let img = headImage {
                        self.chat?.headImage = img
                    }
                    
                    #if DEBUG
                    print("[ChatBoxViewModel] loadFriendInfo 完成: targetId=\(targetId), showName=\(showName)")
                    #endif
                }
            )
            .store(in: &cancellables)
    }
    
    // - Observe Messages
    
    private func observeMessages() {
        // 使用 MessageCacheManager.observeMessages 监听消息变化
        chatRepository.observeMessages(chatId: self.chatId)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] loadedMessages in
                guard let self = self else { return }
                
                // 反转消息列表
                let reversedMessages = Array(loadedMessages.reversed())
                
                // 在计算决策前，先从数据库拉取最新 unreadCount，避免“只上报第一次已读，后续不再上报”的情况
                var latestUnreadCount = self.chat?.unreadCount ?? 0
                do {
                    if let updatedChat = try self.chatRepository.getChatById(self.chatId) {
                        self.chat = updatedChat
                        latestUnreadCount = updatedChat.unreadCount
                    }
                } catch {
                }

                let decision = self.messageStreamService.decide(
                    previousMessages: self.messages,
                    newMessages: reversedMessages,
                    isGroupChat: self.isGroupChat,
                    isInBottom: self.isInBottom,
                    currentUserId: self.currentUserId,
                    currentChatUnreadCount: latestUnreadCount
                )
                
                self.messages = reversedMessages
                self.messagesRevision &+= 1
                
                // 否则会出现：resetUnreadCount 先把 chat.unreadCount 置 0
                // markAsRead 因 guard 直接返回，导致后续消息不再触发已读回执上报
                if decision.shouldReportReadToServer {
                    self.markAsRead()
                }
                
                if decision.shouldResetUnread || decision.shouldResetAtFlag {
                    do {
                        try self.chatRepository.resetUnreadCount(self.chatId)
                        self.chat = try self.chatRepository.getChatById(self.chatId)
                    } catch {
                        #if DEBUG
                        print("[ChatBoxViewModel] 清理未读/@ 标记失败: \(error)")
                        #endif
                    }
                }

                if decision.displayLimitDelta > 0 {
                    self.displayLimit += decision.displayLimitDelta
                    #if DEBUG
                    print("[ChatBoxViewModel] 收到新消息，增加 displayLimit: +\(decision.displayLimitDelta) -> \(self.displayLimit)")
                    #endif
                    self.scrollToBottom()
                }
            }
            .store(in: &cancellables)
    }
    
    // - Mark As Read
    
    /// 标记消息已读
    /// 在用户触摸聊天界面时调用，确保消息被标记为已读
    func markAsRead() {
        guard let chat = chat, (chat.unreadCount > 0 || chat.atMe || chat.atAll) else { return }

        #if DEBUG
        print("[ChatBoxViewModel] 触摸触发已读: chatId=\(chatId), unreadCount=\(chat.unreadCount)")
        #endif

        if let publisher = sessionUseCase.markAsReadIfNeeded(
            chatId: chatId,
            unreadCount: chat.unreadCount,
            atMe: chat.atMe,
            atAll: chat.atAll
        ) {
            publisher
                .sink(receiveCompletion: { _ in }, receiveValue: { _ in })
                .store(in: &cancellables)
        }

        do {
            try sessionUseCase.resetUnreadCount(chatId: self.chatId)
            self.chat = try chatRepository.getChatById(self.chatId)
        } catch {
            #if DEBUG
            print("[ChatBoxViewModel] 重置未读数失败: \(error)")
            #endif
        }
    }
    
    // - Send Message

    /// 发送文本消息
    func sendTextMessage() {
        let trimmedInput = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedInput.isEmpty || (isGroupChat && !atUserIds.isEmpty) else {
            #if DEBUG
            print("[ChatBoxViewModel] 发送消息失败: 输入内容为空且无 @ 对象")
            #endif
            return
        }
        
        // 检查好友关系
        guard canSendMessage() else { return }
        
        // 发送消息时标记已读
        markAsRead()
        let quoteMessageId = quoteMessage?.id
        // 多选 @ 只写入 atUserIds 时也必须追加 @ 展示文案，否则气泡里看不到「@xxx」
        let atText = createAtTextForSend()
        let atUserIdsSnapshot = atUserIds
        let isReceiptSnapshot = isReceiptMode
        
        #if DEBUG
        print("[ChatBoxViewModel] 开始发送文本消息:")
        print("  - chatId: \(self.chatId)")
        print("  - content: \(trimmedInput.prefix(50))\(trimmedInput.count > 50 ? "..." : "")")
        print("  - quoteMessageId: \(quoteMessageId?.description ?? "nil")")
        print("  - atUserIds: \(atUserIds.isEmpty ? "[]" : atUserIds.map { String($0) }.joined(separator: ","))")
        print("  - isReceipt: \(isReceiptSnapshot && isGroupChat)")
        #endif
        
        inputText = "" // 清空输入框


        clearDraft()
        quoteMessage = nil // 清空引用消息


        atUserIds = [] // 清空@用户列表


        isReceiptMode = false // 清空回执标记



        sendUseCase
            .sendText(
                chatId: self.chatId,
                rawInput: trimmedInput,
                isGroupChat: self.isGroupChat,
                isReceiptMode: isReceiptSnapshot,
                atTextForDisplay: atText,
                atUserIds: atUserIdsSnapshot,
                quoteMessageId: quoteMessageId
            )
            .receive(on: DispatchQueue.main)
        .sink(
            receiveCompletion: { [weak self] completion in
                guard let self = self else { return }
                if case .failure(let error) = completion {
                    #if DEBUG
                    print("[ChatBoxViewModel]  发送消息失败: chatId=\(self.chatId), error=\(error)")
                    #endif
                    // 显示错误消息
                    self.errorMessage = self.extractErrorMessage(from: error)
                } else {
                    #if DEBUG
                    print("[ChatBoxViewModel]  发送消息完成: chatId=\(self.chatId)")
                    #endif
                }
            },
            receiveValue: { [weak self] message in
                guard let self = self else { return }
                // 发送成功，消息已自动插入数据库
                #if DEBUG
                print("[ChatBoxViewModel]  发送消息成功: messageId=\(message.id), chatId=\(self.chatId)")
                #endif
                self.scrollToBottom()
            }
        )
        .store(in: &cancellables)
    }
    
    // - Upload & Send
    
    /// 相册多选按顺序上传发送
    func uploadAndSendImagesInOrder(images: [UIImage]) {
        guard !images.isEmpty else { return }
        uploadAndSendImage(at: 0, in: images)
    }
    
    private func uploadAndSendImage(at index: Int, in images: [UIImage]) {
        guard index < images.count else { return }
        uploadAndSendImage(image: images[index]) { [weak self] in
            self?.uploadAndSendImage(at: index + 1, in: images)
        }
    }
    
    /// 上传并发送图片
    /// - Parameter completion: 整条链路结束回调，用于多图串行
    func uploadAndSendImage(image: UIImage, completion: (() -> Void)? = nil) {
        let finish = { completion?() }
        guard canSendMessage() else {
            finish()
            return
        }
        markAsRead()
        let currentQuoteMessageId = quoteMessage?.id
        do {
            var tmpId: String = ""
            let task = try mediaSendUseCase.createImageSendTask(
                chatId: chatId,
                image: image,
                quoteMessageId: currentQuoteMessageId,
                onProgress: { [weak self] percent in
                    DispatchQueue.main.async {
                        guard !tmpId.isEmpty else { return }
                        self?.updateUploadProgress(tmpId: tmpId, percent: percent)
                    }
                }
            )
            tmpId = task.tmpId
            updateUploadProgress(tmpId: task.tmpId, percent: 0)
            isUploading = true
            scrollToBottom()

            task.publisher
                .receive(on: DispatchQueue.main)
                .sink(
                    receiveCompletion: { [weak self] completion in
                        guard let self else {
                            finish()
                            return
                        }
                        self.removeUploadProgress(tmpId: task.tmpId)
                        self.isUploading = !self.uploadProgress.isEmpty
                        if case .failure = completion {
                            self.chatRepository.setLocalMessageFailed(chatId: self.chatId, tmpId: task.tmpId)
                            self.errorMessage = L("upload_failed_image")
                        }
                        finish()
                    },
                    receiveValue: { [weak self] _ in
                        guard let self else {
                            finish()
                            return
                        }
                        self.scrollToBottom()
                        if self.quoteMessage?.id == currentQuoteMessageId { self.quoteMessage = nil }
                    }
                )
                .store(in: &cancellables)
        } catch {
            errorMessage = L("error_send_failed")
            finish()
        }
    }
    
    /// 更新上传进度
    private func updateUploadProgress(tmpId: String, percent: Int) {
        var next = uploadProgress
        next[tmpId] = percent
        uploadProgress = next
    }
    
    /// 移除某条上传进度
    private func removeUploadProgress(tmpId: String) {
        var next = uploadProgress
        next.removeValue(forKey: tmpId)
        uploadProgress = next
    }
    
    /// 视频压缩失败时调用：标记该条发送失败并清理进度
    func onVideoCompressFailed(tmpId: String) {
        removeUploadProgress(tmpId: tmpId)
        isUploading = !uploadProgress.isEmpty
        chatRepository.setLocalMessageFailed(chatId: chatId, tmpId: tmpId)
        errorMessage = L("upload_failed_video")
    }
    
    /// 上传并发送文件
    func uploadAndSendFile(data: Data, fileName: String, fileSize: Int64) {
        guard canSendMessage() else { return }
        markAsRead()
        do {
            var tmpId: String = ""
            let task = try mediaSendUseCase.createFileSendTask(
                chatId: chatId,
                data: data,
                fileName: fileName,
                fileSize: fileSize,
                onProgress: { [weak self] percent in
                    DispatchQueue.main.async {
                        guard !tmpId.isEmpty else { return }
                        self?.updateUploadProgress(tmpId: tmpId, percent: percent)
                    }
                }
            )
            tmpId = task.tmpId
            updateUploadProgress(tmpId: task.tmpId, percent: 0)
            isUploading = true
            scrollToBottom()

            task.publisher
                .receive(on: DispatchQueue.main)
                .sink(
                    receiveCompletion: { [weak self] completion in
                        guard let self else { return }
                        self.removeUploadProgress(tmpId: task.tmpId)
                        self.isUploading = !self.uploadProgress.isEmpty
                        if case .failure = completion {
                            self.chatRepository.setLocalMessageFailed(chatId: self.chatId, tmpId: task.tmpId)
                            self.errorMessage = L("upload_failed_file")
                        }
                    },
                    receiveValue: { [weak self] _ in
                        self?.scrollToBottom()
                    }
                )
                .store(in: &cancellables)
        } catch {
            errorMessage = L("error_send_failed")
        }
    }
    
    /// 上传并发送语音消息
    func uploadAndSendVoice(audioURL: URL, duration: Int) {
        // 检查好友关系
        guard canSendMessage() else { return }
        
        // 发送消息时标记已读
        markAsRead()
        
        isUploading = true
        let isReceipt = isReceiptMode && isGroupChat
        if isReceipt { isReceiptMode = false }

        mediaSendUseCase
            .sendVoice(chatId: chatId, audioURL: audioURL, duration: duration, receipt: isReceipt)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isUploading = false
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[ChatBoxViewModel] Upload voice error: \(error)")
                        #endif
                    }
                },
                receiveValue: { [weak self] _ in
                    guard let self else { return }
                    self.scrollToBottom()
                    self.isVoiceMode = false
                }
            )
            .store(in: &cancellables)
    }
    
    // - Recall Message
    
    /// 撤回消息
    func recallMessage(messageId: Int64) {
        guard let chat = chat else { return }
        let isGroup = chat.type == ChatEntity.TYPE_GROUP
        
        chatRepository.recallMessage(messageId: messageId, isGroup: isGroup)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[ChatBoxViewModel] Recall message error: \(error)")
                        #endif
                        // 显示撤回失败的错误消息给用户
                        if case APIError.serverError(let message) = error {
                            self?.errorMessage = message
                        } else {
                            self?.errorMessage = L("error_recall_message")
                        }
                    }
                },
                receiveValue: { _ in
                    // 撤回成功，消息已更新
                }
            )
            .store(in: &cancellables)
    }
    
    // 转发链路已收敛到 ContactSelectorViewModel.confirmAction
    
    // - Upload & Send Video
    
    /// 选择视频后先调用：立即插入一条「发送中」视频消息并展示，再在后台压缩。返回 tmpId，压缩完成后传给 uploadAndSendVideo
    func insertPendingVideoMessage(duration: Int? = nil) -> String? {
        guard canSendMessage() else { return nil }
        markAsRead()
        do {
            let tmpId = try mediaSendUseCase.insertPendingVideoMessage(chatId: chatId, duration: duration)
            updateUploadProgress(tmpId: tmpId, percent: 0)
            isUploading = true
            scrollToBottom()
            return tmpId
        } catch {
            errorMessage = L("error_send_failed")
            return nil
        }
    }
    
    /// 上传并发送视频。若选择视频后已插条，传 existingTmpId；否则传 nil 会先插条再上传
    func uploadAndSendVideo(videoData: Data, fileName: String, duration: Int? = nil, existingTmpId: String? = nil) {
        guard canSendMessage() else { return }
        if existingTmpId == nil { markAsRead() }
        let tmpId: String
        if let existing = existingTmpId {
            tmpId = existing
            updateUploadProgress(tmpId: tmpId, percent: 0)
            isUploading = true
        } else {
            let placeholderContent = """
            {"videoUrl":"","coverUrl":"","duration":\(duration ?? 0)}
            """
            do {
                tmpId = try chatRepository.insertPendingMessage(
                    chatId: chatId,
                    type: MessageType.video.rawValue,
                    placeholderContent: placeholderContent
                )
            } catch {
                errorMessage = L("error_send_failed")
                return
            }
            updateUploadProgress(tmpId: tmpId, percent: 0)
            isUploading = true
            scrollToBottom()
        }
        
        persistVideoDataForPendingSend(tmpId: tmpId, data: videoData, fileName: fileName)

        mediaSendUseCase
            .uploadAndSendVideo(
                chatId: chatId,
                tmpId: tmpId,
                videoData: videoData,
                fileName: fileName,
                duration: duration,
                onProgress: { [weak self] percent in
                    DispatchQueue.main.async { self?.updateUploadProgress(tmpId: tmpId, percent: percent) }
                }
            )
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    guard let self else { return }
                    self.removeUploadProgress(tmpId: tmpId)
                    self.isUploading = !self.uploadProgress.isEmpty
                    if case .failure = completion {
                        self.chatRepository.setLocalMessageFailed(chatId: self.chatId, tmpId: tmpId)
                        self.errorMessage = L("upload_failed_video")
                    }
                },
                receiveValue: { [weak self] _ in
                    self?.scrollToBottom()
                }
            )
            .store(in: &cancellables)
    }
    
    // - Send Sticker
    
    func sendStickerMessage(sticker: StickerItem) {
        // 检查好友关系
        guard canSendMessage() else { return }
        
        // 发送消息时标记已读
        markAsRead()
        
        let isReceipt = isReceiptMode && isGroupChat
        if isReceipt { isReceiptMode = false }

        mediaSendUseCase
            .sendSticker(chatId: chatId, sticker: sticker, receipt: isReceipt)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[ChatBoxViewModel] Send sticker error: \(error)")
                        #endif
                    }
                },
                receiveValue: { [weak self] _ in
                    self?.scrollToBottom()
                }
            )
            .store(in: &cancellables)
    }
    
    /// 滚动到指定消息
    /// 通过 @Published 属性通知 View 层
    @Published var scrollToMessageId: Int64? = nil
    
    // - Group Role / Top Message / Modes / @ / Error
}
