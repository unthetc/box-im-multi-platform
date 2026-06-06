// Feature/Auth/Data/Repository/AuthRepository.swift

import Foundation
import Combine

/// 认证 Repository
final class AuthRepository {
    private let networkService: NetworkService
    private let tokenManager: TokenManager
    private let webSocketManager: WebSocketManager
    private let messageDispatcher: MessageDispatcher
    private var cancellables = Set<AnyCancellable>() // 用于存储 Combine 订阅


    
    init(
        networkService: NetworkService,
        tokenManager: TokenManager,
        webSocketManager: WebSocketManager,
        messageDispatcher: MessageDispatcher
    ) {
        self.networkService = networkService
        self.tokenManager = tokenManager
        self.webSocketManager = webSocketManager
        self.messageDispatcher = messageDispatcher
    }
    
    
    /// 登录
    func login(userName: String, password: String) -> AnyPublisher<LoginResponse, Error> {
        let request = LoginRequest(
            userName: userName,
            password: password,
            terminal: 1 // APP


        )
        
        return networkService.requestPublisher(BoxIMAPI.login(
            userName: request.userName,
            password: request.password,
            terminal: request.terminal
        ))
            .handleEvents(receiveOutput: { [weak self] loginInfo in
                // 保存 Token
                self?.tokenManager.saveTokens(loginInfo)
                
                // 连接 WebSocket
                self?.webSocketManager.connect()
                
                // 初始化应用
                AppStateManager.shared.initialize()
                
                // 确保 headImage 在登录后立即可用
                self?.fetchAndCacheUserInfo()

                PushCidReporter.shared.syncAfterLogin()
            })
        .eraseToAnyPublisher()
    }
    
    /// 获取并缓存用户信息
    private func fetchAndCacheUserInfo() {
        getUserInfo()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[AuthRepository]  获取用户信息失败: \(error)")
                        #endif
                    }
                },
                receiveValue: { [weak self] userInfo in
                    // 保存用户头像和昵称到 TokenManager
                    self?.tokenManager.headImage = userInfo.headImage
                    self?.tokenManager.nickName = userInfo.nickName
                    #if DEBUG
                    print("[AuthRepository]  已缓存用户信息: headImage=\(userInfo.headImage ?? "nil"), nickName=\(userInfo.nickName ?? "nil")")
                    #endif
                }
            )
            .store(in: &cancellables)
    }
    
    
    /// 注册
    func register(_ request: RegisterRequest) -> AnyPublisher<LoginResponse, Error> {
        return networkService.requestPublisher(BoxIMAPI.register(request))
            .handleEvents(receiveOutput: { [weak self] loginInfo in
                // 注册成功后自动登录
                self?.tokenManager.saveTokens(loginInfo)
                self?.webSocketManager.connect()
                PushCidReporter.shared.syncAfterLogin()
            })
            .eraseToAnyPublisher()
    }
    
    // - Get User Info
    
    /// 获取用户信息
    func getUserInfo() -> AnyPublisher<UserInfo, Error> {
        return networkService.requestPublisher(BoxIMAPI.getUserInfo)
    }
    
    // - Auto Login
    
    /// 自动登录
    /// 检查 Token 是否有效，如果过期则尝试刷新，然后验证用户信息
    func autoLogin() async throws {
        // 检查是否已登录
        guard tokenManager.isLoggedIn else {
            throw NSError(domain: "AuthRepository", code: 401, userInfo: [NSLocalizedDescriptionKey: "未登录"])
        }
        
        // 如果 Token 过期，尝试刷新
        if tokenManager.isTokenExpired {
            #if DEBUG
            print("[AuthRepository] Token 已过期，尝试刷新...")
            #endif
            // 尝试刷新 Token
            do {
                try await refreshToken()
            } catch {
                // 刷新失败，需要重新登录
                throw NSError(domain: "AuthRepository", code: 401, userInfo: [NSLocalizedDescriptionKey: "Token已过期，请重新登录"])
            }
        }
        
        // 验证用户信息
        // 如果 token 过期，API 会返回 401，NetworkService 会触发强制登出
        do {
            #if DEBUG
            print("[AuthRepository] 开始获取用户信息...")
            #endif
            
            // 使用 async/await 调用 Publisher
            let userInfo = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<UserInfo, Error>) in
                var cancellable: AnyCancellable?
                var hasResumed = false
                
                #if DEBUG
                print("[AuthRepository] 订阅 getUserInfo() Publisher...")
                #endif
                
                cancellable = getUserInfo()
                    .sink(
                        receiveCompletion: { completion in
                            #if DEBUG
                            print("[AuthRepository] getUserInfo() receiveCompletion: \(completion)")
                            #endif
                            // 只有在 receiveValue 没有调用时才处理 completion
                            if !hasResumed {
                                if case .failure(let error) = completion {
                                    hasResumed = true
                                    #if DEBUG
                                    print("[AuthRepository] getUserInfo() 失败: \(error)")
                                    #endif
                                    continuation.resume(throwing: error)
                                }
                                // 如果 completion 是 .finished 但 receiveValue 没调用，说明没有数据
                                // 这种情况不应该发生，但为了安全，我们抛出错误
                                else if case .finished = completion {
                                    hasResumed = true
                                    #if DEBUG
                                    print("[AuthRepository] getUserInfo() 完成但没有数据")
                                    #endif
                                    continuation.resume(throwing: NSError(domain: "AuthRepository", code: -1, userInfo: [NSLocalizedDescriptionKey: "未收到用户信息"]))
                                }
                            }
                            cancellable?.cancel()
                        },
                        receiveValue: { userInfo in
                            #if DEBUG
                            print("[AuthRepository] getUserInfo() receiveValue: userId=\(userInfo.id)")
                            #endif
                            if !hasResumed {
                                hasResumed = true
                                continuation.resume(returning: userInfo)
                            }
                            cancellable?.cancel()
                        }
                    )
            }
            
            #if DEBUG
            print("[AuthRepository] 获取用户信息成功: userId=\(userInfo.id)")
            #endif
            
            // 这样聊天界面可以直接从本地获取自己的头像，不需要每次都调用 API
            tokenManager.headImage = userInfo.headImage
            tokenManager.nickName = userInfo.nickName
            
            #if DEBUG
            print("[AuthRepository] 已缓存用户头像: headImage=\(userInfo.headImage ?? "nil")")
            #endif
            
            // 检查用户账号状态
            if userInfo.deleted == true || userInfo.isBanned == true {
                logout()
                throw NSError(domain: "AuthRepository", code: 403, userInfo: [NSLocalizedDescriptionKey: "账户已注销或被封禁"])
            }
            
            // 连接 WebSocket
            if webSocketManager.currentState != .connected {
                webSocketManager.connect()
            }
            AppStateManager.shared.initialize()

            PushCidReporter.shared.syncAfterLogin()
        } catch {
            #if DEBUG
            print("[AuthRepository] autoLogin 失败: \(error)")
            #endif
            // 获取用户信息失败，需要重新登录
            throw NSError(domain: "AuthRepository", code: 401, userInfo: [NSLocalizedDescriptionKey: "验证用户信息失败，请重新登录"])
        }
    }
    
    // - Refresh Token
    
    /// 刷新 Token
    func refreshToken() async throws {
        guard let refreshToken = tokenManager.refreshToken, !refreshToken.isEmpty else {
            throw NSError(domain: "AuthRepository", code: 401, userInfo: [NSLocalizedDescriptionKey: "没有 refreshToken"])
        }
        
        // 调用刷新 Token API
        let request = RefreshTokenRequest(refreshToken: refreshToken)
        
        // 使用 async/await 调用 Publisher
        let loginResponse = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<LoginResponse, Error>) in
            var cancellable: AnyCancellable?
            cancellable = networkService.requestPublisher(BoxIMAPI.refreshToken(token: refreshToken))
                .sink(
                    receiveCompletion: { completion in
                        if case .failure(let error) = completion {
                            continuation.resume(throwing: error)
                        }
                        cancellable?.cancel()
                    },
                    receiveValue: { loginInfo in
                        continuation.resume(returning: loginInfo)
                        cancellable?.cancel()
                    }
                )
        }
        
        // 保存新 Token
        tokenManager.saveTokens(loginResponse)
        
        #if DEBUG
        print("[AuthRepository] Token 刷新成功")
        #endif
    }
    
    
    /// 退出登录
    func logout() {
        // 断开 WebSocket
        webSocketManager.disconnect()
        
        // 清空 Token
        tokenManager.clearTokens()
        
        // 清空消息缓冲区和 handler pending
        messageDispatcher.clearBuffers()
        messageDispatcher.resetHandlerReady()
        
    }
}

// - Refresh Token Request

/// 刷新 Token 请求
struct RefreshTokenRequest: Codable {
    let refreshToken: String
}
