// Core/Common/Push/GetuiCredentials.swift

import Foundation

enum GetuiCredentials {
    private static func trim(_ value: String?) -> String {
        (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// `GETUI_APP_ID` / `GETUI_APP_KEY` / `GETUI_APP_SECRET`
    static var isConfigured: Bool {
        !trim(Bundle.main.object(forInfoDictionaryKey: "GETUI_APP_ID") as? String).isEmpty
            && !trim(Bundle.main.object(forInfoDictionaryKey: "GETUI_APP_KEY") as? String).isEmpty
            && !trim(Bundle.main.object(forInfoDictionaryKey: "GETUI_APP_SECRET") as? String).isEmpty
    }

    static var appId: String { trim(Bundle.main.object(forInfoDictionaryKey: "GETUI_APP_ID") as? String) }
    static var appKey: String { trim(Bundle.main.object(forInfoDictionaryKey: "GETUI_APP_KEY") as? String) }
    static var appSecret: String { trim(Bundle.main.object(forInfoDictionaryKey: "GETUI_APP_SECRET") as? String) }
}
