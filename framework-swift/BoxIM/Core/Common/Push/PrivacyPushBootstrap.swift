// Core/Common/Push/PrivacyPushBootstrap.swift

import Foundation
import UIKit

enum PrivacyPushBootstrap {
    private static let privacyKey = "has_read_privacy"
    private static let sessionLock = NSLock()
    private static var didRunPushSetupThisSession = false

    /// 用户勾选协议后调用：写入标记并初始化推送
    static func userDidAcceptPrivacyPolicy(launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) {
        UserDefaults.standard.set(true, forKey: privacyKey)
        NSLog("[BoxIM][Getui] userDidAcceptPrivacyPolicy → run push setup")
        runPushSetupIfNeeded(launchOptions: launchOptions)
    }

    /// 冷启动：已
    static func runIfAlreadyAccepted(launchOptions: [UIApplication.LaunchOptionsKey: Any]?) {
        guard UserDefaults.standard.bool(forKey: privacyKey) else {
            NSLog("[BoxIM][Getui] PrivacyPushBootstrap.runIfAlreadyAccepted skipped: has_read_privacy=false")
            return
        }
        runPushSetupIfNeeded(launchOptions: launchOptions)
    }

    private static func runPushSetupIfNeeded(launchOptions: [UIApplication.LaunchOptionsKey: Any]?) {
        sessionLock.lock()
        defer { sessionLock.unlock() }
        guard !didRunPushSetupThisSession else {
            NSLog("[BoxIM][Getui] runPushSetupIfNeeded skipped: already ran this session")
            return
        }
        didRunPushSetupThisSession = true
        NSLog("[BoxIM][Getui] runPushSetupIfNeeded: starting Getui + notification authorization")

        GetuiSdkObjCShim.startSdkIfConfigured(
            delegate: GetuiSdkDelegateHandler.shared,
            launchOptions: launchOptions
        )

        DispatchQueue.main.async {
            PushNotificationManager.shared.requestAuthorization { _, _ in }
        }
    }
}
