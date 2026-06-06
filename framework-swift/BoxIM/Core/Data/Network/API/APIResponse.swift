// Core/Data/Network/API/APIResponse.swift

import Foundation

struct APIResponse<T: Decodable>: Decodable {
    let code: Int
    let message: String
    let data: T?
    
    var isSuccess: Bool {
        return code == 200
    }
}

// - Empty Response

/// 空响应
struct EmptyResponse: Codable {}

// - API Error
enum APIError: LocalizedError {
    case invalidResponse
    case serverError(String)
    case noData
    case unauthorized
    case tokenRefreshFailed
    
    var errorDescription: String? {
        switch self {
        case .invalidResponse: return "无效响应"
        case .serverError(let msg): return msg
        case .noData: return "无数据"
        case .unauthorized: return "未授权"
        case .tokenRefreshFailed: return "Token 刷新失败"
        }
    }
}
