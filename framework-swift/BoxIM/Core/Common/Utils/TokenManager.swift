// Core/Common/Utils/TokenManager.swift
// 方案 A：登录态与记住密码使用 UserDefaults 存储，卸载 App 后随沙盒一并清除，重装需重新登录

import Foundation

final class TokenManager {
    static let shared = TokenManager()

    private let accessTokenKey = "com.guairongyi.zs.accessToken"
    private let refreshTokenKey = "com.guairongyi.zs.refreshToken"
    private let userIdKey = "com.guairongyi.zs.userId"
    private let accessTokenExpireKey = "com.guairongyi.zs.accessTokenExpire" // 过期时间戳


    private let headImageKey = "com.guairongyi.zs.headImage"
    private let nickNameKey = "com.guairongyi.zs.nickName"

    private let storedUserNameKey = "com.guairongyi.zs.storedUserName"
    private let storedPasswordKey = "com.guairongyi.zs.storedPassword"
    private let rememberPasswordKey = "com.guairongyi.zs.rememberPassword"

    private var defaults: UserDefaults { UserDefaults.standard }

    private init() {}

    // - 记住密码功能

    func saveCredentials(userName: String, password: String) {
        defaults.set(userName, forKey: storedUserNameKey)
        defaults.set(password, forKey: storedPasswordKey)
        defaults.set(true, forKey: rememberPasswordKey)
    }

    func getStoredCredentials() -> (userName: String, password: String, rememberPassword: Bool)? {
        guard let userName = defaults.string(forKey: storedUserNameKey),
              let password = defaults.string(forKey: storedPasswordKey) else {
            return nil
        }
        let rememberPassword = defaults.bool(forKey: rememberPasswordKey)
        return (userName, password, rememberPassword)
    }

    func clearCredentials() {
        defaults.removeObject(forKey: storedUserNameKey)
        defaults.removeObject(forKey: storedPasswordKey)
        defaults.removeObject(forKey: rememberPasswordKey)
    }

    var isRememberPassword: Bool {
        defaults.bool(forKey: rememberPasswordKey)
    }

    // - Access Token

    var accessToken: String? {
        get { defaults.string(forKey: accessTokenKey) }
        set {
            if let token = newValue {
                defaults.set(token, forKey: accessTokenKey)
            } else {
                defaults.removeObject(forKey: accessTokenKey)
            }
        }
    }

    // - Refresh Token

    var refreshToken: String? {
        get { defaults.string(forKey: refreshTokenKey) }
        set {
            if let token = newValue {
                defaults.set(token, forKey: refreshTokenKey)
            } else {
                defaults.removeObject(forKey: refreshTokenKey)
            }
        }
    }

    // - User ID

    var userId: Int64? {
        get {
            guard let value = defaults.string(forKey: userIdKey),
                  let id = Int64(value) else { return nil }
            return id
        }
        set {
            if let id = newValue {
                defaults.set("\(id)", forKey: userIdKey)
            } else {
                defaults.removeObject(forKey: userIdKey)
            }
        }
    }

    // - Head Image

    var headImage: String? {
        get { defaults.string(forKey: headImageKey) }
        set {
            if let value = newValue {
                defaults.set(value, forKey: headImageKey)
            } else {
                defaults.removeObject(forKey: headImageKey)
            }
        }
    }

    // - Nick Name

    var nickName: String? {
        get { defaults.string(forKey: nickNameKey) }
        set {
            if let value = newValue {
                defaults.set(value, forKey: nickNameKey)
            } else {
                defaults.removeObject(forKey: nickNameKey)
            }
        }
    }

    // - Save Tokens

    func saveTokens(_ loginResponse: LoginResponse) {
        accessToken = loginResponse.accessToken
        refreshToken = loginResponse.refreshToken
        if let parsedUserId = parseUserIdFromToken(loginResponse.accessToken) {
            userId = parsedUserId
        }
        let expireTime = Int64(Date().timeIntervalSince1970 * 1000) + loginResponse.accessTokenExpiresIn * 1000
        defaults.set("\(expireTime)", forKey: accessTokenExpireKey)
    }

    func saveTokens(accessToken: String, refreshToken: String, userId: Int64) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.userId = userId
    }

    func saveTokens(accessToken: String, refreshToken: String, accessTokenExpiresIn: Int64, userId: Int64) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.userId = userId
        let expireTime = Int64(Date().timeIntervalSince1970 * 1000) + accessTokenExpiresIn * 1000
        defaults.set("\(expireTime)", forKey: accessTokenExpireKey)
    }

    // - Parse JWT

    private func parseUserIdFromToken(_ token: String) -> Int64? {
        let parts = token.split(separator: ".")
        guard parts.count >= 2 else { return nil }

        var base64 = String(parts[1])
        let remainder = base64.count % 4
        if remainder > 0 {
            base64 += String(repeating: "=", count: 4 - remainder)
        }

        guard let data = Data(base64Encoded: base64),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        if let audString = json["aud"] as? String, let id = Int64(audString) {
            return id
        }

        if let infoString = json["info"] as? String,
           let infoData = infoString.data(using: .utf8),
           let info = try? JSONSerialization.jsonObject(with: infoData) as? [String: Any],
           let id = info["userId"] as? Int64 {
            return id
        }

        if let infoString = json["info"] as? String,
           let infoData = infoString.data(using: .utf8),
           let info = try? JSONSerialization.jsonObject(with: infoData) as? [String: Any],
           let id = info["userId"] as? Int {
            return Int64(id)
        }

        return nil
    }

    // - Check Login

    var isLoggedIn: Bool {
        accessToken != nil && refreshToken != nil
    }

    // - Check Token Expired

    var isTokenExpired: Bool {
        guard let expireTimeString = defaults.string(forKey: accessTokenExpireKey),
              let expireTime = Int64(expireTimeString) else {
            return false
        }
        let currentTime = Int64(Date().timeIntervalSince1970 * 1000)
        return currentTime > expireTime
    }

    // - Clear Tokens

    func clearTokens() {
        accessToken = nil
        refreshToken = nil
        userId = nil
        headImage = nil
        nickName = nil
        defaults.removeObject(forKey: accessTokenExpireKey)
    }

    // - 消息 ID 持久化

    func saveMaxPrivateMessageId(userId: Int64, maxId: Int64) {
        guard userId != 0 && maxId > 0 else { return }
        let currentMax = getMaxPrivateMessageId(userId: userId)
        if maxId > currentMax {
            defaults.set(maxId, forKey: "max_private_msg_id_\(userId)")
        }
    }

    func getMaxPrivateMessageId(userId: Int64) -> Int64 {
        guard userId != 0 else { return 0 }
        return Int64(defaults.integer(forKey: "max_private_msg_id_\(userId)"))
    }

    func saveMaxGroupMessageId(userId: Int64, maxId: Int64) {
        guard userId != 0 && maxId > 0 else { return }
        let currentMax = getMaxGroupMessageId(userId: userId)
        if maxId > currentMax {
            defaults.set(maxId, forKey: "max_group_msg_id_\(userId)")
        }
    }

    func getMaxGroupMessageId(userId: Int64) -> Int64 {
        guard userId != 0 else { return 0 }
        return Int64(defaults.integer(forKey: "max_group_msg_id_\(userId)"))
    }

    func clearMaxMessageIds(userId: Int64) {
        guard userId != 0 else { return }
        defaults.removeObject(forKey: "max_private_msg_id_\(userId)")
        defaults.removeObject(forKey: "max_group_msg_id_\(userId)")
    }
}
