// Core/Common/Push/GetuiSdkDelegateHandler.swift
// 个推 SDK 回调

import Foundation
import UserNotifications
import GTSDK

/// 个推要求授权成功后调用 `[GeTuiSdk registerRemoteNotification:]`，而非直接 `UIApplication.registerForRemoteNotifications`
enum GetuiPushRegistration {
    static func registerRemoteAfterAuthorized() {
        GetuiSdkObjCShim.registerRemoteNotificationIfConfigured()
    }
}

final class GetuiSdkDelegateHandler: NSObject, GeTuiSdkDelegate {
    static let shared = GetuiSdkDelegateHandler()

    func geTuiSdkDidRegisterClient(_ clientId: String) {
        // 使用 NSLog：不依赖 Swift 的 DEBUG 编译条件，Xcode 控制台默认可见
        NSLog("[BoxIM][Getui] geTuiSdkDidRegisterClient cid=%@", clientId as NSString)
        PushCidReporter.shared.onClientIdReceived(clientId)
    }

    func geTuiSdkNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        PushNotificationManager.shared.handleGetuiWillPresent(
            notification: notification,
            completionHandler: completionHandler
        )
    }

    func geTuiSdkDidReceiveNotification(
        _ userInfo: [AnyHashable: Any],
        notificationCenter center: UNUserNotificationCenter?,
        response: UNNotificationResponse?,
        fetchCompletionHandler completionHandler: ((UIBackgroundFetchResult) -> Void)?
    ) {
        PushNotificationManager.shared.handleGetuiDidReceive(
            userInfo: userInfo,
            response: response,
            fetchCompletionHandler: completionHandler
        )
    }
}
