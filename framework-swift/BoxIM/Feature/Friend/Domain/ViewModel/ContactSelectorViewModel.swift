// Feature/Friend/Domain/ViewModel/ContactSelectorViewModel.swift

import Foundation
import Combine

struct ContactSelectorItem: Identifiable, Equatable {
    let userId: Int64
    let headImage: String?
    let showName: String
    var online: Bool = false
    
    var id: Int64 { userId }
}

struct ContactSelectorGroup: Identifiable {
    let key: String
    let items: [ContactSelectorItem]
    var id: String { key }
}

@MainActor
final class ContactSelectorViewModel: ObservableObject {
    @Published private(set) var type: String = ""
    @Published private(set) var targetId: Int64 = 0
    
    @Published private(set) var contacts: [ContactSelectorItem] = []
    @Published private(set) var recentContacts: [ContactSelectorItem] = []
    
    @Published var selectedUserIds: Set<Int64> = []
    @Published var searchText: String = ""
    
    @Published var isLoading: Bool = false
    /// 是否正在执行确定，用于防重复点击
    @Published private(set) var isConfirming: Bool = false
    @Published var resultMessage: String? = nil
    @Published var shouldDismissAfterResult: Bool = false
    
    private let friendRepository: FriendRepository
    private let chatRepository: ChatRepository
    private let groupRepository: GroupRepository
    private let globalStateManager: GlobalStateManager

    /// merge_forward / forward_message：选中 id 在此集合则按群聊发送
    private var contactSelectorGroupIds: Set<Int64> = []
    
    private var hasInitialized: Bool = false
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        self.friendRepository = AppContainer.shared.resolve(FriendRepository.self)!
        self.chatRepository = AppContainer.shared.resolve(ChatRepository.self)!
        self.groupRepository = AppContainer.shared.resolve(GroupRepository.self)!
        self.globalStateManager = GlobalStateManager.shared
    }
    
    var titleText: String {
        switch type {
        case "share_group":
            return L("share_group_chat")
        case "forward_message":
            return L("forward_message")
        case "merge_forward":
            return L("chat_multi_select_merge_forward")
        case "share_user":
            return L("select_contact")
        default:
            return L("select_contact")
        }
    }
    
    func initialize(type: String, targetId: Int64) {
        guard !hasInitialized else { return }
        hasInitialized = true
        
        self.type = type
        self.targetId = targetId
        
        isLoading = true
        
        // 先立即用本地 DB 展示列表，避免打开转发时长时间空白
        finishInitializeFromDatabase()
        
        // 再拉取好友并刷新列表，确保数据最新
        _ = friendRepository.loadFriends()
            .receive(on: DispatchQueue.main)
            .sink(receiveCompletion: { [weak self] _ in
                self?.finishInitializeFromDatabase()
            }, receiveValue: { [weak self] _ in
                self?.finishInitializeFromDatabase()
            })
            .store(in: &cancellables)
    }
    
    /// 从数据库加载联系人并关闭 loading
    private func finishInitializeFromDatabase() {
        let allFriends = friendRepository.getAllFriendsFromDatabase()
        var mappedContacts: [ContactSelectorItem] = allFriends
            .filter { !$0.deleted }
            .map { f in
                let remark = (f.remarkNickName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let nick = f.nickName.trimmingCharacters(in: .whitespacesAndNewlines)
                let showName = !remark.isEmpty ? remark : (!nick.isEmpty ? nick : String(f.id))
                return ContactSelectorItem(userId: f.id, headImage: f.headImage, showName: showName, online: f.online)
            }
        mappedContacts.sort { normalizedSortKey(for: $0.showName) < normalizedSortKey(for: $1.showName) }

        contactSelectorGroupIds = []
        var recent: [ContactSelectorItem] = []

        do {
            let chats = try chatRepository.getAllChats()
            if type == "merge_forward" || type == "forward_message" {
                let friendUserIds = Set(mappedContacts.map { $0.userId })
                let groupContacts: [ContactSelectorItem] = groupRepository.getAllGroupsFromDatabase()
                    .filter { !$0.quit && !$0.dissolve && !$0.isBanned }
                    .filter { !friendUserIds.contains($0.id) }
                    .map { g in
                        ContactSelectorItem(
                            userId: g.id,
                            headImage: g.headImageThumb ?? g.headImage,
                            showName: g.showGroupName,
                            online: false
                        )
                    }

                contactSelectorGroupIds = Set(groupContacts.map { $0.userId })
                mappedContacts.append(contentsOf: groupContacts)
                mappedContacts.sort { normalizedSortKey(for: $0.showName) < normalizedSortKey(for: $1.showName) }
            }

            let recentFiltered: [ChatEntity] = chats.filter {
                if type == "merge_forward" || type == "forward_message" {
                    $0.type == ChatEntity.TYPE_PRIVATE || $0.type == ChatEntity.TYPE_GROUP
                } else {
                    $0.type == ChatEntity.TYPE_PRIVATE
                }
            }.sorted { ($0.updateTime) > ($1.updateTime) }

            var seen = Set<Int64>()
            for chat in recentFiltered {
                let uid = chat.targetId
                guard uid > 0, !seen.contains(uid) else { continue }
                seen.insert(uid)
                if let contact = mappedContacts.first(where: { $0.userId == uid }) {
                    recent.append(contact)
                }
                if recent.count >= 50 { break }
            }
        } catch {}

        self.contacts = mappedContacts
        self.recentContacts = recent
        self.isLoading = false
    }
    
    func toggleContactSelection(userId: Int64) {
        if selectedUserIds.contains(userId) {
            selectedUserIds.remove(userId)
        } else {
            selectedUserIds.insert(userId)
        }
        globalStateManager.setForwardSelectedUserIds(selectedUserIds)
    }
    
    var selectedContacts: [ContactSelectorItem] {
        // contacts 中 userId 可能与群 id 数字相；勿用 uniqueKeysWithValues，避免 Fatal error: Duplicate values for key
        var map: [Int64: ContactSelectorItem] = [:]
        for c in contacts {
            map[c.userId] = c
        }
        return selectedUserIds.compactMap { map[$0] }
            .sorted { normalizedSortKey(for: $0.showName) < normalizedSortKey(for: $1.showName) }
    }
    
    var filteredRecentContacts: [ContactSelectorItem] {
        let keyword = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else { return recentContacts }
        return recentContacts.filter { $0.showName.localizedCaseInsensitiveContains(keyword) }
    }
    
    var filteredContacts: [ContactSelectorItem] {
        let keyword = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else { return contacts }
        return contacts.filter { $0.showName.localizedCaseInsensitiveContains(keyword) }
    }
    
    /// 最近联系人的 userId 集合，用于全部列表中排除
    private var recentContactUserIds: Set<Int64> {
        Set(recentContacts.map { $0.userId })
    }
    
    /// 全部联系人，排除已在「最近联系人」中展示的，避免重复展示
    var groupedContactsExcludingRecent: [ContactSelectorGroup] {
        let excludeIds = recentContactUserIds
        let list = filteredContacts.filter { !excludeIds.contains($0.userId) }
        var groupMap: [String: [ContactSelectorItem]] = [:]
        for item in list {
            var key = firstLetter(of: item.showName).uppercased()
            if !(key.first?.isLetter ?? false) || !isEnglishLetter(key) {
                key = "#"
            }
            groupMap[key, default: []].append(item)
        }
        let keys = groupMap.keys.sorted { a, b in
            if a == "#" { return false }
            if b == "#" { return true }
            return a < b
        }
        return keys.compactMap { k in
            let items = (groupMap[k] ?? []).sorted { normalizedSortKey(for: $0.showName) < normalizedSortKey(for: $1.showName) }
            return items.isEmpty ? nil : ContactSelectorGroup(key: k, items: items)
        }
    }
    
    var indexKeys: [String] {
        groupedContactsExcludingRecent.map { $0.key }
    }
    
    func confirmAction(onComplete: @escaping () -> Void) {
        guard selectedUserIds.count > 0 else {
            onComplete()
            return
        }
        
        Task { @MainActor in
            guard !isConfirming else { return }
            isConfirming = true
            isLoading = true
            defer {
                isLoading = false
                isConfirming = false
            }
            
            var successCount = 0
            var failCount = 0
            
            switch type {
            case "share_group":
                guard let info = globalStateManager.shareGroupInfo else {
                    failCount = selectedUserIds.count
                    break
                }
                do {
                    // 名片内携带 card token
                    let cardToken = try await generateGroupCardToken(groupId: info.groupId)
                    let payloadToken: [String: Any] = [
                        "token": cardToken.token,
                        "type": cardToken.type,
                        "expiredIn": cardToken.expiredIn ?? NSNull()
                    ]
                    let payload: [String: Any] = [
                        "groupId": info.groupId,
                        "groupName": info.groupName,
                        "headImage": info.headImage ?? "",
                        "token": payloadToken
                    ]
                    let content = jsonString(payload) ?? ""
                    
                    for uid in selectedUserIds {
                        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, uid)
                        openPrivateChatIfNeeded(userId: uid)
                        let ok = await sendPrivate(chatId: chatId, type: MessageType.groupCard.rawValue, content: content)
                        if ok { successCount += 1 } else { failCount += 1 }
                    }
                } catch {
                    failCount = selectedUserIds.count
                }
                globalStateManager.clearShareGroupInfo()
                
            case "share_user":
                guard let info = globalStateManager.shareUserCardInfo else {
                    failCount = selectedUserIds.count
                    break
                }
                let payload: [String: Any] = [
                    "userId": info.userId,
                    "nickName": info.nickName,
                    "headImage": info.headImage ?? ""
                ]
                let content = jsonString(payload) ?? ""
                
                for uid in selectedUserIds {
                    let chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, uid)
                    openPrivateChatIfNeeded(userId: uid)
                    let ok = await sendPrivate(chatId: chatId, type: MessageType.userCard.rawValue, content: content)
                    if ok { successCount += 1 } else { failCount += 1 }
                }
                globalStateManager.clearShareUserCardInfo()
                
            case "forward_message":
                let rawMessages = globalStateManager.forwardMessages ?? []
                let messages = rawMessages.compactMap { $0 as? MessageEntity }
                let userIds = Array(selectedUserIds)
                if messages.isEmpty || userIds.isEmpty {
                    failCount = max(1, userIds.count)
                    break
                }
                globalStateManager.clearForwardMessages()
                isConfirming = false
                isLoading = false
                onComplete()
                await runForwardMessagesInBackground(messages: messages, userIds: userIds)
                return

            case "merge_forward":
                // 合并转发：全员共用
                let rawMessages = globalStateManager.forwardMessages ?? []
                let messages = rawMessages.compactMap { $0 as? MessageEntity }
                let userIds = Array(selectedUserIds)

                guard let mergeMessage = messages.first(where: { $0.type == MessageType.mergeForward.rawValue }),
                      !userIds.isEmpty else {
                    isConfirming = false
                    isLoading = false
                    onComplete()
                    return
                }

                let mergeInnerCount: Int = {
                    guard let data = mergeMessage.content.data(using: .utf8) else { return 0 }
                    do {
                        if let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                           let arr = obj["messages"] as? [Any] {
                            return arr.count
                        }
                        return 0
                    } catch {
                        return 0
                    }
                }()

                globalStateManager.clearForwardMessages()
                // 需要“发送成功后返回”，因此在后台发送完成后再调用 onComplete
                await runMergeForwardInBackground(mergeMessage: mergeMessage, userIds: userIds, innerCount: mergeInnerCount)
                onComplete()
                return

            default:
                break
            }
            
            // 结果提示
            let message: String
            if type == "forward_message" {
                if failCount == 0 {
                    message = L("forward_success")
                } else {
                    message = String(format: L("forward_done_with_result"), successCount, failCount)
                }
            } else {
                if failCount == 0 {
                    message = L("share_success")
                } else {
                    message = String(format: L("share_done_with_result"), successCount, failCount)
                }
            }
            
            resultMessage = message
            shouldDismissAfterResult = true
            onComplete()
            // 转发完成后刷新会话列表，使消息界面及时显示最后一条转发内容
            if type == "forward_message" {
                globalStateManager.notifyRefreshChats()
            }
        }
    }

    /// 联系人页关闭后继续批量转发
    private func runForwardMessagesInBackground(messages: [MessageEntity], userIds: [Int64]) async {
        var successCount = 0
        var failCount = 0
        for uid in userIds {
            let isGroup = contactSelectorGroupIds.contains(uid)
            let chatId: String
            if isGroup {
                openGroupChatIfNeeded(groupId: uid)
                chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, uid)
            } else {
                openPrivateChatIfNeeded(userId: uid)
                chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, uid)
            }
            for msg in messages {
                let ok = await sendPrivate(chatId: chatId, type: msg.type, content: msg.content)
                if ok { successCount += 1 } else { failCount += 1 }
            }
        }
        let text: String
        if failCount == 0 {
            text = L("forward_success")
            ToastManager.shared.success(text)
        } else {
            text = String(format: L("forward_done_with_result"), successCount, failCount)
            ToastManager.shared.show(text, type: .warning)
        }
        globalStateManager.notifyRefreshChats()
    }

    /// 合并转发：每个 recipient 发送
    private func runMergeForwardInBackground(mergeMessage: MessageEntity, userIds: [Int64], innerCount: Int) async {
        var successChats = 0
        let totalChats = userIds.count

        for uid in userIds {
            let isGroup = contactSelectorGroupIds.contains(uid)
            let chatType = isGroup ? ChatEntity.TYPE_GROUP : ChatEntity.TYPE_PRIVATE
            let chatId = ChatEntity.createChatId(chatType, uid)

            if isGroup {
                openGroupChatIfNeeded(groupId: uid)
            } else {
                openPrivateChatIfNeeded(userId: uid)
            }

            let ok = await sendPrivate(chatId: chatId, type: mergeMessage.type, content: mergeMessage.content)
            if ok { successChats += 1 }
        }

        if successChats == totalChats {
            ToastManager.shared.success(L("chat_merge_forward_success_all", innerCount, totalChats))
        } else {
            ToastManager.shared.show(L("chat_merge_forward_partial", successChats, totalChats), type: .warning)
        }

        globalStateManager.notifyRefreshChats()
    }
    
    
    private func openPrivateChatIfNeeded(userId: Int64) {
        // 确保会话存在，避免 sendMessage 更新会话 lastMessage 时失败
        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, userId)
        if (try? chatRepository.getChatById(chatId)) != nil {
            return
        }
        
        if let item = contacts.first(where: { $0.userId == userId }) {
            chatRepository.openChat(
                type: "PRIVATE",
                targetId: userId,
                showName: item.showName,
                headImage: item.headImage ?? ""
            )
        } else {
            chatRepository.openChat(
                type: "PRIVATE",
                targetId: userId,
                showName: String(userId),
                headImage: ""
            )
        }
    }

    private func openGroupChatIfNeeded(groupId: Int64) {
        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, groupId)
        if (try? chatRepository.getChatById(chatId)) != nil {
            return
        }

        if let item = contacts.first(where: { $0.userId == groupId }) {
            chatRepository.openChat(
                type: "GROUP",
                targetId: groupId,
                showName: item.showName,
                headImage: item.headImage ?? ""
            )
        } else {
            chatRepository.openChat(
                type: "GROUP",
                targetId: groupId,
                showName: String(groupId),
                headImage: ""
            )
        }
    }
    
    private func sendPrivate(chatId: String, type: Int, content: String) async -> Bool {
        await withCheckedContinuation { cont in
            chatRepository.sendMessage(chatId: chatId, type: type, content: content)
                .sink(
                    receiveCompletion: { completion in
                        switch completion {
                        case .finished:
                            break
                        case .failure:
                            cont.resume(returning: false)
                        }
                    },
                    receiveValue: { _ in
                        cont.resume(returning: true)
                    }
                )
                .store(in: &cancellables)
        }
    }

    /// 生成群名片 token
    private func generateGroupCardToken(groupId: Int64) async throws -> BizTokenResponse {
        try await withCheckedThrowingContinuation { continuation in
            NetworkService.shared
                .requestPublisher(BoxIMAPI.generateGroupCardToken(groupId: groupId) )
                .receive(on: DispatchQueue.main)
                .sink(
                    receiveCompletion: { completion in
                        switch completion {
                        case .finished:
                            break
                        case .failure(let error):
                            continuation.resume(throwing: error)
                        }
                    },
                    receiveValue: { token in
                        continuation.resume(returning: token)
                    }
                )
                .store(in: &cancellables)
        }
    }
    
    private func jsonString(_ dict: [String: Any]) -> String? {
        guard let data = try? JSONSerialization.data(withJSONObject: dict),
              let s = String(data: data, encoding: .utf8) else {
            return nil
        }
        return s
    }
    
    private func firstLetter(of text: String) -> String {
        guard let first = text.trimmingCharacters(in: .whitespacesAndNewlines).first else { return "#" }
        if first.isASCII && first.isLetter {
            return String(first).uppercased()
        }
        let mutableString = NSMutableString(string: String(first))
        CFStringTransform(mutableString, nil, kCFStringTransformToLatin, false)
        CFStringTransform(mutableString, nil, kCFStringTransformStripDiacritics, false)
        let pinyin = mutableString as String
        if let firstChar = pinyin.first, firstChar.isASCII && firstChar.isLetter {
            return String(firstChar).uppercased()
        }
        return "#"
    }
    
    private func normalizedSortKey(for value: String) -> String {
        let mutable = NSMutableString(string: value) as CFMutableString
        CFStringTransform(mutable, nil, kCFStringTransformToLatin, false)
        CFStringTransform(mutable, nil, kCFStringTransformStripDiacritics, false)
        return (mutable as String).uppercased()
    }
    
    private func isEnglishLetter(_ str: String) -> Bool {
        guard let char = str.first else { return false }
        return char >= "A" && char <= "Z"
    }
}

