// Core/Data/WebSocket/WebSocketManager.swift

import Foundation
import Network
import Starscream
import Combine

/// WebSocket 连接状态
enum WebSocketState {
    case disconnected
    case connecting
    case connected
    case reconnecting
}

/// WebSocket 管理器
final class WebSocketManager: NSObject {
    static let shared = WebSocketManager()
    
    
    private var socket: Starscream.WebSocket?
    private var isManualDisconnect = false
    private var reconnectAttempts = 0
    private let maxReconnectAttempts = 10
    private var heartbeatTimer: Timer?
    private var devId: Int64
    
    private let tokenManager = TokenManager.shared
    
    /// 网络路径监听
    private var pathMonitor: NWPathMonitor?
    /// 上次路径是否可用
    private var lastPathSatisfied: Bool?
    /// 上次路径为可用时是否走蜂窝
    private var lastPathUsedCellular: Bool?
    
    /// 网络切换/恢复触发重连的节流
    private let networkChangeReconnectThrottle: TimeInterval = 1.5
    private var lastNetworkChangeReconnectAt: Date?
    
    /// 防止短时间内重复 setupSocket
    private let setupSocketMinInterval: TimeInterval = 0.8
    private var lastSetupSocketAt: Date?
    
    private let connectTimeout: TimeInterval = 12
    private var connectTimeoutWorkItem: DispatchWorkItem?
    
    /// scheduleReconnect 延迟任务引用，便于前台恢复时取消残留的后台定时器
    private var reconnectWorkItem: DispatchWorkItem?
    
    /// 前台恢复心跳探测：发送心跳后等待回复，超时则判定连接已死
    private let heartbeatProbeTimeout: TimeInterval = 5
    private var heartbeatProbeWorkItem: DispatchWorkItem?
    private var isWaitingHeartbeatProbe = false
    
    
    private let stateSubject = CurrentValueSubject<WebSocketState, Never>(.disconnected)
    private let messageSubject = PassthroughSubject<WebSocketMessage, Never>()
    
    var statePublisher: AnyPublisher<WebSocketState, Never> {
        stateSubject.eraseToAnyPublisher()
    }
    
    var messagePublisher: AnyPublisher<WebSocketMessage, Never> {
        messageSubject.eraseToAnyPublisher()
    }
    
    var currentState: WebSocketState {
        stateSubject.value
    }
    
    
    private override init() {
        // 生成设备 ID
        self.devId = Int64.random(in: 0..<1000000)
        super.init()
        startNetworkPathMonitor()
    }
    
    deinit {
        pathMonitor?.cancel()
    }
    
    /// 监听网络路径变化，在网络恢复或网络切换时触发重连，使顶部显示重新连接提示
    private func startNetworkPathMonitor() {
        let monitor = NWPathMonitor()
        pathMonitor = monitor
        monitor.pathUpdateHandler = { [weak self] path in
            guard let self = self else { return }
            guard self.tokenManager.isLoggedIn else { return }
            let satisfied = (path.status == .satisfied)
            if !satisfied {
                // 网络中断：立即更新状态并断开，让消息列表顶部马上显示「重新连接」提示
                self.lastPathSatisfied = false
                self.lastPathUsedCellular = nil
                DispatchQueue.main.async {
                    self.notifyNetworkLost()
                }
                return
            }
            let usesCellular = path.usesInterfaceType(.cellular)
            let prevSatisfied = self.lastPathSatisfied
            let prevCellular = self.lastPathUsedCellular
            self.lastPathSatisfied = true
            self.lastPathUsedCellular = usesCellular
            // 仅当「从不可用恢复」或「网络类型变化」时触发，避免首次启动误触发
            let networkRestored = (prevSatisfied == false)
            let networkSwitched = (prevCellular != nil && prevCellular != usesCellular)
            if networkRestored || networkSwitched {
                DispatchQueue.main.async {
                    if networkSwitched {
                        print("[WebSocket] [网络切换] 检测到网络类型变化，触发重连以更新连接")
                    } else {
                        print("[WebSocket] [网络恢复] 网络可用，触发重连")
                    }
                    self.reconnectAfterNetworkChange()
                }
            }
        }
        monitor.start(queue: DispatchQueue.global(qos: .utility))
    }
    
    /// 网络中断时调用：立即置为「正在重连」并断开 Socket，使顶部状态条马上显示
    private func notifyNetworkLost() {
        let state = currentState
        if state == .disconnected { return }
        stopHeartbeat()
        socket?.disconnect()
        socket = nil
        isManualDisconnect = false
        stateSubject.send(.reconnecting)
    }
    
    /// 网络恢复/切换后执行重连
    private func reconnectAfterNetworkChange() {
        let state = currentState
        
        // 节流：短时间内多次网络回调只触发一次重连
        let now = Date()
        if let last = lastNetworkChangeReconnectAt, now.timeIntervalSince(last) < networkChangeReconnectThrottle {
            return
        }
        lastNetworkChangeReconnectAt = now
        
        // 仅当正在建立连接时跳过，避免重复；若已是 reconnecting则继续执行重连
        if state == .connecting { return }
        if state == .connected {
            stopHeartbeat()
            socket?.disconnect()
            socket = nil
        }
        isManualDisconnect = false
        stateSubject.send(.reconnecting)
        reconnectAttempts = 0
        setupSocket()
    }
    
    
    func connect() {
        let state = currentState
        let isLoggedIn = tokenManager.isLoggedIn
        
        print("[WebSocket] [连接] connect() 被调用, state=\(state), isLoggedIn=\(isLoggedIn), isManualDisconnect=\(isManualDisconnect)")
        
        guard isLoggedIn else {
            print("[WebSocket] [连接] 未登录，跳过连接")
            return
        }
        
        guard state == .disconnected else {
            print("[WebSocket] [连接] 跳过: 当前状态=\(state)")
            return
        }
        
        isManualDisconnect = false
        reconnectAttempts = 0
        
        setupSocket()
    }
    
    func disconnect() {
        isManualDisconnect = true
        stopHeartbeat()
        cancelPendingTimers()
        socket?.disconnect()
        socket = nil
        stateSubject.send(.disconnected)
        #if DEBUG
        print("[WebSocket] Manually disconnected")
        #endif
    }
    
    /// 当应用从后台返回前台时调用
    func checkAndReconnect() {
        let state = currentState
        let isLoggedIn = tokenManager.isLoggedIn
        
        print("[WebSocket] [前台恢复] checkAndReconnect: state=\(state), isLoggedIn=\(isLoggedIn), reconnectAttempts=\(reconnectAttempts)")
        
        guard isLoggedIn else {
            print("[WebSocket] [前台恢复] 未登录，跳过")
            return
        }
        
        // 前台恢复时：清除后台残留的定时器和节流锁，确保本次连接能真正执行
        cancelPendingTimers()
        lastSetupSocketAt = nil
        lastNetworkChangeReconnectAt = nil
        
        switch state {
        case .connected:
            // 后台期间 TCP 可能已被系统回收，Starscream 未必收到断开回调
            // 发送心跳探测，如果超时无回复则强制断开重连
            print("[WebSocket] [前台恢复] 已连接，发送心跳探测验证连接活性...")
            startHeartbeatProbe()
            return
        case .connecting:
            // connecting 也可能是后台残留的卡死状态，强制重来
            print("[WebSocket] [前台恢复] 正在连接中，强制重新连接...")
            stopHeartbeat()
            socket?.disconnect()
            socket = nil
            isManualDisconnect = false
            reconnectAttempts = 0
            setupSocket()
        case .reconnecting:
            print("[WebSocket] [前台恢复] 当前处于重连中，强制重新连接...")
            isManualDisconnect = false
            reconnectAttempts = 0
            setupSocket()
        case .disconnected:
            print("[WebSocket] [前台恢复] 未连接，立即尝试重连...")
            isManualDisconnect = false
            reconnectAttempts = 0
            setupSocket()
        }
    }
    
    /// 心跳探测：验证 .connected 状态下 TCP 连接是否真正存活
    private func startHeartbeatProbe() {
        heartbeatProbeWorkItem?.cancel()
        isWaitingHeartbeatProbe = true
        sendHeartbeat()
        
        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            guard self.isWaitingHeartbeatProbe else { return }
            self.isWaitingHeartbeatProbe = false
            print("[WebSocket] [前台恢复] ⚠️ 心跳探测超时 (\(self.heartbeatProbeTimeout)s)，连接已死，强制重连")
            self.stopHeartbeat()
            self.socket?.disconnect()
            self.socket = nil
            self.reconnectAttempts = 0
            self.stateSubject.send(.reconnecting)
            self.setupSocket()
        }
        heartbeatProbeWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + heartbeatProbeTimeout, execute: workItem)
    }
    
    /// 取消所有后台可能残留的定时任务
    private func cancelPendingTimers() {
        connectTimeoutWorkItem?.cancel()
        connectTimeoutWorkItem = nil
        reconnectWorkItem?.cancel()
        reconnectWorkItem = nil
        heartbeatProbeWorkItem?.cancel()
        heartbeatProbeWorkItem = nil
        isWaitingHeartbeatProbe = false
    }
    
    private func setupSocket() {
        guard let accessToken = tokenManager.accessToken else {
            print("[WebSocket] [连接] 无 accessToken，无法连接")
            return
        }
        
        // 防重复：避免短时间内被多处触发导致反复 connect
        let now = Date()
        if let last = lastSetupSocketAt, now.timeIntervalSince(last) < setupSocketMinInterval {
            return
        }
        lastSetupSocketAt = now
        
        // 取消旧的超时任务
        connectTimeoutWorkItem?.cancel()
        
        reconnectAttempts += 1
        print("[WebSocket] [连接] 开始连接 (第 \(reconnectAttempts) 次尝试)...")
        
        // 使用 Config 中的 wsURL
        var request = URLRequest(url: URL(string: Config.wsURL)!)
        request.setValue(accessToken, forHTTPHeaderField: "accessToken")
        request.timeoutInterval = 30
        
        socket = Starscream.WebSocket(request: request)
        socket?.delegate = self
        
        stateSubject.send(.connecting)
        socket?.connect()
        
        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            // 若仍处于连接中且没有人为断开，则认为卡住
            let state = self.currentState
            guard !self.isManualDisconnect else { return }
            if state == .connecting || state == .reconnecting {
                print("[WebSocket] [连接] ⚠️ connect timeout (\(self.connectTimeout)s), force reset and reconnect")
                self.stopHeartbeat()
                self.socket?.disconnect()
                self.socket = nil
                self.stateSubject.send(.disconnected)
                self.scheduleReconnect()
            }
        }
        connectTimeoutWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + connectTimeout, execute: workItem)
        
        print("[WebSocket] [连接] 正在连接到 \(Config.wsURL)")
    }
    
    
    private func scheduleReconnect() {
        guard !isManualDisconnect else {
            print("[WebSocket] [重连] 跳过: isManualDisconnect=true")
            return
        }
        guard reconnectAttempts < maxReconnectAttempts else {
            print("[WebSocket] [重连] ✗ 达到最大重连次数 (\(maxReconnectAttempts))，放弃重连")
            stateSubject.send(.disconnected)
            // 一段时间后重置尝试次数，便于用户回到前台时能再次自动重连
            DispatchQueue.main.asyncAfter(deadline: .now() + 60) { [weak self] in
                guard let self = self, !self.isManualDisconnect else { return }
                self.reconnectAttempts = 0
                print("[WebSocket] [重连] 已重置重连次数，下次前台恢复可再次尝试")
            }
            return
        }
        
        stateSubject.send(.reconnecting)
        
        // 使用 Config 中的 reconnectDelay
        let delay = Config.reconnectDelay
        
        print("[WebSocket] [重连] 计划 \(delay) 秒后重连 (已尝试 \(reconnectAttempts)/\(maxReconnectAttempts) 次)...")
        
        reconnectWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            print("[WebSocket] [重连] 延迟结束，开始重连...")
            self.setupSocket()
        }
        reconnectWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: workItem)
    }
    
    
    /// 登录成功后启动心跳：按固定间隔发送 cmd=1，防止服务端/NAT 因空闲断开连接
    /// 定时器绑定到 RunLoop.main，确保应用静止时仍能持续触发
    private func startHeartbeat() {
        stopHeartbeat()
        let interval = Config.heartbeatInterval
        if Thread.isMainThread {
            scheduleHeartbeatTimer(interval: interval)
        } else {
            DispatchQueue.main.async { [weak self] in
                self?.scheduleHeartbeatTimer(interval: interval)
            }
        }
    }
    
    private func scheduleHeartbeatTimer(interval: TimeInterval) {
        stopHeartbeat()
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            self?.sendHeartbeat()
        }
        RunLoop.main.add(timer, forMode: .common)
        heartbeatTimer = timer
    }
    
    private func stopHeartbeat() {
        heartbeatTimer?.invalidate()
        heartbeatTimer = nil
    }
    
    private func sendHeartbeat() {
        // 1, data: {}
        // 直接构建 JSON 字典发送
        let heartbeat: [String: Any] = [
            "cmd": WebSocketCommand.heartbeat.rawValue,
            "data": [String: Any]()
        ]
        sendRaw(heartbeat)
        
        #if DEBUG
        print("[WebSocket] Sent heartbeat")
        #endif
    }
    
    // - Send Message
    
    func send(_ message: WebSocketMessage) {
        guard currentState == .connected else {
            #if DEBUG
            print("[WebSocket] Not connected, cannot send message")
            #endif
            return
        }
        
        do {
            let data = try JSONEncoder().encode(message)
            // 使用 write 发送文本消息
            if let jsonString = String(data: data, encoding: .utf8) {
                socket?.write(string: jsonString)
            }
        } catch {
            #if DEBUG
            print("[WebSocket] Encode error: \(error)")
            #endif
        }
    }
    
    /// 发送原始 JSON 字典
    /// socketTask.send })
    private func sendRaw(_ dict: [String: Any]) {
        guard currentState == .connected else {
            #if DEBUG
            print("[WebSocket] Not connected, cannot send message")
            #endif
            return
        }
        
        do {
            let data = try JSONSerialization.data(withJSONObject: dict, options: [])
            // 使用 write 发送文本消息，而不是 write 发送二进制
            // socketTask.send })
            if let jsonString = String(data: data, encoding: .utf8) {
                socket?.write(string: jsonString)
                #if DEBUG
                print("[WebSocket] Sent raw message: \(jsonString.prefix(200))")
                #endif
            }
        } catch {
            #if DEBUG
            print("[WebSocket] Serialize error: \(error)")
            #endif
        }
    }
    
    /// 直接发送原始 JSON 字典
    /// socketTask.send })
    private func sendRawDirect(_ dict: [String: Any]) {
        do {
            let data = try JSONSerialization.data(withJSONObject: dict, options: [])
            // 使用 write 发送文本消息，而不是 write 发送二进制
            if let jsonString = String(data: data, encoding: .utf8) {
                socket?.write(string: jsonString)
                #if DEBUG
                print("[WebSocket] Sent raw message directly: \(jsonString.prefix(200))")
                #endif
            }
        } catch {
            #if DEBUG
            print("[WebSocket] Serialize error: \(error)")
            #endif
        }
    }
    
    func send<T: Encodable>(cmd: WebSocketCommand, data: T) {
        do {
            let jsonData = try JSONEncoder().encode(data)
            let jsonString = String(data: jsonData, encoding: .utf8) ?? "{}"
            let message = WebSocketMessage(cmd: cmd, dataString: jsonString)
            send(message)
        } catch {
            #if DEBUG
            print("[WebSocket] Encode data error: \(error)")
            #endif
        }
    }
    
    // - Send Private Message
    
    /// 发送私聊消息
    /// - type: 消息类型
    /// - recvId: 接收者 ID
    /// - content: 消息内容
    func sendPrivateMessage(type: Int, recvId: Int64, content: String? = nil) {
        guard currentState == .connected else {
            #if DEBUG
            print("[WebSocket] Not connected, cannot send private message")
            #endif
            return
        }
        
        var data: [String: Any] = [
            "type": type,
            "recvId": recvId
        ]
        
        if let content = content {
            data["content"] = content
        }
        
        let message: [String: Any] = [
            "cmd": WebSocketCommand.privateMessage.rawValue,
            "data": data
        ]
        
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: message, options: [])
            // 使用 write 发送文本消息
            if let jsonString = String(data: jsonData, encoding: .utf8) {
                socket?.write(string: jsonString)
                #if DEBUG
                print("[WebSocket] Sent private message: type=\(type), recvId=\(recvId)")
                #endif
            }
        } catch {
            #if DEBUG
            print("[WebSocket] Send private message error: \(error)")
            #endif
        }
    }
    
    // - Send Group Message
    
    /// 发送群聊消息
    /// - type: 消息类型
    /// - groupId: 群组 ID
    /// - content: 消息内容
    /// - recvId: 接收者 ID
    func sendGroupMessage(type: Int, groupId: Int64, content: String? = nil, recvId: Int64? = nil) {
        guard currentState == .connected else {
            #if DEBUG
            print("[WebSocket] Not connected, cannot send group message")
            #endif
            return
        }
        
        var data: [String: Any] = [
            "type": type,
            "groupId": groupId
        ]
        
        if let content = content {
            data["content"] = content
        }
        
        if let recvId = recvId {
            data["recvId"] = recvId
        }
        
        let message: [String: Any] = [
            "cmd": WebSocketCommand.groupMessage.rawValue,
            "data": data
        ]
        
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: message, options: [])
            // 使用 write 发送文本消息
            if let jsonString = String(data: jsonData, encoding: .utf8) {
                socket?.write(string: jsonString)
                #if DEBUG
                print("[WebSocket] Sent group message: type=\(type), groupId=\(groupId)")
                #endif
            }
        } catch {
            #if DEBUG
            print("[WebSocket] Send group message error: \(error)")
            #endif
        }
    }
    
    // - Send Login
    
    /// 发送登录请求
    /// 因为此时 WebSocket 已连接但状态尚未更新为 .connected
    private func sendLogin() {
        guard let accessToken = tokenManager.accessToken else { return }
        
        // 0, data: { accessToken, devId }
        let loginMessage: [String: Any] = [
            "cmd": WebSocketCommand.login.rawValue,
            "data": [
                "accessToken": accessToken,
                "devId": devId
            ]
        ]
        
        sendRawDirect(loginMessage)
        
        #if DEBUG
        print("[WebSocket] Sent login request")
        #endif
    }
}


extension WebSocketManager: Starscream.WebSocketDelegate {
    func didReceive(event: Starscream.WebSocketEvent, client: Starscream.WebSocketClient) {
        switch event {
        case .connected(let headers):
            print("[WebSocket] [连接] ✓ Socket 连接成功 (第 \(reconnectAttempts) 次尝试)")
            // 连接成功后发送登录命令
            // 状态会在收到登录成功响应后设置为 .connected
            sendLogin()
            
        case .disconnected(let reason, let code):
            print("[WebSocket] [连接] 断开连接: reason=\(reason), code=\(code)")
            stopHeartbeat()
            connectTimeoutWorkItem?.cancel()
            stateSubject.send(.disconnected)
            scheduleReconnect()
            
        case .text(let text):
            handleTextMessage(text)
            
        case .binary(let data):
            if let text = String(data: data, encoding: .utf8) {
                handleTextMessage(text)
            }
            
        case .ping(_):
            break
            
        case .pong(_):
            break
            
        case .viabilityChanged(let isViable):
            print("[WebSocket] [状态] viabilityChanged: \(isViable)")
            
        case .reconnectSuggested(let shouldReconnect):
            print("[WebSocket] [状态] reconnectSuggested: \(shouldReconnect)")
            if shouldReconnect {
                scheduleReconnect()
            }
            
        case .cancelled:
            print("[WebSocket] [连接] ✗ 连接被取消 (第 \(reconnectAttempts) 次)")
            connectTimeoutWorkItem?.cancel()
            stateSubject.send(.disconnected)
            scheduleReconnect()
            
        case .error(let error):
            print("[WebSocket] [连接] ✗ 连接错误 (第 \(reconnectAttempts) 次): \(String(describing: error))")
            connectTimeoutWorkItem?.cancel()
            stateSubject.send(.disconnected)
            scheduleReconnect()
            
        case .peerClosed:
            print("[WebSocket] [连接] 对端关闭连接")
            connectTimeoutWorkItem?.cancel()
            stateSubject.send(.disconnected)
            scheduleReconnect()
        }
    }
    
    private func handleTextMessage(_ text: String) {
        #if DEBUG
        print("[WebSocket] Received message: \(text.prefix(200))")
        #endif
        
        guard let data = text.data(using: .utf8) else {
            #if DEBUG
            print("[WebSocket] Failed to convert text to data")
            #endif
            return
        }
        
        do {
            let message = try JSONDecoder().decode(WebSocketMessage.self, from: data)
            
            #if DEBUG
            print("[WebSocket] Decoded message cmd: \(message.cmd.rawValue)")
            #endif
            
            // 处理登录成功和心跳响应
            switch message.cmd {
            case .login:
                // 登录成功，开始心跳
                stateSubject.send(.connected)
                reconnectAttempts = 0
                startHeartbeat()
                connectTimeoutWorkItem?.cancel()
                #if DEBUG
                print("[WebSocket] Login successful, state set to connected")
                #endif
                
            case .heartbeat:
                // 心跳响应：若正在等待前台探测回复，则取消超时
                if isWaitingHeartbeatProbe {
                    isWaitingHeartbeatProbe = false
                    heartbeatProbeWorkItem?.cancel()
                    heartbeatProbeWorkItem = nil
                    print("[WebSocket] [前台恢复] 心跳探测收到回复，连接正常")
                }
                #if DEBUG
                print("[WebSocket] Heartbeat response")
                #endif
                
            default:
                // 其他消息转发到 MessageDispatcher
                MessageDispatcher.shared.dispatch(message)
            }
        } catch {
            #if DEBUG
            print("[WebSocket] Decode message error: \(error), text: \(text)")
            #endif
        }
    }
}
