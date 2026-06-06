// Core/Common/Push/NotificationHandler.swift

import Foundation
import SwiftUI
import Combine

/// 通知处理器
/// 处理通知点击后的导航等操作
final class NotificationHandler: ObservableObject {
    static let shared = NotificationHandler()
    
    // - Published Properties
    
    /// 需要导航到的聊天
    @Published var navigateToChatId: String?
    
    /// 需要显示的好友请求
    @Published var showFriendRequest: Bool = false
    
    /// 需要显示的群组邀请
    @Published var showGroupInvite: Bool = false
    
    /// 待处理的通知
    @Published var pendingNotification: PushNotification?
    
    // - Private Properties
    
    private var cancellables = Set<AnyCancellable>()
    
    
    private init() {
        setupNotificationHandlers()
    }
    
    
    private func setupNotificationHandlers() {
        // 监听通知点击
        PushNotificationManager.shared.onNotificationTapped = { [weak self] notification in
            self?.handleNotificationTap(notification)
        }
        
        // 监听前台通知
        PushNotificationManager.shared.onNotificationReceived = { [weak self] notification in
            self?.handleNotificationReceived(notification)
        }
    }
    
    // - Public Methods
    
    /// 处理启动时的通知
    func handleLaunchNotification(_ userInfo: [AnyHashable: Any]) {
        #if DEBUG
        print("[NotificationHandler] 处理启动通知: \(userInfo)")
        #endif
        
        // 延迟处理，等待应用初始化完成
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            PushPayloadRouter.route(userInfo: userInfo)
        }
    }
    
    /// 清除导航状态
    func clearNavigationState() {
        navigateToChatId = nil
        showFriendRequest = false
        showGroupInvite = false
        pendingNotification = nil
    }
    
    /// 处理应用进入前台
    func handleAppDidBecomeActive() {
        // 清除角标
        PushNotificationManager.shared.clearBadge()
    }
    
    // - Internal Methods
    
    func handleNotificationTap(_ notification: PushNotification) {
        #if DEBUG
        print("[NotificationHandler] 通知点击: userInfo keys=\(notification.userInfo.keys)")
        #endif
        PushPayloadRouter.route(userInfo: notification.userInfo)
    }
    
    private func handleNotificationReceived(_ notification: PushNotification) {
        #if DEBUG
        print("[NotificationHandler] 收到通知: type=\(notification.type)")
        #endif
        
        // 前台收到通知时的处理
        // 可以显示应用内通知横幅等
        pendingNotification = notification
        
        // 3秒后清除
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            if self?.pendingNotification?.messageId == notification.messageId {
                self?.pendingNotification = nil
            }
        }
    }
    
}

// - Notification Navigation Modifier

/// 用于在应用根视图添加通知导航
struct NotificationNavigationModifier: ViewModifier {
    @ObservedObject private var handler = NotificationHandler.shared
    
    func body(content: Content) -> some View {
        content
            // 应用内通知横幅
            .overlay(alignment: .top) {
                if let notification = handler.pendingNotification {
                    InAppNotificationBanner(notification: notification) {
                        handler.handleNotificationTap(notification)
                        handler.pendingNotification = nil
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .animation(.spring(), value: handler.pendingNotification != nil)
                }
            }
    }
}

extension View {
    /// 添加通知导航支持
    func withNotificationNavigation() -> some View {
        modifier(NotificationNavigationModifier())
    }
}

// - In-App Notification Banner

/// 应用内通知横幅
struct InAppNotificationBanner: View {
    let notification: PushNotification
    let onTap: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            // 图标
            Image(systemName: getIcon())
                .font(.system(size: 24))
                .foregroundColor(.white)
                .frame(width: 40, height: 40)
                .background(getIconColor())
                .cornerRadius(8)
            
            // 内容
            VStack(alignment: .leading, spacing: 4) {
                Text(notification.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                Text(notification.body)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            
            Spacer()
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.15), radius: 10, x: 0, y: 4)
        )
        .padding(.horizontal, 16)
        .padding(.top, 50) // 避开状态栏


        .onTapGesture(perform: onTap)
    }
    
    private func getIcon() -> String {
        switch notification.type {
        case .message:
            return "message.fill"
        case .friendRequest:
            return "person.badge.plus"
        case .groupInvite:
            return "person.3.fill"
        case .call:
            return "phone.fill"
        case .system:
            return "bell.fill"
        case .unknown:
            return "bell.fill"
        }
    }
    
    private func getIconColor() -> Color {
        switch notification.type {
        case .message:
            return .blue
        case .friendRequest:
            return .green
        case .groupInvite:
            return .orange
        case .call:
            return .green
        case .system:
            return .gray
        case .unknown:
            return .gray
        }
    }
}


#if DEBUG
struct InAppNotificationBanner_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            Color.gray.opacity(0.3).ignoresSafeArea()
            
            InAppNotificationBanner(
                notification: PushNotification(
                    title: "张三",
                    body: "你好，在吗？",
                    type: .message,
                    chatId: "private_1",
                    senderId: 1,
                    messageId: 100,
                    userInfo: [:]
                ),
                onTap: {}
            )
        }
    }
}
#endif
