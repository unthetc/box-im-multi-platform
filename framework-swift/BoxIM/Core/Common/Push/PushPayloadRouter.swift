// Core/Common/Push/PushPayloadRouter.swift

import Foundation

extension Notification.Name {
    /// userId, requestId
    static let boximPushOpenFriendProfile = Notification.Name("BoxIM.push.openFriendProfile")
    /// messageId, title
    static let boximPushOpenSystemContent = Notification.Name("BoxIM.push.openSystemContent")
}

enum PushPayloadRouter {

    static func route(userInfo: [AnyHashable: Any]) {
        Task { await routeAsync(userInfo: userInfo) }
    }

    static func routeAsync(userInfo: [AnyHashable: Any]) async {
        guard TokenManager.shared.isLoggedIn else { return }
        guard let body = extractJSONObject(from: userInfo) else { return }
        guard let typeInt = readInt(from: body, key: "type"),
              let mt = MessageType(rawValue: typeInt) else { return }

        switch mt {
        case .rtcGroupSetup, .rtcSetupVoice, .rtcSetupVideo:
            await MainActor.run {
                ToastManager.shared.show(BoxImStrings.localized("push_tap_call_inactive"))
            }

        case .friendReqApply:
            guard let content = body["content"] as? String,
                  let d = content.data(using: .utf8),
                  let inner = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return }
            let sendId = readInt64(from: inner, key: "sendId") ?? 0
            let requestId = readInt64(from: inner, key: "id") ?? 0
            guard sendId > 0 else { return }
            await MainActor.run {
                var userInfo: [AnyHashable: Any] = ["userId": sendId]
                if requestId > 0 { userInfo["requestId"] = requestId }
                NotificationCenter.default.post(name: .boximPushOpenFriendProfile, object: nil, userInfo: userInfo)
            }

        case .systemMessage:
            let id = readInt64(from: body, key: "id") ?? 0
            let title = (body["title"] as? String) ?? ""
            guard id > 0 else { return }
            await MainActor.run {
                NotificationCenter.default.post(
                    name: .boximPushOpenSystemContent,
                    object: nil,
                    userInfo: ["messageId": id, "title": title.isEmpty ? " " : title]
                )
            }

        default:
            break
        }
    }


    private static func extractJSONObject(from userInfo: [AnyHashable: Any]) -> [String: Any]? {
        if let s = userInfo["payload"] as? String,
           let d = s.data(using: .utf8),
           let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] {
            return o
        }
        var flat: [String: Any] = [:]
        for (k, v) in userInfo {
            guard let ks = k as? String, ks != "aps" else { continue }
            flat[ks] = v
        }
        if flat["type"] != nil { return flat }
        return nil
    }

    private static func readInt(from dict: [String: Any], key: String) -> Int? {
        if let v = dict[key] as? Int { return v }
        if let v = dict[key] as? NSNumber { return v.intValue }
        if let s = dict[key] as? String { return Int(s) }
        return nil
    }

    private static func readInt64(from dict: [String: Any], key: String) -> Int64? {
        if let v = dict[key] as? Int64 { return v }
        if let v = dict[key] as? Int { return Int64(v) }
        if let v = dict[key] as? NSNumber { return v.int64Value }
        if let s = dict[key] as? String { return Int64(s) }
        return nil
    }

}
