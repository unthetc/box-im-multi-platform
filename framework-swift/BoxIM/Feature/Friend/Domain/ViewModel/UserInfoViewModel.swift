// Feature/Friend/Domain/ViewModel/UserInfoViewModel.swift

import Foundation
import Combine

@MainActor
final class UserInfoViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var nickName: String = ""
    @Published var userName: String = ""
    @Published var headImage: String?
    @Published var sex: Int?
    @Published var signature: String?
    @Published var companyName: String?
    @Published var remarkName: String?
    @Published var isFriend = false
    @Published var isNotificationMuted = false
    @Published var isTopChat = false
    @Published var isInBlacklist = false
    @Published var hasChatHistory = false
    @Published var requestInfo: FriendRequestInfo?
    @Published var isSelf = false
    @Published var profileIsBanned = false
    @Published var profileIsDeactivated = false

    var displayName: String {
        remarkName ?? nickName
    }

    private let networkService = NetworkService.shared
    private let friendRepository: FriendRepository
    private var cancellables = Set<AnyCancellable>()
    private var currentUserId: Int64?

    init() {
        self.friendRepository = AppContainer.shared.resolve(FriendRepository.self)!
    }

    func loadUserInfo(userId: Int64) {
        isLoading = true
        isFriend = false
        requestInfo = nil
        remarkName = nil
        isSelf = false
        profileIsBanned = false
        profileIsDeactivated = false
        currentUserId = userId

        let tokenManager = TokenManager.shared
        if let uid = tokenManager.userId {
            isSelf = uid == userId
        }

        let chatRepository = AppContainer.shared.resolve(ChatRepository.self)!
        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, userId)
        if let chat = try? chatRepository.getChatById(chatId) {
            hasChatHistory = true
            isNotificationMuted = chat.isDnd
            isTopChat = chat.isTop
            #if DEBUG
            print("[UserInfoViewModel] 从会话加载状态: chatId=\(chatId), isDnd=\(chat.isDnd), isTop=\(chat.isTop)")
            #endif
        }

        if let friend = try? friendRepository.getFriendById(userId) {
            self.isFriend = true
            self.nickName = friend.nickName
            self.headImage = friend.headImage
            self.remarkName = friend.remarkNickName

            if !hasChatHistory {
                self.isNotificationMuted = friend.isDnd
                self.isTopChat = friend.isTop
                #if DEBUG
                print("[UserInfoViewModel] 从好友加载状态（会话不存在）: isDnd=\(friend.isDnd), isTop=\(friend.isTop)")
                #endif
            }

            self.isLoading = false
            loadUserFromServer(userId: userId)
            return
        }

        self.isFriend = false
        loadUserFromServer(userId: userId)
    }

    private func loadUserFromServer(userId: Int64) {
        networkService.requestPublisher(BoxIMAPI.findUser(userId: userId))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[UserInfoViewModel] Load user info error: \(error)")
                        #endif
                    }
                },
                receiveValue: { [weak self] (user: UserInfo) in
                    self?.nickName = user.nickName ?? user.userName
                    self?.userName = user.userName
                    self?.headImage = user.headImage
                    self?.sex = user.sex
                    self?.signature = user.signature
                    self?.companyName = user.companyName
                    self?.isInBlacklist = user.isInBlacklist ?? false
                    self?.profileIsBanned = user.isBanned == true
                    self?.profileIsDeactivated = user.deleted == true || user.status == 1
                    if let serverIsFriend = user.isFriend {
                        self?.isFriend = serverIsFriend
                    }
                }
            )
            .store(in: &cancellables)
    }

    func loadRequest(requestId: Int64) {
        if let request = try? friendRepository.getRequestById(requestId) {
            self.requestInfo = request
        }
    }

    func deleteFriend(friendId: Int64, cleanMessage: Bool) {
        #if DEBUG
        print("[UserInfoViewModel] 删除好友: friendId=\(friendId), cleanMessage=\(cleanMessage)")
        #endif

        friendRepository.deleteFriend(friendId)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[UserInfoViewModel] 删除好友失败: \(error)")
                        #endif
                    }
                },
                receiveValue: { [weak self] _ in
                    #if DEBUG
                    print("[UserInfoViewModel] 删除好友成功")
                    #endif
                    if cleanMessage {
                        let chatId = "PRIVATE_\(friendId)"
                        let chatRepository = AppContainer.shared.resolve(ChatRepository.self)!
                        try? chatRepository.deleteChat(chatId)
                    }
                    self?.isFriend = false
                }
            )
            .store(in: &cancellables)
    }

    func addToBlacklist(userId: Int64) {
        networkService.requestPublisher(BoxIMAPI.addToBlacklist(userId: userId))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure = completion {
                        self?.isInBlacklist = false
                    }
                },
                receiveValue: { (_: EmptyResponse) in }
            )
            .store(in: &cancellables)
    }

    func removeFromBlacklist() {
        guard let userId = currentUserId else { return }
        networkService.requestPublisher(BoxIMAPI.removeFromBlacklist(userId: userId))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { _ in },
                receiveValue: { (_: EmptyResponse) in }
            )
            .store(in: &cancellables)
    }

    func clearMessages(friendId: Int64) {
        let chatId = "\(ChatEntity.TYPE_PRIVATE)_\(friendId)"
        let chatRepository = AppContainer.shared.resolve(ChatRepository.self)!
        try? chatRepository.deleteAllMessages(chatId: chatId)
    }

    func updateDnd() {
        guard let userId = currentUserId else { return }
        let request = FriendDndRequest(friendId: userId, isDnd: isNotificationMuted)
        networkService.requestPublisher(BoxIMAPI.setFriendDnd(request))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[UserInfoViewModel] Update DND error: \(error)")
                        #endif
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    do {
                        let chatRepository = AppContainer.shared.resolve(ChatRepository.self)!
                        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, userId)
                        try chatRepository.setDndChat(chatId, isDnd: self?.isNotificationMuted ?? false)
                        let globalStateManager = AppContainer.shared.resolve(GlobalStateManager.self)!
                        globalStateManager.notifyRefreshChats()
                        #if DEBUG
                        print("[UserInfoViewModel]  同步更新会话免打扰: chatId=\(chatId), isDnd=\(self?.isNotificationMuted ?? false)")
                        #endif
                    } catch {
                        #if DEBUG
                        print("[UserInfoViewModel]  同步更新会话免打扰失败: \(error)")
                        #endif
                    }
                }
            )
            .store(in: &cancellables)
    }

    func updateTop() {
        guard let userId = currentUserId else { return }
        let request = FriendTopRequest(friendId: userId, isTop: isTopChat)
        networkService.requestPublisher(BoxIMAPI.setFriendTop(request))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[UserInfoViewModel] Update top error: \(error)")
                        #endif
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    do {
                        let chatRepository = AppContainer.shared.resolve(ChatRepository.self)!
                        let chatId = ChatEntity.createChatId(ChatEntity.TYPE_PRIVATE, userId)
                        try chatRepository.setTopChat(chatId, isTop: self?.isTopChat ?? false)
                        let globalStateManager = AppContainer.shared.resolve(GlobalStateManager.self)!
                        globalStateManager.notifyRefreshChats()
                        #if DEBUG
                        print("[UserInfoViewModel]  同步更新会话置顶: chatId=\(chatId), isTop=\(self?.isTopChat ?? false)")
                        #endif
                    } catch {
                        #if DEBUG
                        print("[UserInfoViewModel]  同步更新会话置顶失败: \(error)")
                        #endif
                    }
                }
            )
            .store(in: &cancellables)
    }

    func acceptRequest() {
        guard let request = requestInfo else { return }
        friendRepository.acceptFriendRequest(requestId: request.id)
            .sink(receiveCompletion: { _ in }, receiveValue: { _ in })
            .store(in: &cancellables)
    }

    func rejectRequest() {
        guard let request = requestInfo else { return }
        friendRepository.rejectFriendRequest(request.id)
            .sink(receiveCompletion: { _ in }, receiveValue: { _ in })
            .store(in: &cancellables)
    }

    func startAudioCall(userId: Int64, userName: String, headImage: String) {
        AppStoreExperienceHelper.show()
    }

    func startVideoCall(userId: Int64, userName: String, headImage: String) {
        AppStoreExperienceHelper.show()
    }
}
