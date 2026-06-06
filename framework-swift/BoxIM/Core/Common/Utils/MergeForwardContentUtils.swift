// Core/Common/Utils/MergeForwardContentUtils.swift

import Foundation

struct MergeForwardInnerItem {
    let sendNickName: String
    let type: Int
    let content: String
}

struct MergeForwardPayload {
    let title: String?
    let messages: [MergeForwardInnerItem]
}

enum MergeForwardContentUtils {

    /// content 是否为合并转发 JSON
    static func isMergeForwardPayload(_ content: String) -> Bool {
        guard let obj = parseJSONObject(content) else { return false }
        return obj["messages"] is [Any]
    }

    /// 类型缺失或错误时，根据 content 纠正为 MERGE_FORWARD
    static func effectiveMessageType(type: Int, content: String) -> Int {
        if type == MessageType.mergeForward.rawValue {
            return type
        }
        if isMergeForwardPayload(content) {
            return MessageType.mergeForward.rawValue
        }
        return type
    }

    static func parsePayload(_ content: String) -> MergeForwardPayload? {
        guard let obj = parseJSONObject(content) else { return nil }
        let title = (obj["title"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let messagesAny = obj["messages"] as? [Any] ?? []
        let messages: [MergeForwardInnerItem] = messagesAny.compactMap { item in
            guard let dict = item as? [String: Any] else { return nil }
            let innerType = parseInt(dict["type"]) ?? MessageType.text.rawValue
            return MergeForwardInnerItem(
                sendNickName: dict["sendNickName"] as? String ?? "",
                type: innerType,
                content: dict["content"] as? String ?? ""
            )
        }
        return MergeForwardPayload(title: title, messages: messages)
    }

    static func previewText(type: Int, content: String) -> String {
        if type == MessageType.text.rawValue {
            return EmojiUtils.transform(MessagePreviewUtils.parseTextContent(content))
        }
        if type == MessageType.mergeForward.rawValue || isMergeForwardPayload(content) {
            if let payload = parsePayload(content) {
                return L("msg_type_merge_forward", payload.messages.count)
            }
            return L("msg_type_merge_forward", 0)
        }
        let previewMessage = MessageEntity()
        previewMessage.type = type
        previewMessage.content = content
        return MessagePreviewUtils.getMessagePreview(previewMessage)
    }

    private static func parseJSONObject(_ content: String) -> [String: Any]? {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2, trimmed.hasPrefix("{"),
              let data = trimmed.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        return obj
    }

    static func parseInt(_ any: Any?) -> Int? {
        if let v = any as? Int { return v }
        if let v = any as? Int64 { return Int(v) }
        if let v = any as? Double { return Int(v) }
        if let v = any as? NSNumber { return v.intValue }
        if let v = any as? String { return Int(v) }
        return nil
    }
}
