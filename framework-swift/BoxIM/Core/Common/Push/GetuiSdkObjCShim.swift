// Core/Common/Push/GetuiSdkObjCShim.swift
// GTSDK 为 ObjC 接口，Swift 侧部分符号未正确映射时使用 runtime 调用

import Foundation
import ObjectiveC
import UIKit
import UserNotifications

enum GetuiSdkObjCShim {
    private static let geTuiSdkClassName = "GeTuiSdk"
    private static let startLock = NSLock()
    private static var didStartSdk = false

    private static func geTuiSdkClass() -> NSObject.Type? {
        NSClassFromString(geTuiSdkClassName) as? NSObject.Type
    }

    static func startSdkIfConfigured(
        delegate: AnyObject,
        launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) {
        guard GetuiCredentials.isConfigured else {
            NSLog("[BoxIM][Getui] startSdk skipped: Info.plist GETUI_APP_ID / KEY / SECRET 不完整或为空")
            return
        }
        startLock.lock()
        defer { startLock.unlock() }
        guard !didStartSdk else {
            NSLog("[BoxIM][Getui] startSdk skipped: SDK already started this process")
            return
        }
        guard let cls = geTuiSdkClass() else {
            NSLog("[BoxIM][Getui] startSdk skipped: GeTuiSdk class not found (GTSDK linked?)")
            return
        }
        let sel = NSSelectorFromString("startSdkWithAppId:appKey:appSecret:delegate:launchingOptions:")
        guard cls.responds(to: sel) else {
            NSLog("[BoxIM][Getui] startSdk skipped: selector startSdkWithAppId:... not found")
            return
        }
        guard let method = class_getClassMethod(cls, sel) else {
            NSLog("[BoxIM][Getui] startSdk skipped: class_getClassMethod failed")
            return
        }
        didStartSdk = true
        typealias StartFn = @convention(c) (AnyClass, Selector, NSString, NSString, NSString, AnyObject?, NSDictionary?) -> Void
        let fn = unsafeBitCast(method_getImplementation(method), to: StartFn.self)
        NSLog("[BoxIM][Getui] calling GeTuiSdk startSdk (appId prefix=%@)", String(GetuiCredentials.appId.prefix(6)) as NSString)
        fn(
            cls,
            sel,
            GetuiCredentials.appId as NSString,
            GetuiCredentials.appKey as NSString,
            GetuiCredentials.appSecret as NSString,
            delegate,
            launchOptions as NSDictionary?
        )
    }

    static func registerRemoteNotificationIfConfigured() {
        guard GetuiCredentials.isConfigured else { return }
        guard let cls = geTuiSdkClass() else { return }
        let sel = NSSelectorFromString("registerRemoteNotification:")
        guard cls.responds(to: sel) else { return }
        guard let method = class_getClassMethod(cls, sel) else { return }
        let types = UNAuthorizationOptions([.alert, .badge, .sound])
        typealias RegFn = @convention(c) (AnyClass, Selector, UInt) -> Void
        let fn = unsafeBitCast(method_getImplementation(method), to: RegFn.self)
        fn(cls, sel, types.rawValue)
    }
}
