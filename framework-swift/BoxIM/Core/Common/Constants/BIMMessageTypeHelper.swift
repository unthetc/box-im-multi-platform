// Core/Common/Constants/BIMMessageTypeHelper.swift

import Foundation

final class BIMMessageTypeHelper {
    
    /// 文本消息 content 可能为 JSON：`{"text":"..."}` 或 `{"content":"..."}`
    /// - Parameter content: 原始 content 字符串
    /// - Returns: 展示用文案；解析失败时返回原文或空字符串
    static func displayText(fromTextContent content: String) -> String {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2, trimmed.hasPrefix("{") else {
            return content
        }
        
        guard let data = trimmed.data(using: .utf8) else {
            return content
        }
        
        let jsonObject = try? JSONSerialization.jsonObject(with: data, options: [])
        guard let dict = jsonObject as? [String: Any] else {
            return content
        }
        
        if let text = dict["text"] as? String, !text.isEmpty {
            return text
        }
        if let cnt = dict["content"] as? String {
            return cnt
        }
        return content
    }
    
    /// 清洗系统提示文案
    /// - 去掉 "IM:" / "IM：" 前缀
    /// - 将 "#{bk002:1240}" / "#bk002:1250}" 这类占位符替换为 "bk002"
    /// - 合并多余空格并两端 trim
    static func sanitizeSystemTip(_ content: String) -> String {
        if content.isEmpty {
            return ""
        }
        
        var text = content.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if text.hasPrefix("IM:") {
            let index = text.index(text.startIndex, offsetBy: 3)
            text = String(text[index...]).trimmingCharacters(in: .whitespacesAndNewlines)
        } else if text.hasPrefix("IM：") {
            let index = text.index(text.startIndex, offsetBy: 3)
            text = String(text[index...]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        
        let pattern = "#\\{?([^}:#]+):[^}#]*\\}"
        if let regex = try? NSRegularExpression(pattern: pattern, options: []) {
            let range = NSRange(location: 0, length: (text as NSString).length)
            text = regex.stringByReplacingMatches(in: text, options: [], range: range, withTemplate: "$1")
        }
        
        // 合并多余空格
        while text.contains("  ") {
            text = text.replacingOccurrences(of: "  ", with: " ")
        }
        
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

