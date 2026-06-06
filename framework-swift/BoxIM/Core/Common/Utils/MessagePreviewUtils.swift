// Core/Common/Utils/MessagePreviewUtils.swift

import Foundation

/// 消息预览工具类
final class MessagePreviewUtils {
    /// 获取消息预览文本
    static func getMessagePreview(_ message: MessageEntity) -> String {
        switch MessageType(rawValue: message.type) {
        case .text:
            // 解析文本内容
            return EmojiUtils.transform(message.content)
        case .location:
            if let info = LocationMessageUtils.parseLocationInfo(fromTextContent: message.content) {
                return "\(L("msg_type_location")) \(LocationMessageUtils.displayLabel(from: info))"
            }
            return L("msg_type_location")
        case .image:
            return L("msg_type_image")
        case .audio:
            return L("msg_type_voice")
        case .video:
            return L("msg_type_video")
        case .file:
            // 解析文件名
            if let data = message.content.data(using: .utf8),
               let fileContent = try? JSONDecoder().decode(FileJsonContent.self, from: data) {
                return "\(L("msg_type_file")) \(fileContent.name ?? L("msg_file"))"
            }
            return L("msg_type_file")
        case .sticker:
            return L("msg_type_sticker")
        case .mergeForward:
            var count = 0
            if let data = message.content.data(using: .utf8),
               let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let arr = obj["messages"] as? [Any] {
                count = arr.count
            }
            return L("msg_type_merge_forward", count)
        case .userCard:
            return L("msg_type_user_card")
        case .groupCard:
            return L("msg_type_group_card")
        case .actRtVoice:
            return L("msg_type_voice_call")
        case .actRtVideo:
            return L("msg_type_video_call")
        default:
            if MergeForwardContentUtils.isMergeForwardPayload(message.content) {
                let count = MergeForwardContentUtils.parsePayload(message.content)?.messages.count ?? 0
                return L("msg_type_merge_forward", count)
            }
            return message.content
        }
    }
    
    /// 解析文本消息内容
    static func parseTextContent(_ content: String) -> String {
        // 去除表情码，返回纯文本
        return EmojiUtils.transform(content)
    }
}
