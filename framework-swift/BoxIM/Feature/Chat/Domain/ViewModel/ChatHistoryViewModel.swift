// Feature/Chat/Domain/ViewModel/ChatHistoryViewModel.swift

import Foundation
import Combine
import WCDBSwift

/// 消息历史记录 ViewModel
@MainActor
final class ChatHistoryViewModel: ObservableObject {
    @Published var searchText: String = ""
    @Published var searchResults: [HistoryMessage] = []
    @Published var isLoading = true
    
    private let messageDAO: MessageDAO
    private let chatDAO: ChatDAO
    private let groupDAO: GroupDAO
    private let tokenManager: TokenManager
    private let networkService: NetworkService
    private var cancellables = Set<AnyCancellable>()
    
    private var chat: ChatEntity?
    private var groupMembers: [GroupMemberEntity] = []
    private var currentUserInfo: UserInfo? = nil // 缓存当前用户信息


    
    private var ownerId: Int64 {
        tokenManager.userId ?? 0
    }
    
    init(
        messageDAO: MessageDAO,
        chatDAO: ChatDAO,
        groupDAO: GroupDAO,
        tokenManager: TokenManager,
        networkService: NetworkService
    ) {
        self.messageDAO = messageDAO
        self.chatDAO = chatDAO
        self.groupDAO = groupDAO
        self.tokenManager = tokenManager
        self.networkService = networkService
    }
    
    /// 加载会话信息
    func loadChat(chatId: String) {
        isLoading = true
        
        do {
            // 加载会话信息
            chat = try chatDAO.getChatById(chatId, ownerId: ownerId)
            
            // 如果是群聊，加载群成员
            if let chat = chat, chat.type == ChatEntity.TYPE_GROUP {
                groupMembers = try groupDAO.getGroupMembersIncludingQuit(chat.targetId, ownerId: ownerId)
            }
            
            // 加载当前用户信息
            loadCurrentUserInfo()
            
            isLoading = false
        } catch {
            #if DEBUG
            print("[ChatHistoryViewModel] Load chat error: \(error)")
            #endif
            isLoading = false
        }
    }
    
    /// 加载当前用户信息
    private func loadCurrentUserInfo() {
        networkService.requestPublisher(BoxIMAPI.getUserInfo)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { _ in },
                receiveValue: { [weak self] (user: UserInfo) in
                    self?.currentUserInfo = user
                }
            )
            .store(in: &cancellables)
    }
    
    /// 更新搜索文本
    func updateSearch(_ text: String) {
        searchText = text
        
        if text.isEmpty {
            searchResults = []
        } else {
            searchMessages(keyword: text)
        }
    }
    
    /// 搜索消息
    private func searchMessages(keyword: String) {
        guard let chatId = chat?.id else { return }
        
        do {
            // 搜索文本消息和文件消息
            let textMessages = try messageDAO.searchMessages(
                chatId: chatId,
                ownerId: ownerId,
                keyword: keyword,
                limit: 50
            )
            
            // 转换为 HistoryMessage
            let results = textMessages.map { entity -> HistoryMessage? in
                // 只有 TEXT 和 FILE 类型支持检索
                if entity.type == MessageType.text.rawValue {
                    return HistoryMessage(
                        id: entity.id,
                        headImage: getHeadImage(sendId: entity.sendId, selfSend: entity.selfSend),
                        showName: getShowName(sendId: entity.sendId, selfSend: entity.selfSend),
                        content: entity.content,
                        sendTime: entity.sendTime,
                        type: entity.type,
                        sendId: entity.sendId,
                        selfSend: entity.selfSend
                    )
                } else if entity.type == MessageType.file.rawValue {
                    // 尝试解析文件名
                    if let jsonData = entity.content.data(using: .utf8),
                       let json = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any],
                       let fileName = json["name"] as? String,
                       fileName.localizedCaseInsensitiveContains(keyword) {
                        return HistoryMessage(
                            id: entity.id,
                            headImage: getHeadImage(sendId: entity.sendId, selfSend: entity.selfSend),
                            showName: getShowName(sendId: entity.sendId, selfSend: entity.selfSend),
                            content: "[文件] \(fileName)",
                            sendTime: entity.sendTime,
                            type: entity.type,
                            sendId: entity.sendId,
                            selfSend: entity.selfSend
                        )
                    }
                }
                return nil
            }.compactMap { $0 }
            
            searchResults = results
        } catch {
            #if DEBUG
            print("[ChatHistoryViewModel] Search messages error: \(error)")
            #endif
            searchResults = []
        }
    }
    
    /// 获取头像
    private func getHeadImage(sendId: Int64, selfSend: Bool) -> String? {
        if let chat = chat, chat.type == ChatEntity.TYPE_GROUP {
            // 群聊：从群成员中查找
            return groupMembers.first(where: { $0.userId == sendId })?.headImage
        } else {
            // 私聊：自己发的用自己头像，否则用对方头像
            return selfSend ? (currentUserInfo?.headImageThumb ?? currentUserInfo?.headImage) : chat?.headImage
        }
    }
    
    /// 获取显示名称
    private func getShowName(sendId: Int64, selfSend: Bool) -> String {
        if let chat = chat, chat.type == ChatEntity.TYPE_GROUP {
            // 群聊：从群成员中查找，优先显示 showNickName
            if let member = groupMembers.first(where: { $0.userId == sendId }) {
                return member.showNickName ?? member.remarkNickName ?? member.nickName
            }
            return ""
        } else {
            // 私聊：自己发的用自己昵称，否则用对方昵称
            return selfSend ? (currentUserInfo?.nickName ?? currentUserInfo?.userName ?? "") : (chat?.showName ?? "")
        }
    }
}

/// 历史消息
struct HistoryMessage: Identifiable, Equatable {
    let id: Int64
    let headImage: String?
    let showName: String
    let content: String
    let sendTime: Int64
    let type: Int
    let sendId: Int64
    let selfSend: Bool
}
