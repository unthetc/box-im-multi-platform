// Core/Data/Network/NetworkService.swift

import Foundation
import Moya
import Combine
import CocoaLumberjack

final class NetworkService {
    static let shared = NetworkService()
    
    private let provider: MoyaProvider<BoxIMAPI>
    private let tokenManager: TokenManager
    
    private let refreshLock = NSLock()
    private var isRefreshing = false
    private var refreshQueue: [(BoxIMAPI, (Result<Moya.Response, Error>) -> Void)] = []
    
    private init() {
        self.tokenManager = TokenManager.shared
        
        // 配置插件
        var plugins: [PluginType] = [AuthPlugin(tokenManager: tokenManager)]
        #if DEBUG
        plugins.append(NetworkLoggerPlugin(configuration: .init(
            logOptions: [.requestMethod, .requestHeaders, .errorResponseBody]
        )))
        #endif
        
        self.provider = MoyaProvider<BoxIMAPI>(plugins: plugins)
    }
    
    // - Request with Callback
    
    /// 主要请求方法
    func request<T: Decodable>(_ target: BoxIMAPI, completion: @escaping (Result<T, Error>) -> Void) {
        provider.request(target) { [weak self] result in
            switch result {
            case .success(let response):
                do {
                    // 处理 HTTP 401 错误 - 尝试刷新 token 后重试
                    if response.statusCode == 401 {
                        #if DEBUG
                        print("[NetworkService] HTTP 401 - 尝试刷新 Token")
                        #endif
                        do {
                            try self?.refreshTokenSync()
                            self?.request(target, completion: completion)
                        } catch {
                            // Token 刷新失败，触发强制登出
                            #if DEBUG
                            print("[NetworkService] Token 刷新失败，触发强制登出")
                            #endif
                            self?.tokenManager.clearTokens()
                            DispatchQueue.main.async {
                                GlobalStateManager.shared.notifyForceLogout("登录已过期，请重新登录")
                            }
                            completion(.failure(APIError.unauthorized))
                        }
                        return
                    }
                    
                    let apiResponse = try response.map(APIResponse<T>.self)
                    
                    if apiResponse.code == 401 {
                        #if DEBUG
                        print("[NetworkService] API code 401 - 尝试刷新 Token")
                        #endif
                        do {
                            // 尝试刷新 token 后重试
                            try self?.handle401AndRefreshToken()
                            // 刷新成功后，使用新 token 重试原请求
                            self?.request(target, completion: completion)
                        } catch {
                            // Token 刷新失败，触发强制登出
                            #if DEBUG
                            print("[NetworkService] Token 刷新失败，触发强制登出")
                            #endif
                            self?.tokenManager.clearTokens()
                            DispatchQueue.main.async {
                                GlobalStateManager.shared.notifyForceLogout("token无效或已过期")
                            }
                            completion(.failure(APIError.unauthorized))
                        }
                        return
                    }
                    
                    guard apiResponse.code == 200 else {
                        throw APIError.serverError(apiResponse.message)
                    }
                    
                    // 对于 EmptyResponse 类型，允许 data 为 null
                    if T.self == EmptyResponse.self {
                        completion(.success(EmptyResponse() as! T))
                        return
                    }
                    
                    guard let data = apiResponse.data else {
                        throw APIError.noData
                    }
                    
                    completion(.success(data))
                    
                } catch {
                    print("[Network] Decode error: \(error)")
                    completion(.failure(error))
                }
                
            case .failure(let error):
                print("[Network] Request error: \(error)")
                completion(.failure(error))
            }
        }
    }
    
    /// 带上传进度的请求
    func requestWithProgress<T: Decodable>(
        _ target: BoxIMAPI,
        progress: @escaping (Double) -> Void,
        completion: @escaping (Result<T, Error>) -> Void
    ) {
        provider.request(target, callbackQueue: nil, progress: { progressResponse in
            DispatchQueue.main.async {
                progress(progressResponse.progress)
            }
        }) { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .success(let response):
                if response.statusCode == 401 {
                    do {
                        try self.refreshTokenSync()
                        self.requestWithProgress(target, progress: progress, completion: completion)
                    } catch {
                        self.tokenManager.clearTokens()
                        DispatchQueue.main.async {
                            GlobalStateManager.shared.notifyForceLogout("登录已过期，请重新登录")
                        }
                        completion(.failure(APIError.unauthorized))
                    }
                    return
                }
                do {
                    let apiResponse = try response.map(APIResponse<T>.self)
                    if apiResponse.code == 401 {
                        try self.handle401AndRefreshToken()
                        self.requestWithProgress(target, progress: progress, completion: completion)
                        return
                    }
                    guard apiResponse.code == 200 else {
                        completion(.failure(APIError.serverError(apiResponse.message)))
                        return
                    }
                    if T.self == EmptyResponse.self {
                        completion(.success(EmptyResponse() as! T))
                        return
                    }
                    guard let data = apiResponse.data else {
                        completion(.failure(APIError.noData))
                        return
                    }
                    completion(.success(data))
                } catch {
                    completion(.failure(error))
                }
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
    
    
    func requestPublisher<T: Decodable>(_ target: BoxIMAPI) -> AnyPublisher<T, Error> {
        // Moya 15.0 的 Combine 支持：使用 Future 包装传统回调
        return Future<Moya.Response, Error> { [weak self] promise in
            guard let self = self else {
                promise(.failure(APIError.invalidResponse))
                return
            }
            
            self.provider.request(target) { result in
                switch result {
                case .success(let response):
                    promise(.success(response))
                case .failure(let error):
                    promise(.failure(error))
                }
            }
        }
        .flatMap { [weak self] (response: Moya.Response) -> AnyPublisher<T, Error> in
            guard let self = self else {
                return Fail(error: APIError.invalidResponse).eraseToAnyPublisher()
            }
            
            // 首先检查 HTTP 状态码 401
            if response.statusCode == 401 {
                // 尝试刷新 token 后重试
                do {
                    try self.handle401AndRefreshToken()
                    // 刷新成功后，使用新 token 重试原请求
                    return self.requestPublisher(target)
                } catch {
                    return Fail(error: error).eraseToAnyPublisher()
                }
            }
            
            // 解析 API 响应
            do {
// #if DEBUG
// // 打印好友列表 API 的原始响应
// if case .getFriendList = target {
// if let jsonString = String {
// print")
// }
// }
// #endif
                
                let apiResponse = try response.map(APIResponse<T>.self)
                
                // 处理 API 响应体中的 code == 401
                if apiResponse.code == 401 {
                    // 尝试刷新 token 后重试
                    try self.handle401AndRefreshToken()
                    // 刷新成功后，使用新 token 重试原请求
                    return self.requestPublisher(target)
                }
                
                guard apiResponse.code == 200 else {
                    return Fail(error: APIError.serverError(apiResponse.message)).eraseToAnyPublisher()
                }
                
                // 对于 EmptyResponse 类型，允许 data 为 null
                if T.self == EmptyResponse.self {
                    return Just(EmptyResponse() as! T)
                        .setFailureType(to: Error.self)
                        .eraseToAnyPublisher()
                }
                
                guard let data = apiResponse.data else {
                    return Fail(error: APIError.noData).eraseToAnyPublisher()
                }
                
                return Just(data)
                    .setFailureType(to: Error.self)
                    .eraseToAnyPublisher()
            } catch {
                return Fail(error: error).eraseToAnyPublisher()
            }
        }
        .eraseToAnyPublisher()
    }
    
    // - Token Refresh 
    
    private func handle401AndRefreshToken() throws {
        refreshLock.lock()
        defer { refreshLock.unlock() }
        
        // 如果正在刷新，等待刷新完成
        if isRefreshing {
            // 等待刷新完成
            let startTime = Date()
            while isRefreshing && Date().timeIntervalSince(startTime) < 5.0 {
                Thread.sleep(forTimeInterval: 0.1)
            }
            // 如果还在刷新中，说明刷新可能失败，抛出错误
            if isRefreshing {
                throw APIError.tokenRefreshFailed
            }
            return
        }
        
        // 开始刷新
        isRefreshing = true
        defer { isRefreshing = false }
        
        #if DEBUG
        print("[NetworkService] 收到 401，尝试刷新 Token...")
        #endif
        
        guard let refreshToken = tokenManager.refreshToken, !refreshToken.isEmpty else {
            #if DEBUG
            print("[NetworkService] 没有 refreshToken，触发强制登出")
            #endif
            tokenManager.clearTokens()
            DispatchQueue.main.async {
                GlobalStateManager.shared.notifyForceLogout("登录已过期，请重新登录")
            }
            throw APIError.unauthorized
        }
        
        // 尝试刷新 token
        do {
            try refreshTokenSync()
            #if DEBUG
            print("[NetworkService] Token 刷新成功")
            #endif
        } catch {
            #if DEBUG
            print("[NetworkService] Token 刷新失败: \(error)")
            #endif
            // 刷新失败，清除 Token 并触发强制登出
            tokenManager.clearTokens()
            DispatchQueue.main.async {
                GlobalStateManager.shared.notifyForceLogout("登录已过期，请重新登录")
            }
            throw APIError.unauthorized
        }
    }
    
    
    
    /// 刷新 Token
    private func refreshTokenSync() throws {
        guard let refreshToken = tokenManager.refreshToken, !refreshToken.isEmpty else {
            throw APIError.unauthorized
        }
        
        var request = URLRequest(url: Config.baseURL.appendingPathComponent("/refreshToken"))
        request.httpMethod = "PUT"
        request.setValue(refreshToken, forHTTPHeaderField: "refreshToken")
        
        var responseData: Data?
        var responseError: Error?
        let semaphore = DispatchSemaphore(value: 0)
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                responseError = error
            } else if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode == 200, let data = data {
                    responseData = data
                } else {
                    responseError = APIError.serverError("刷新 Token 失败: HTTP \(httpResponse.statusCode)")
                }
            } else if let data = data {
                responseData = data
            } else {
                responseError = APIError.noData
            }
            semaphore.signal()
        }.resume()
        
        semaphore.wait()
        
        if let error = responseError {
            throw error
        }
        
        guard let data = responseData else {
            throw APIError.noData
        }
        
        // 解析响应
        let response = try JSONDecoder().decode(APIResponse<LoginResponse>.self, from: data)
        guard response.code == 200, let loginInfo = response.data else {
            throw APIError.tokenRefreshFailed
        }
        
        // 保存新 Token
        tokenManager.saveTokens(loginInfo)
    }
    
}

// - Auth Plugin

final class AuthPlugin: PluginType {
    private let tokenManager: TokenManager
    
    init(tokenManager: TokenManager) {
        self.tokenManager = tokenManager
    }
    
    func prepare(_ request: URLRequest, target: TargetType) -> URLRequest {
        var request = request
        
        // captcha 相关接口不携带 accessToken
        if let boxIMTarget = target as? BoxIMAPI {
            let shouldSkipAccessToken: Bool = {
                switch boxIMTarget {
                case .getCaptchaImage, .verifyCaptchaImage, .sendSmsCode, .sendMailCode:
                    return true
                default:
                    return false
                }
            }()
            if !shouldSkipAccessToken, let accessToken = tokenManager.accessToken {
                request.setValue(accessToken, forHTTPHeaderField: "accessToken")
            }
        } else {
            if let accessToken = tokenManager.accessToken {
                request.setValue(accessToken, forHTTPHeaderField: "accessToken")
            }
        }
        
        // 特殊处理：refreshToken 请求需要添加 refreshToken header
        if let boxIMTarget = target as? BoxIMAPI,
           case .refreshToken(let token) = boxIMTarget {
            request.setValue(token, forHTTPHeaderField: "refreshToken")
        }
        
        return request
    }
}
