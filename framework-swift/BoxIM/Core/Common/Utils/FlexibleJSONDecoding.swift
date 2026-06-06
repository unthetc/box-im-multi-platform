// Core/Common/Utils/FlexibleJSONDecoding.swift
// 服务端布尔字段可能是 Bool / 0|1 / "true"|"false"

import Foundation

extension KeyedDecodingContainer {
    func decodeBoolFlexible(forKey key: Key) -> Bool? {
        if let value = try? decode(Bool.self, forKey: key) { return value }
        if let value = try? decode(Int.self, forKey: key) { return value != 0 }
        if let value = try? decode(String.self, forKey: key) {
            switch value.lowercased() {
            case "1", "true": return true
            case "0", "false": return false
            default: return nil
            }
        }
        return nil
    }
}
