// Feature/Auth/Data/Model/AuthModels.swift

import Foundation

/// 登录请求
struct LoginRequest: Codable {
    let userName: String
    let password: String
    let terminal: Int // 0-Web, 1-App


}

/// 登录响应
/// API 返回格式：accessToken, accessTokenExpiresIn, refreshToken, refreshTokenExpiresIn
struct LoginResponse: Codable {
    let accessToken: String
    let accessTokenExpiresIn: Int64 // accessToken 过期时间


    let refreshToken: String
    let refreshTokenExpiresIn: Int64 // refreshToken 过期时间


}

/// 注册请求
struct RegisterRequest: Codable {
    let userName: String
    let password: String
    let mode: String? // "username", "phone", "email"


    let phone: String? // 手机号


    let email: String? // 邮箱


    let code: String? // 验证码


    let confirmPassword: String? // 用户名注册时需要


}

/// 用户信息
struct UserInfo: Codable, Equatable {
    let id: Int64
    let userName: String
    let nickName: String?
    let headImage: String?
    let headImageThumb: String?
    let phone: String?
    let email: String?
    let sex: Int? // 0-男 1-女


    let signature: String? // 个性签名


    let deleted: Bool?
    let isBanned: Bool?
    /// 封禁原因
    let reason: String?
    let companyName: String?
    let realName: String?
    let idCard: String?
    let isRealName: Bool? // 是否实名认证


    let authStatus: Int? // 实名认证状态


    let isInBlacklist: Bool? // 是否在黑名单中


    let isFriend: Bool? // 是否是好友


    let manualApprove: Bool? // 加好友是否需要验证


    let audioTip: Bool? // 消息声音提示


    let type: Int? // 用户类型


    let status: Int? // 用户状态


    let online: Bool? // 在线状态


    
    // 显示名称
    var displayName: String {
        return nickName ?? userName
    }
}
