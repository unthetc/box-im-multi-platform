// Core/Common/State/MessageDispatcher.swift

import Foundation
import Combine

/// 引用消息数据
struct WsQuoteMessage: Codable {
    let id: Int64
    let sendId: Int64
    let sendNickName: String?
    let sendHeadImage: String?
    let type: Int
    let content: String
    let sendTime: Int64?
    let status: Int?
}

/// 消息数据模型
struct WsMessageData: Codable {
    let id: Int64? // 改为可选，RTC 信令消息没有此字段


    let sendId: Int64? // 改为可选，回执消息没有此字段


    let recvId: Int64?
    let groupId: Int64?
    let type: Int
    let content: String?
    let sendTime: Int64? // 改为可选，RTC 信令消息没有此字段


    let status: Int?
    let sendNickName: String?
    let sendHeadImage: String?
    let atUserIds: [Int64]?
    let quoteMessageId: Int64?
    let quoteMessage: WsQuoteMessage? // 引用消息完整数据


    let receipt: Bool?
    let readedCount: Int?
    let receiptOk: Bool?
    let seqNo: Int64?
    let title: String?
    let coverUrl: String?
    let intro: String?
    let tmpId: String? // 临时消息 ID



    private enum CodingKeys: String, CodingKey {
        case id, sendId, recvId, groupId, type, content, sendTime, status
        case sendNickName, sendHeadImage, atUserIds, quoteMessageId, quoteMessage
        case receipt, readedCount, receiptOk, seqNo, title, coverUrl, intro, tmpId
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.decodeInt64Flexible(forKey: .id)
        sendId = container.decodeInt64Flexible(forKey: .sendId)
        recvId = container.decodeInt64Flexible(forKey: .recvId)
        groupId = container.decodeInt64Flexible(forKey: .groupId)
        type = container.decodeIntFlexible(forKey: .type) ?? 0
        content = try? container.decode(String.self, forKey: .content)
        sendTime = container.decodeInt64Flexible(forKey: .sendTime)
        status = container.decodeIntFlexible(forKey: .status)
        sendNickName = try? container.decode(String.self, forKey: .sendNickName)
        sendHeadImage = try? container.decode(String.self, forKey: .sendHeadImage)
        atUserIds = (try? container.decode([Int64].self, forKey: .atUserIds))
            ?? container.decodeInt64ArrayFlexible(forKey: .atUserIds)
        quoteMessageId = container.decodeInt64Flexible(forKey: .quoteMessageId)
        quoteMessage = try? container.decode(WsQuoteMessage.self, forKey: .quoteMessage)
        receipt = container.decodeBoolFlexible(forKey: .receipt)
        readedCount = container.decodeIntFlexible(forKey: .readedCount)
        receiptOk = container.decodeBoolFlexible(forKey: .receiptOk)
        seqNo = container.decodeInt64Flexible(forKey: .seqNo)
        title = try? container.decode(String.self, forKey: .title)
        coverUrl = try? container.decode(String.self, forKey: .coverUrl)
        intro = try? container.decode(String.self, forKey: .intro)
        tmpId = try? container.decode(String.self, forKey: .tmpId)
    }
    
    // 计算属性：获取 chatId
    var chatId: Int64? {
        return groupId ?? recvId
    }
    
    /// 是否为私聊 RTC 信令消息
    var isRtcPrivateMessage: Bool {
        return type >= 100 && type < 200
    }
    
    /// 是否为群聊 RTC 信令消息
    var isRtcGroupMessage: Bool {
        return type >= 200 && type < 300
    }
    
    /// 是否为任意 RTC 信令消息
    var isRtcMessage: Bool {
        return isRtcPrivateMessage || isRtcGroupMessage
    }
}

private extension KeyedDecodingContainer {
    func decodeInt64Flexible(forKey key: Key) -> Int64? {
        if let value = try? decode(Int64.self, forKey: key) { return value }
        if let value = try? decode(Int.self, forKey: key) { return Int64(value) }
        if let value = try? decode(String.self, forKey: key) { return Int64(value) }
        return nil
    }

    func decodeIntFlexible(forKey key: Key) -> Int? {
        if let value = try? decode(Int.self, forKey: key) { return value }
        if let value = try? decode(Int64.self, forKey: key) { return Int(value) }
        if let value = try? decode(String.self, forKey: key) { return Int(value) }
        return nil
    }

    func decodeInt64ArrayFlexible(forKey key: Key) -> [Int64]? {
        if let values = try? decode([String].self, forKey: key) {
            return values.compactMap { Int64($0) }
        }
        return nil
    }
}

/// 消息分发器
/// 功能
/// 1. 解析 WebSocket 消息
/// 2. 根据 cmd 类型分发到对应处理器
/// 3. 缓冲区管理
final class MessageDispatcher {
    static let shared = MessageDispatcher()
    
    
    private var privateMessageBuffer: [WsMessageData] = []
    private var groupMessageBuffer: [WsMessageData] = []
    private var systemMessageBuffer: [WsMessageData] = []
    private let bufferQueue = DispatchQueue(label: "com.guairongyi.zs.messageDispatcher.buffer")
    
    private var isAppInitialized = false
    private var isLoadingOfflineMessages = false
    
    // 第 2 层缓冲：消息 Handler尚未订阅时暂存消息
    // 防止 PassthroughSubject.send 在无订阅者时丢弃消息
    private var isHandlerReady = false
    private var pendingPrivateMessages: [WsMessageData] = []
    private var pendingGroupMessages: [WsMessageData] = []
    private var pendingSystemMessages: [WsMessageData] = []
    private let pendingQueue = DispatchQueue(label: "com.guairongyi.zs.messageDispatcher.pending")
    
    
    private let privateMessageSubject = PassthroughSubject<WsMessageData, Never>()
    private let groupMessageSubject = PassthroughSubject<WsMessageData, Never>()
    private let systemMessageSubject = PassthroughSubject<WsMessageData, Never>()
    private let forceLogoutSubject = PassthroughSubject<Void, Never>()
    
    var privateMessagePublisher: AnyPublisher<WsMessageData, Never> {
        privateMessageSubject.eraseToAnyPublisher()
    }
    
    var groupMessagePublisher: AnyPublisher<WsMessageData, Never> {
        groupMessageSubject.eraseToAnyPublisher()
    }
    
    var systemMessagePublisher: AnyPublisher<WsMessageData, Never> {
        systemMessageSubject.eraseToAnyPublisher()
    }
    
    var forceLogoutPublisher: AnyPublisher<Void, Never> {
        forceLogoutSubject.eraseToAnyPublisher()
    }
    
    
    private init() {}
    
    // - App State
    
    func setAppInitialized(_ initialized: Bool) {
        isAppInitialized = initialized
    }
    
    func setLoadingOfflineMessages(_ loading: Bool) {
        isLoadingOfflineMessages = loading
    }
    
    /// 由 ChatRepository.setupMessageHandling 在订阅建立后调用
    /// flush 所有在订阅建立前已到达的消息
    func setHandlerReady() {
        pendingQueue.async { [weak self] in
            guard let self = self else { return }
            
            let privateMsgs = self.pendingPrivateMessages
            let groupMsgs = self.pendingGroupMessages
            let systemMsgs = self.pendingSystemMessages
            self.pendingPrivateMessages.removeAll()
            self.pendingGroupMessages.removeAll()
            self.pendingSystemMessages.removeAll()
            
            if !privateMsgs.isEmpty || !groupMsgs.isEmpty || !systemMsgs.isEmpty {
                #if DEBUG
                print("[MessageDispatcher] handler ready, flushing \(privateMsgs.count) private + \(groupMsgs.count) group + \(systemMsgs.count) system pending messages")
                #endif
                DispatchQueue.main.async {
                    privateMsgs.forEach { self.privateMessageSubject.send($0) }
                    groupMsgs.forEach { self.groupMessageSubject.send($0) }
                    systemMsgs.forEach { self.systemMessageSubject.send($0) }
                }
            }
            
            // 在 flush 完成后再设置 ready，避免 flush 期间新消息绕过 pending 直接发送导致乱序
            self.isHandlerReady = true
        }
    }
    
    /// 退出登录时重置 handler 状态，清空 pending
    func resetHandlerReady() {
        pendingQueue.async { [weak self] in
            self?.isHandlerReady = false
            self?.pendingPrivateMessages.removeAll()
            self?.pendingGroupMessages.removeAll()
            self?.pendingSystemMessages.removeAll()
        }
    }
    
    
    /// 分发 WebSocket 消息
    func dispatch(_ message: WebSocketMessage) {
        switch message.cmd {
        case .login:
            // 登录成功已在 WebSocketManager 中处理
            break
            
        case .heartbeat:
            // 心跳响应已在 WebSocketManager 中处理
            break
            
        case .forceLogout:
            handleForceLogout()
            
        case .privateMessage:
            handlePrivateMessage(message.dataString)
            
        case .groupMessage:
            handleGroupMessage(message.dataString)
            
        case .systemMessage:
            handleSystemMessage(message.dataString)
        }
    }
    
    // - Handle Messages
    
    private func handleForceLogout() {
        #if DEBUG
        print("[MessageDispatcher] Force logout")
        #endif
        forceLogoutSubject.send(())
    }
    
    private func handlePrivateMessage(_ data: String?) {
        guard let msgData = parseMessageData(data) else { return }
        
        if !isAppInitialized || isLoadingOfflineMessages {
            bufferQueue.async { [weak self] in
                self?.privateMessageBuffer.append(msgData)
            }
        } else {
            emitPrivateMessage(msgData)
        }
    }
    
    private func handleGroupMessage(_ data: String?) {
        guard let msgData = parseMessageData(data) else { return }
        
        // 如果正在加载离线消息，先存入缓冲区
        if !isAppInitialized || isLoadingOfflineMessages {
            bufferQueue.async { [weak self] in
                self?.groupMessageBuffer.append(msgData)
            }
        } else {
            emitGroupMessage(msgData)
        }
    }
    
    private func handleSystemMessage(_ data: String?) {
        guard let msgData = parseMessageData(data) else { return }
        
        // 如果正在加载离线消息，先存入缓冲区
        if !isAppInitialized || isLoadingOfflineMessages {
            bufferQueue.async { [weak self] in
                self?.systemMessageBuffer.append(msgData)
            }
        } else {
            emitSystemMessage(msgData)
        }
    }
    
    // - Emit Messages
    
    /// 发射消息时检查 handler 是否就绪，未就绪则暂存到 pending 队列
    private func emitPrivateMessage(_ msgData: WsMessageData) {
        pendingQueue.async { [weak self] in
            guard let self = self else { return }
            if self.isHandlerReady {
                DispatchQueue.main.async {
                    self.privateMessageSubject.send(msgData)
                }
            } else {
                self.pendingPrivateMessages.append(msgData)
                #if DEBUG
                print("[MessageDispatcher] handler not ready, buffered private message id=\(msgData.id ?? 0)")
                #endif
            }
        }
        #if DEBUG
        print("[MessageDispatcher] Private message: type=\(msgData.type), id=\(msgData.id ?? 0)")
        #endif
    }
    
    private func emitGroupMessage(_ msgData: WsMessageData) {
        pendingQueue.async { [weak self] in
            guard let self = self else { return }
            if self.isHandlerReady {
                DispatchQueue.main.async {
                    self.groupMessageSubject.send(msgData)
                }
            } else {
                self.pendingGroupMessages.append(msgData)
                #if DEBUG
                print("[MessageDispatcher] handler not ready, buffered group message id=\(msgData.id ?? 0)")
                #endif
            }
        }
        #if DEBUG
        print("[MessageDispatcher] Group message: type=\(msgData.type), id=\(msgData.id ?? 0)")
        #endif
    }
    
    private func emitSystemMessage(_ msgData: WsMessageData) {
        pendingQueue.async { [weak self] in
            guard let self = self else { return }
            if self.isHandlerReady {
                DispatchQueue.main.async {
                    self.systemMessageSubject.send(msgData)
                }
            } else {
                self.pendingSystemMessages.append(msgData)
                #if DEBUG
                print("[MessageDispatcher] handler not ready, buffered system message id=\(msgData.id ?? 0)")
                #endif
            }
        }
        #if DEBUG
        print("[MessageDispatcher] System message: type=\(msgData.type), id=\(msgData.id ?? 0)")
        #endif
    }
    
    // - Buffer Management
    
    /// 刷新缓冲区消息
    func flushBufferedMessages() {
        bufferQueue.async { [weak self] in
            guard let self = self else { return }
            
            // 处理私聊消息缓冲
            let privateMessages = self.privateMessageBuffer
            self.privateMessageBuffer.removeAll()
            DispatchQueue.main.async {
                privateMessages.forEach { self.emitPrivateMessage($0) }
            }
            
            // 处理群聊消息缓冲
            let groupMessages = self.groupMessageBuffer
            self.groupMessageBuffer.removeAll()
            DispatchQueue.main.async {
                groupMessages.forEach { self.emitGroupMessage($0) }
            }
            
            // 处理系统消息缓冲
            let systemMessages = self.systemMessageBuffer
            self.systemMessageBuffer.removeAll()
            DispatchQueue.main.async {
                systemMessages.forEach { self.emitSystemMessage($0) }
            }
        }
    }
    
    /// 清空缓冲区
    func clearBuffers() {
        bufferQueue.async { [weak self] in
            self?.privateMessageBuffer.removeAll()
            self?.groupMessageBuffer.removeAll()
            self?.systemMessageBuffer.removeAll()
        }
    }
    
    
    /// 解析消息数据
    /// - Parameter data: JSON 字符串或 nil
    /// - Returns: 解析后的 WsMessageData
    private func parseMessageData(_ data: String?) -> WsMessageData? {
        guard let data = data else {
            print("[MessageDispatcher] Parse message data: data is nil")
            return nil
        }
        
        guard let jsonData = data.data(using: .utf8) else {
            print("[MessageDispatcher] Parse message data: cannot convert to data")
            return nil
        }
        
        do {
            let msgData = try JSONDecoder().decode(WsMessageData.self, from: jsonData)
            print("[MessageDispatcher] ========================================")
            print("[MessageDispatcher]  消息解析成功: type=\(msgData.type), id=\(msgData.id ?? 0), sendId=\(msgData.sendId ?? 0)")
            if msgData.isRtcMessage {
                print("[MessageDispatcher]  这是 RTC 消息！type=\(msgData.type), isRtcPrivate=\(msgData.isRtcPrivateMessage), isRtcGroup=\(msgData.isRtcGroupMessage)")
            }
            return msgData
        } catch {
            print("[MessageDispatcher] ========================================")
            print("[MessageDispatcher]  Parse message data error: \(error)")
            print("[MessageDispatcher] data: \(data.prefix(200))")
            return nil
        }
    }
}
