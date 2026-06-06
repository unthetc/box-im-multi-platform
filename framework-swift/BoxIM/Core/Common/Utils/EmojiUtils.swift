// Core/Common/Utils/EmojiUtils.swift

import Foundation

/// 表情工具类
final class EmojiUtils {
    /// 表情码列表
    /// 格式：["憨笑", "微笑", ...]
    static let emojiList: [String] = [
        "憨笑", "媚眼", "开心", "坏笑", "可怜", "爱心", "笑哭", "拍手", "惊喜", "打气",
        "大哭", "流泪", "饥饿", "难受", "健身", "示爱", "色色", "眨眼", "暴怒", "惊恐",
        "思考", "头晕", "大吐", "酷笑", "翻滚", "享受", "鼻涕", "快乐", "雀跃", "微笑",
        "贪婪", "红心", "粉心", "星星", "大火", "眼睛", "音符", "叹号", "问号", "绿叶",
        "燃烧", "喇叭", "警告", "信封", "房子", "礼物", "点赞", "举手", "喝彩", "点头",
        "摇头", "偷瞄", "庆祝", "疾跑", "打滚", "惊吓", "起跳"
    ]
    
    /// 表情码到 Unicode 的映射
    private static let emojiMap: [String: String] = [
        "憨笑": "😁", "媚眼": "😘", "开心": "😄", "坏笑": "😏", "可怜": "🥺",
        "爱心": "❤️", "笑哭": "😂", "拍手": "👏", "惊喜": "😲", "打气": "💪",
        "大哭": "😭", "流泪": "😢", "饥饿": "😋", "难受": "😣", "健身": "🏃",
        "示爱": "😍", "色色": "😜", "眨眼": "😉", "暴怒": "😡", "惊恐": "😱",
        "思考": "🤔", "头晕": "😵", "大吐": "🤮", "酷笑": "😎", "翻滚": "🤣",
        "享受": "😌", "鼻涕": "😤", "快乐": "😊", "雀跃": "🤩", "微笑": "🙂",
        "贪婪": "🤑", "红心": "❤️", "粉心": "💕", "星星": "⭐", "大火": "🔥",
        "眼睛": "👀", "音符": "🎵", "叹号": "❗", "问号": "❓", "绿叶": "🍀",
        "燃烧": "🔥", "喇叭": "📢", "警告": "", "信封": "✉️", "房子": "🏠",
        "礼物": "🎁", "点赞": "👍", "举手": "🙋", "喝彩": "🎉", "点头": "😊",
        "摇头": "🙅", "偷瞄": "👀", "庆祝": "🎊", "疾跑": "🏃", "打滚": "🤣",
        "惊吓": "😨", "起跳": "🦘"
    ]
    
    /// 将表情码转换为 Unicode 表情
    static func toUnicode(_ code: String) -> String {
        return emojiMap[code] ?? code
    }
    
    /// 将表情码格式转换为 Unicode 表情
    static func transform(_ text: String) -> String {
        // 使用 NSMutableString 进行替换
        let mutableString = NSMutableString(string: text)
        // 匹配 #xxx; 格式的表情码
        let pattern = "#([^;]+);"
        if let regex = try? NSRegularExpression(pattern: pattern, options: []) {
            let matches = regex.matches(in: text, options: [], range: NSRange(location: 0, length: text.utf16.count))
            
            // 从后往前替换，避免索引偏移问题
            for match in matches.reversed() {
                let codeRange = match.range(at: 1)
                if codeRange.location != NSNotFound,
                   let range = Range(codeRange, in: text) {
                    let code = String(text[range])
                    if let unicode = emojiMap[code] {
                        let fullRange = match.range
                        mutableString.replaceCharacters(in: fullRange, with: unicode)
                    }
                }
            }
        }
        return mutableString as String
    }
    
    /// 检查文本是否包含表情码
    static func containsEmoji(_ text: String) -> Bool {
        return text.contains("#") && text.contains(";")
    }
    
    /// 表情码正则表达式
    static var emojiPattern: NSRegularExpression? {
        return try? NSRegularExpression(pattern: "#([^;]+);", options: [])
    }
    
    /// Unicode 到表情码的反向映射
    private static let reverseEmojiMap: [String: String] = {
        var map: [String: String] = [:]
        for (code, unicode) in emojiMap {
            map[unicode] = code
        }
        return map
    }()
    
    /// 将 Unicode 表情转换回表情码格式
    /// 用于发送消息时保持与服务器的兼容性
    static func reverseTransform(_ text: String) -> String {
        var result = text
        for (unicode, code) in reverseEmojiMap {
            result = result.replacingOccurrences(of: unicode, with: "#\(code);")
        }
        return result
    }
}
