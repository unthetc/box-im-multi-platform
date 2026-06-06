// Core/Data/WebSocket/WebSocketCommand.swift

import Foundation

/// WebSocket 命令枚举
/// 支持数字和字符串两种格式解码
enum WebSocketCommand: Int, Codable {
    case login = 0 // 登录


    case heartbeat = 1 // 心跳


    case forceLogout = 2 // 异地登录，强制下线


    case privateMessage = 3 // 私聊消息


    case groupMessage = 4 // 群聊消息


    case systemMessage = 5 // 系统消息


    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        // 首先尝试解码为整数
        if let intValue = try? container.decode(Int.self) {
            if let cmd = WebSocketCommand(rawValue: intValue) {
                self = cmd
                return
            }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unknown cmd value: \(intValue)")
        }
        
        // 如果失败，尝试解码为字符串
        if let stringValue = try? container.decode(String.self),
           let intValue = Int(stringValue),
           let cmd = WebSocketCommand(rawValue: intValue) {
            self = cmd
            return
        }
        
        throw DecodingError.dataCorruptedError(in: container, debugDescription: "Cannot decode WebSocketCommand")
    }
}
