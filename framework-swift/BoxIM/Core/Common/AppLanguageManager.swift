// Core/Common/AppLanguageManager.swift

import Foundation

/// 应用内语言：不跟随系统，由用户手动选择。仅支持 zh-Hans / en。切换后发通知，根视图重建即可生效，无需重启
enum AppLanguageManager {
    private static let key = "app_language"

    /// 语言变更通知，RootView 监听后通过 .id 触发整树重建以刷新文案
    static let didChangeNotification = Notification.Name("AppLanguageDidChange")

    static var currentCode: String {
        UserDefaults.standard.string(forKey: key) ?? "zh-Hans"
    }

    static var currentBundle: Bundle {
        let code = currentCode
        guard let path = Bundle.main.path(forResource: code, ofType: "lproj"),
              let bundle = Bundle(path: path) else {
            return Bundle.main
        }
        return bundle
    }

    static func saveLanguage(_ code: String) {
        UserDefaults.standard.set(code, forKey: key)
    }

    /// 通知根视图刷新，使全应用立即使用新语言
    static func notifyLanguageDidChange() {
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: didChangeNotification, object: nil)
        }
    }
}

/// 应用内文案，跟随「语言」设置，不跟系统。用于替代 NSLocalizedString 以保证切换语言后全文案一致
func L(_ key: String) -> String {
    NSLocalizedString(key, tableName: nil, bundle: AppLanguageManager.currentBundle, value: key, comment: "")
}

func L(_ key: String, _ arguments: CVarArg...) -> String {
    let format = NSLocalizedString(key, tableName: nil, bundle: AppLanguageManager.currentBundle, value: key, comment: "")
    return String(format: format, arguments: arguments)
}
