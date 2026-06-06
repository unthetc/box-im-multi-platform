// Core/DI/AppContainer.swift

import Foundation
import Swinject

/// 应用依赖注入容器
final class AppContainer {
    static let shared = AppContainer()
    
    private let container: Container
    
    private init() {
        container = Container()
        setupDependencies()
    }
    
    
    private func setupDependencies() {
        // 数据库
        container.register(BoxImDatabase.self) { _ in
            BoxImDatabase.shared
        }.inObjectScope(.container)
        
        // DAO
        container.register(MessageDAO.self) { resolver in
            let db = resolver.resolve(BoxImDatabase.self)!
            return db.messageDAO
        }.inObjectScope(.container)
        
        container.register(ChatDAO.self) { resolver in
            let db = resolver.resolve(BoxImDatabase.self)!
            return db.chatDAO
        }.inObjectScope(.container)
        
        container.register(FriendDAO.self) { resolver in
            let db = resolver.resolve(BoxImDatabase.self)!
            return db.friendDAO
        }.inObjectScope(.container)
        
        container.register(GroupDAO.self) { resolver in
            let db = resolver.resolve(BoxImDatabase.self)!
            return db.groupDAO
        }.inObjectScope(.container)
        
        container.register(FriendRequestDAO.self) { resolver in
            let db = resolver.resolve(BoxImDatabase.self)!
            return db.friendRequestDAO
        }.inObjectScope(.container)
        
        // 网络服务
        container.register(NetworkService.self) { _ in
            NetworkService.shared
        }.inObjectScope(.container)
        
        // WebSocket
        container.register(WebSocketManager.self) { _ in
            WebSocketManager.shared
        }.inObjectScope(.container)
        
        // 消息分发器
        container.register(MessageDispatcher.self) { _ in
            MessageDispatcher.shared
        }.inObjectScope(.container)
        
        // Token 管理器
        container.register(TokenManager.self) { _ in
            TokenManager.shared
        }.inObjectScope(.container)
        
        // 消息缓存管理器
        container.register(MessageCacheManager.self) { _ in
            MessageCacheManager.shared
        }.inObjectScope(.container)
        
        // 全局状态管理器
        container.register(GlobalStateManager.self) { _ in
            GlobalStateManager.shared
        }.inObjectScope(.container)
        
        // Auth Repository
        container.register(AuthRepository.self) { resolver in
            AuthRepository(
                networkService: resolver.resolve(NetworkService.self)!,
                tokenManager: resolver.resolve(TokenManager.self)!,
                webSocketManager: resolver.resolve(WebSocketManager.self)!,
                messageDispatcher: resolver.resolve(MessageDispatcher.self)!
            )
        }.inObjectScope(.container)
        
        // Chat Repository
        container.register(ChatRepository.self) { resolver in
            let db = resolver.resolve(BoxImDatabase.self)!
            return ChatRepository(
                chatDAO: db.chatDAO,
                messageDAO: db.messageDAO,
                messageCacheManager: resolver.resolve(MessageCacheManager.self)!,
                tokenManager: resolver.resolve(TokenManager.self)!,
                messageDispatcher: resolver.resolve(MessageDispatcher.self)!,
                globalStateManager: resolver.resolve(GlobalStateManager.self)!,
                networkService: resolver.resolve(NetworkService.self)!
            )
        }.inObjectScope(.container)
        
        // Friend Repository
        container.register(FriendRepository.self) { resolver in
            let db = resolver.resolve(BoxImDatabase.self)!
            return FriendRepository(
                friendDAO: db.friendDAO,
                friendRequestDAO: db.friendRequestDAO,
                tokenManager: resolver.resolve(TokenManager.self)!,
                networkService: resolver.resolve(NetworkService.self)!,
                messageDispatcher: resolver.resolve(MessageDispatcher.self)!
            )
        }.inObjectScope(.container)
        
        // Group Repository
        container.register(GroupRepository.self) { resolver in
            let db = resolver.resolve(BoxImDatabase.self)!
            return GroupRepository(
                groupDAO: db.groupDAO,
                tokenManager: resolver.resolve(TokenManager.self)!,
                networkService: resolver.resolve(NetworkService.self)!,
                messageDispatcher: resolver.resolve(MessageDispatcher.self)!
            )
        }.inObjectScope(.container)
    }
    
    
    func resolve<Service>(_ serviceType: Service.Type) -> Service? {
        return container.resolve(serviceType)
    }
    
    func resolve<Service>(_ serviceType: Service.Type, name: String?) -> Service? {
        return container.resolve(serviceType, name: name)
    }
}
