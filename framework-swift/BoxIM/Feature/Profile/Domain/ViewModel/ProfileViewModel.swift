// Feature/Profile/Domain/ViewModel/ProfileViewModel.swift

import Foundation
import Combine

/// 个人中心 ViewModel
@MainActor
final class ProfileViewModel: ObservableObject {
    
    // - Published State
    
    @Published var userInfo: UserInfo?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var isLoggedOut: Bool = false
    @Published var cacheSize: String = "计算中..."
    
    
    private let networkService: NetworkService
    private let tokenManager: TokenManager
    private var cancellables = Set<AnyCancellable>()
    
    
    init() {
        self.networkService = NetworkService.shared
        self.tokenManager = TokenManager.shared
        
        loadUserInfo()
        calculateCacheSize()
        
        // 当个人资料更新后，自动刷新显示
        GlobalStateManager.shared.refreshUserInfoEvent
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                #if DEBUG
                print("[ProfileViewModel] 收到用户信息刷新事件，重新加载")
                #endif
                self?.loadUserInfo()
            }
            .store(in: &cancellables)
    }
    
    // - Load User Info
    
    func loadUserInfo() {
        isLoading = true
        errorMessage = nil
        
        networkService.requestPublisher(BoxIMAPI.getUserInfo)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                        #if DEBUG
                        print("[ProfileViewModel] Load user info error: \(error)")
                        #endif
                    }
                },
                receiveValue: { [weak self] (user: UserInfo) in
                    self?.userInfo = user
                    #if DEBUG
                    print("[ProfileViewModel] User info loaded: \(user.userName)")
                    #endif
                }
            )
            .store(in: &cancellables)
    }
    
    
    /// 退出登录
    /// - Parameter clearLocalData: 是否清空本地聊天记录
    func logout(clearLocalData: Bool) {
        AppStateManager.shared.logout(clearLocalData: clearLocalData)
        
        // 发送登出通知，驱动 UI 回到登录页
        isLoggedOut = true
        NotificationCenter.default.post(name: NSNotification.Name("UserDidLogout"), object: nil)
    }
    
    // - Cache Management
    
    func calculateCacheSize() {
        Task {
            let imageSize = FileCacheManager.shared.getCacheSize(type: .image)
            let videoSize = FileCacheManager.shared.getCacheSize(type: .video)
            let fileSize = FileCacheManager.shared.getCacheSize(type: .file)
            let audioSize = FileCacheManager.shared.getCacheSize(type: .audio)
            
            let totalSize = imageSize + videoSize + fileSize + audioSize
            
            await MainActor.run {
                self.cacheSize = TimeUtils.formatFileSize(totalSize)
            }
        }
    }
    
    func clearCache() {
        Task {
            FileCacheManager.shared.clearAllCache()
            
            await MainActor.run {
                self.cacheSize = "0 B"
            }
        }
    }
    
    
}
