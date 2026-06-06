// Feature/Chat/Domain/ViewModel/ChatSystemViewModel.swift

import Foundation
import Combine
import WCDBSwift

/// 系统消息列表
@MainActor
final class ChatSystemViewModel: ObservableObject {
    @Published var messages: [SystemMessage] = []
    @Published var isLoading = true
    
    private let messageDAO: MessageDAO
    private let chatDAO: ChatDAO
    private let tokenManager: TokenManager
    private let networkService: NetworkService
    private var cancellables = Set<AnyCancellable>()
    
    private var ownerId: Int64 {
        tokenManager.userId ?? 0
    }
    
    init(
        messageDAO: MessageDAO,
        chatDAO: ChatDAO,
        tokenManager: TokenManager,
        networkService: NetworkService
    ) {
        self.messageDAO = messageDAO
        self.chatDAO = chatDAO
        self.tokenManager = tokenManager
        self.networkService = networkService
    }
    
    /// 加载系统消息
    func loadSystemMessages(chatId: String) {
        isLoading = true
        
        do {
            // 从数据库加载系统消息
            let messageEntities = try messageDAO.getMessages(chatId: chatId, ownerId: ownerId, limit: 100)
            let systemMessages = messageEntities
                .filter { $0.type == MessageType.systemMessage.rawValue }
                .reversed() // 反转顺序


                .map { parseSystemMessage($0) }
            
            messages = systemMessages
            
            // 获取最大 seqNo
            let maxSeqNo = systemMessages.map { $0.id }.max() ?? 0
            
            // 标记已读
            if maxSeqNo > 0 {
                markAsRead(chatId: chatId, maxSeqNo: maxSeqNo)
            }
            
            isLoading = false
        } catch {
            #if DEBUG
            print("[ChatSystemViewModel] Load system messages error: \(error)")
            #endif
            isLoading = false
        }
    }
    
    /// 解析系统消息
    private func parseSystemMessage(_ entity: MessageEntity) -> SystemMessage {
        var title = ""
        var coverUrl: String? = nil
        var intro = ""
        
        #if DEBUG
        print("[ChatSystemViewModel] 解析消息: id=\(entity.id), content=\(entity.content.prefix(200))")
        #endif
        
        // 尝试从 content JSON 解析
        if let jsonData = entity.content.data(using: .utf8),
           let json = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] {
            title = json["title"] as? String ?? ""
            // coverUrl 可能是空字符串，需要特殊处理
            if let urlStr = json["coverUrl"] as? String, !urlStr.isEmpty {
                coverUrl = urlStr
            }
            intro = json["intro"] as? String ?? ""
            
            #if DEBUG
            print("[ChatSystemViewModel] JSON 解析成功: title=\(title), coverUrl=\(coverUrl ?? "nil"), intro=\(intro.prefix(50))")
            #endif
            
            // 如果 JSON 中没有 title，使用 content 本身
            if title.isEmpty {
                title = entity.content
            }
        } else {
            // content 不是 JSON，直接作为 intro 使用
            title = String(entity.content.prefix(50))
            intro = entity.content
            
            #if DEBUG
            print("[ChatSystemViewModel] 非 JSON 格式，使用原始内容作为标题")
            #endif
        }
        
        return SystemMessage(
            id: entity.id,
            title: title,
            coverUrl: coverUrl,
            intro: intro,
            sendTime: entity.sendTime
        )
    }
    
    /// 标记已读
    private func markAsRead(chatId: String, maxSeqNo: Int64) {
        guard maxSeqNo > 0 else {
            #if DEBUG
            print("[ChatSystemViewModel] 没有消息需要标记已读")
            #endif
            return
        }
        
        networkService.requestPublisher(BoxIMAPI.markSystemMessageReaded(maxSeqNo: maxSeqNo))
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[ChatSystemViewModel] Mark as read error: \(error)")
                        #endif
                    }
                },
                receiveValue: { (_: EmptyResponse) in
                    #if DEBUG
                    print("[ChatSystemViewModel] 标记已读成功: maxSeqNo=\(maxSeqNo)")
                    #endif
                    // 更新本地未读计数
                    do {
                        try self.chatDAO.resetUnreadCount(chatId, ownerId: self.ownerId)
                        // 通知会话列表刷新
                        GlobalStateManager.shared.notifyRefreshChats()
                    } catch {
                        #if DEBUG
                        print("[ChatSystemViewModel] Reset unread count error: \(error)")
                        #endif
                    }
                }
            )
            .store(in: &cancellables)
    }
}
