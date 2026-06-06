// Core/Common/Constants/Config.swift

import Foundation

/// 应用配置
enum Config {
    
    // - 环境切换
    
    #if DEBUG
    private static let environment = Environment.development
    #else
    private static let environment = Environment.production
    #endif
    
    // - API 配置
    
    static var baseURL: URL { environment.baseURL }
    static var wsURL: String { environment.wsURL }
    static var scanURL: String { environment.scanURL }
    
    // - 协议 URL
    
    static let protocolUrl = "https://www.boxim.online/user-agreement.html"


    static let privacyUrl = "https://www.boxim.online/privacy-policy.html"



    // - App 信息
    
    static let appName = "Nove"
    static let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    static let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    static let isDebug = environment == .development

    // - 存储配置
    
    static let maxMessageCacheCount = 5000
    static let imageMaxSize: CGFloat = 1280
    static let videoMaxDuration: TimeInterval = 60

    // - WebSocket 配置
    
    static let heartbeatInterval: TimeInterval = 20
    static let reconnectDelay: TimeInterval = 2
}

// - 环境定义

private extension Config {
    enum Environment {
        case development
        case production
        
        var baseURL: URL {
            switch self {
            case .development: URL(string: "https://www.boxim.online/api")!


            case .production: URL(string: "https://www.boxim.online/api")!


            }
        }

        var wsURL: String {
            switch self {
            case .development: "wss://www.boxim.online/im"


            case .production: "wss://www.boxim.online/im"


            }
        }
        
        var scanURL: String {
            switch self {
            case .development: "https://www.boxim.online/h5"


            case .production:  "https://www.boxim.online/h5"


            }
        }
    }
}
