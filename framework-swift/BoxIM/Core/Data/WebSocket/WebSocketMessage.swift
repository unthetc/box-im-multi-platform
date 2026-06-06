// Core/Data/WebSocket/WebSocketMessage.swift

import Foundation

/// WebSocket 消息模型
struct WebSocketMessage: Codable {
    let cmd: WebSocketCommand
    let data: AnyCodable? // 可以是任意 JSON 对象或字符串


    
    enum CodingKeys: String, CodingKey {
        case cmd
        case data
    }
    
    init(cmd: WebSocketCommand, data: AnyCodable?) {
        self.cmd = cmd
        self.data = data
    }
    
    /// 便捷初始化器：使用字符串 data
    init(cmd: WebSocketCommand, dataString: String?) {
        self.cmd = cmd
        self.data = dataString.map { AnyCodable($0) }
    }
    
    /// 获取 data 的 JSON 字符串表示
    var dataString: String? {
        guard let data = data else { return nil }
        
        // 如果 data 本身就是字符串，直接返回
        if let str = data.value as? String {
            return str
        }
        
        // 否则将对象转为 JSON 字符串
        do {
            let jsonData = try JSONEncoder().encode(data)
            return String(data: jsonData, encoding: .utf8)
        } catch {
            return nil
        }
    }
}

/// 用于编码/解码任意 JSON 值的包装类型
struct AnyCodable: Codable {
    let value: Any
    
    init(_ value: Any) {
        self.value = value
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        if container.decodeNil() {
            self.value = NSNull()
        } else if let bool = try? container.decode(Bool.self) {
            self.value = bool
        } else if let int = try? container.decode(Int.self) {
            self.value = int
        } else if let int64 = try? container.decode(Int64.self) {
            self.value = int64
        } else if let double = try? container.decode(Double.self) {
            self.value = double
        } else if let string = try? container.decode(String.self) {
            self.value = string
        } else if let array = try? container.decode([AnyCodable].self) {
            self.value = array.map { $0.value }
        } else if let dict = try? container.decode([String: AnyCodable].self) {
            self.value = dict.mapValues { $0.value }
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Cannot decode value")
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        
        switch value {
        case is NSNull:
            try container.encodeNil()
        case let bool as Bool:
            try container.encode(bool)
        case let int as Int:
            try container.encode(int)
        case let int64 as Int64:
            try container.encode(int64)
        case let double as Double:
            try container.encode(double)
        case let string as String:
            try container.encode(string)
        case let array as [Any]:
            try container.encode(array.map { AnyCodable($0) })
        case let dict as [String: Any]:
            try container.encode(dict.mapValues { AnyCodable($0) })
        default:
            let context = EncodingError.Context(codingPath: container.codingPath, debugDescription: "Cannot encode value")
            throw EncodingError.invalidValue(value, context)
        }
    }
}
