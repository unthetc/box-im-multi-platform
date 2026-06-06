// Core/Common/Push/PushNotificationManager.swift

import Foundation
import UserNotifications
import UIKit
import Combine

/// 推送通知管理器
/// 配置个推时走个推通道与 `/user/reportCid`；未配置时走系统 APNs + `/user/device/register`
final class PushNotificationManager: NSObject, ObservableObject {
    static let shared = PushNotificationManager()
    
    // - Published Properties
    
    /// 设备 Token
    @Published private(set) var deviceToken: String?
    
    /// 是否已授权
    @Published private(set) var isAuthorized: Bool = false
    
    /// 授权状态
    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined
    
    
    /// 收到通知回调
    var onNotificationReceived: ((PushNotification) -> Void)?
    
    /// 点击通知回调
    var onNotificationTapped: ((PushNotification) -> Void)?
    
    /// Token 更新回调
    var onTokenUpdated: ((String) -> Void)?
    
    // - Private Properties
    
    private let notificationCenter = UNUserNotificationCenter.current()
    private var cancellables = Set<AnyCancellable>()
    
    
    private override init() {
        super.init()
        if !GetuiCredentials.isConfigured {
            notificationCenter.delegate = self
        }
    }
    
    // - Public Methods
    
    /// 请求通知权限
    func requestAuthorization(completion: ((Bool, Error?) -> Void)? = nil) {
        let options: UNAuthorizationOptions = [.alert, .badge, .sound]
        
        notificationCenter.requestAuthorization(options: options) { [weak self] granted, error in
            DispatchQueue.main.async {
                self?.isAuthorized = granted
                
                if granted {
                    if GetuiCredentials.isConfigured {
                        GetuiPushRegistration.registerRemoteAfterAuthorized()
                    } else {
                        self?.registerForRemoteNotifications()
                    }
                }
                
                #if DEBUG
                print("[PushNotificationManager] 授权结果: \(granted ? "已授权" : "未授权")")
                #endif
                
                completion?(granted, error)
            }
        }
    }
    
    /// 检查授权状态
    func checkAuthorizationStatus(completion: ((UNAuthorizationStatus) -> Void)? = nil) {
        notificationCenter.getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                self?.authorizationStatus = settings.authorizationStatus
                self?.isAuthorized = settings.authorizationStatus == .authorized
                
                #if DEBUG
                print("[PushNotificationManager] 授权状态: \(settings.authorizationStatus.rawValue)")
                #endif
                
                completion?(settings.authorizationStatus)
            }
        }
    }
    
    /// 注册远程推送
    func registerForRemoteNotifications() {
        DispatchQueue.main.async {
            UIApplication.shared.registerForRemoteNotifications()
        }
    }
    
    /// 设置设备 Token
    func setDeviceToken(_ token: Data) {
        let tokenString = token.map { String(format: "%02.2hhx", $0) }.joined()
        deviceToken = tokenString
        
        #if DEBUG
        print("[PushNotificationManager] 设备 Token: \(tokenString)")
        #endif
        
        // 通知 Token 更新
        onTokenUpdated?(tokenString)

        // 个推自动关联 deviceToken 与 cid，服务端离线推送以 `/user/reportCid` 为准
        if !GetuiCredentials.isConfigured {
            uploadTokenToServer(tokenString)
        }
    }
    
    /// Token 注册失败
    func didFailToRegisterForRemoteNotifications(error: Error) {
        #if DEBUG
        print("[PushNotificationManager] Token 注册失败: \(error)")
        #endif
    }
    
    /// 清除角标
    func clearBadge() {
        DispatchQueue.main.async {
            UIApplication.shared.applicationIconBadgeNumber = 0
        }
    }
    
    /// 设置角标
    func setBadge(_ count: Int) {
        DispatchQueue.main.async {
            UIApplication.shared.applicationIconBadgeNumber = count
        }
    }
    
    /// 发送本地通知
    func sendLocalNotification(
        title: String,
        body: String,
        userInfo: [String: Any] = [:],
        identifier: String = UUID().uuidString,
        delay: TimeInterval = 0
    ) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.userInfo = userInfo
        
        let trigger: UNNotificationTrigger?
        if delay > 0 {
            trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
        } else {
            trigger = nil
        }
        
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        
        notificationCenter.add(request) { error in
            if let error = error {
                #if DEBUG
                print("[PushNotificationManager] 发送本地通知失败: \(error)")
                #endif
            }
        }
    }
    
    /// 移除所有已投递的通知
    func removeAllDeliveredNotifications() {
        notificationCenter.removeAllDeliveredNotifications()
    }
    
    /// 移除所有待处理的通知
    func removeAllPendingNotifications() {
        notificationCenter.removeAllPendingNotificationRequests()
    }
    
    // - Private Methods
    
    /// 上报 Token 到服务器
    private func uploadTokenToServer(_ token: String) {
        // 获取当前用户 Token
        guard TokenManager.shared.accessToken != nil else {
            #if DEBUG
            print("[PushNotificationManager] 用户未登录，暂不上报 Token")
            #endif
            return
        }
        
        // 调用 API 上报设备 Token
        let networkService = NetworkService.shared
        networkService.requestPublisher(BoxIMAPI.registerDevice(token: token, platform: "ios"))
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[PushNotificationManager] 上报 Token 失败: \(error)")
                        #endif
                    }
                },
                receiveValue: { (_: DeviceTokenResponse) in
                    #if DEBUG
                    print("[PushNotificationManager] Token 上报成功")
                    #endif
                }
            )
            .store(in: &cancellables)
    }
    
    /// 个推代理：前台展示
    func handleGetuiWillPresent(
        notification: UNNotification,
        completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        let userInfo = notification.request.content.userInfo
        #if DEBUG
        print("[PushNotificationManager] 前台收到通知(Getui): \(userInfo)")
        #endif
        if let pushNotification = parseNotification(userInfo: userInfo) {
            onNotificationReceived?(pushNotification)
        }
        completionHandler([.banner, .sound, .badge])
    }

    /// 个推代理：点击或后台送达
    func handleGetuiDidReceive(
        userInfo: [AnyHashable: Any],
        response: UNNotificationResponse?,
        fetchCompletionHandler: ((UIBackgroundFetchResult) -> Void)?
    ) {
        if let response = response {
            let ui = response.notification.request.content.userInfo
            #if DEBUG
            print("[PushNotificationManager] 点击通知(Getui): \(ui)")
            #endif
            if let pushNotification = parseNotification(userInfo: ui) {
                onNotificationTapped?(pushNotification)
            }
        } else {
            #if DEBUG
            print("[PushNotificationManager] 收到通知(Getui): \(userInfo)")
            #endif
            if let pushNotification = parseNotification(userInfo: userInfo) {
                onNotificationReceived?(pushNotification)
            }
        }
        fetchCompletionHandler?(.newData)
    }

    /// 解析推送通知
    private func parseNotification(userInfo: [AnyHashable: Any]) -> PushNotification? {
        let hasAps = userInfo["aps"] != nil
        let hasPayload = (userInfo["payload"] as? String)?.isEmpty == false
        guard hasAps || hasPayload else { return nil }

        var title = ""
        var body = ""
        if let aps = userInfo["aps"] as? [String: Any] {
            if let alert = aps["alert"] as? [String: Any] {
                title = alert["title"] as? String ?? ""
                body = alert["body"] as? String ?? ""
            } else if let alert = aps["alert"] as? String {
                body = alert
            }
        }

        var merged: [String: Any] = [:]
        for (k, v) in userInfo {
            if let ks = k as? String { merged[ks] = v }
        }
        if let p = userInfo["payload"] as? String,
           let d = p.data(using: .utf8),
           let obj = try? JSONSerialization.jsonObject(with: d) as? [String: Any] {
            for (k, v) in obj { merged[k] = v }
        }

        let backendType: Int? = {
            if let t = merged["type"] as? Int { return t }
            if let n = merged["type"] as? NSNumber { return n.intValue }
            if let s = merged["type"] as? String { return Int(s) }
            return nil
        }()

        let mapped: PushNotificationType = {
            guard let t = backendType else {
                if let s = merged["type"] as? String { return PushNotificationType(rawValue: s) ?? .unknown }
                return .unknown
            }
            switch t {
            case MessageType.rtcGroupSetup.rawValue, MessageType.rtcSetupVoice.rawValue, MessageType.rtcSetupVideo.rawValue:
                return .call
            case MessageType.friendReqApply.rawValue:
                return .friendRequest
            case MessageType.systemMessage.rawValue:
                return .system
            default:
                return .message
            }
        }()

        let chatId = merged["chatId"] as? String
        let senderId = (merged["senderId"] as? NSNumber)?.int64Value ?? (merged["sendId"] as? NSNumber)?.int64Value
        let messageId = (merged["messageId"] as? NSNumber)?.int64Value ?? (merged["id"] as? NSNumber)?.int64Value

        return PushNotification(
            title: title,
            body: body,
            type: mapped,
            chatId: chatId,
            senderId: senderId,
            messageId: messageId,
            userInfo: userInfo
        )
    }
}

// - Device Token Response

/// 设备 Token 注册响应
private struct DeviceTokenResponse: Codable {
    // 空响应，API 可能不返回数据
}


extension PushNotificationManager: UNUserNotificationCenterDelegate {
    /// 前台收到通知
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        let userInfo = notification.request.content.userInfo
        
        #if DEBUG
        print("[PushNotificationManager] 前台收到通知: \(userInfo)")
        #endif
        
        // 解析并通知
        if let pushNotification = parseNotification(userInfo: userInfo) {
            onNotificationReceived?(pushNotification)
        }
        
        // 显示通知
        completionHandler([.banner, .sound, .badge])
    }
    
    /// 点击通知
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        
        #if DEBUG
        print("[PushNotificationManager] 点击通知: \(userInfo)")
        #endif
        
        // 解析并通知
        if let pushNotification = parseNotification(userInfo: userInfo) {
            onNotificationTapped?(pushNotification)
        }
        
        completionHandler()
    }
}

// - Push Notification Model

/// 推送通知模型
struct PushNotification {
    let title: String
    let body: String
    let type: PushNotificationType
    let chatId: String?
    let senderId: Int64?
    let messageId: Int64?
    let userInfo: [AnyHashable: Any]
}

/// 推送通知类型
enum PushNotificationType: String {
    case message = "message" // 新消息


    case friendRequest = "friend" // 好友请求


    case groupInvite = "group" // 群组邀请


    case call = "call" // 通话


    case system = "system" // 系统通知


    case unknown = ""
}
