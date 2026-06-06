// Core/Common/TipI18nFormatter.swift
// 解析 {"key":"tip.*|merge.title.*","params":[...]}，再 sanitizeSystemTip

import Foundation

enum TipI18nFormatter {

    /// - raw: 原始 content 或 title 字符串
    /// - currentUserId: 当前用户 id；`#{昵称:id}` 与之一致时替换为 `i18n_parse_tip_you`
    static func format(_ raw: String, currentUserId: Int64) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("{"),
              let data = trimmed.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let key = obj["key"] as? String,
              !key.isEmpty,
              let locKey = mapKeyToLocalizedKey(key)
        else {
            return BIMMessageTypeHelper.sanitizeSystemTip(raw)
        }

        let params = obj["params"] as? [Any] ?? []
        let args: [String] = params.map { argString($0) }
        let formatted: String
        if args.isEmpty {
            formatted = L(locKey)
        } else {
            let format = L(locKey)
            formatted = String(format: format, locale: nil, arguments: args.map { $0 as CVarArg })
        }
        let withYou = applyUserPlaceholders(formatted, currentUserId: currentUserId)
        return BIMMessageTypeHelper.sanitizeSystemTip(withYou)
    }

    private static func argString(_ any: Any) -> String {
        switch any {
        case let s as String:
            return s
        case let n as NSNumber:
            return n.stringValue
        case is NSNull:
            return ""
        default:
            return String(describing: any)
        }
    }

    private static func applyUserPlaceholders(_ text: String, currentUserId: Int64) -> String {
        guard currentUserId != 0 else { return text }
        let pattern = "#\\{([^:#]+):\(currentUserId)\\}"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { return text }
        let you = L("i18n_parse_tip_you")
        let range = NSRange(location: 0, length: (text as NSString).length)
        return regex.stringByReplacingMatches(in: text, options: [], range: range, withTemplate: you)
    }

    private static func mapKeyToLocalizedKey(_ key: String) -> String? {
        switch key {
        case "tip.group.disband": return "i18n_tip_group_disband"
        case "tip.group.quit": return "i18n_tip_group_quit"
        case "tip.group.remove": return "i18n_tip_group_remove"
        case "tip.group.invite": return "i18n_tip_group_invite"
        case "tip.group.joinByCard": return "i18n_tip_group_join_by_card"
        case "tip.group.joinByQr": return "i18n_tip_group_join_by_qr"
        case "tip.group.topMessage": return "i18n_tip_group_top_message"
        case "tip.group.mutedAll": return "i18n_tip_group_muted_all"
        case "tip.group.unmutedAll": return "i18n_tip_group_unmuted_all"
        case "tip.group.memberMuted": return "i18n_tip_group_member_muted"
        case "tip.group.memberUnmuted": return "i18n_tip_group_member_unmuted"
        case "tip.group.addManager": return "i18n_tip_group_add_manager"
        case "tip.group.removeManager": return "i18n_tip_group_remove_manager"
        case "tip.group.rtcStart": return "i18n_tip_group_rtc_start"
        case "tip.group.rtcEnd": return "i18n_tip_group_rtc_end"
        case "tip.group.banned": return "i18n_tip_group_banned"
        case "tip.group.unbanned": return "i18n_tip_group_unbanned"
        case "tip.group.userBanned": return "i18n_tip_group_user_banned"
        case "tip.friend.becameFriend": return "i18n_tip_friend_became_friend"
        case "tip.friend.relationRemoved": return "i18n_tip_friend_relation_removed"
        case "tip.recall.quote": return "i18n_tip_recall_quote"
        case "tip.recall.self": return "i18n_tip_recall_self"
        case "tip.recall.byOther": return "i18n_tip_recall_by_other"
        case "tip.recall.privateSelf": return "i18n_tip_recall_private_self"
        case "tip.recall.privateOther": return "i18n_tip_recall_private_other"
        case "merge.title.chatHistory": return "i18n_merge_title_chat_history"
        case "merge.title.groupChatHistory": return "i18n_merge_title_group_chat_history"
        case "merge.title.privateChatHistory": return "i18n_merge_title_private_chat_history"
        case "act.rtc.notConnected": return "i18n_act_rtc_not_connected"
        case "act.rtc.rejected": return "i18n_act_rtc_rejected"
        case "act.rtc.cancelled": return "i18n_act_rtc_cancelled"
        case "act.rtc.duration": return "i18n_act_rtc_duration"
        default:
            return nil
        }
    }
}
