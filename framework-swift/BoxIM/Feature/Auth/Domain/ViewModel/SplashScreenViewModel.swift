// Feature/Auth/Domain/ViewModel/SplashScreenViewModel.swift

import Foundation
import Combine

/// 启动屏 ViewModel
@MainActor
final class SplashScreenViewModel: ObservableObject {
    @Published var isLoading: Bool = false
    @Published var statusText: String = ""
    @Published var error: String? = nil
    @Published var navigationTarget: NavigationTarget? = nil
    
    private let authRepository: AuthRepository
    private var cancellables = Set<AnyCancellable>()
    
    init(authRepository: AuthRepository) {
        self.authRepository = authRepository
    }
    
    /// 检查登录状态
    func checkLoginStatus() {
        isLoading = true
        statusText = "正在检查登录状态..."
        
        #if DEBUG
        print("[SplashScreenViewModel] 开始检查登录状态...")
        #endif
        
        // 先检查是否已登录
        if !TokenManager.shared.isLoggedIn {
            #if DEBUG
            print("[SplashScreenViewModel] 未登录，跳转到登录页")
            #endif
            // 未登录时减少延迟，加快跳转到登录页
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                self.isLoading = false
                self.navigationTarget = .login
            }
            return
        }
        
        // 已登录，尝试自动登录
        statusText = "正在自动登录..."
        
        #if DEBUG
        print("[SplashScreenViewModel] 已登录，开始自动登录...")
        #endif
        
        Task {
            do {
                // 调用自动登录
                #if DEBUG
                print("[SplashScreenViewModel] 调用 authRepository.autoLogin()...")
                #endif
                try await authRepository.autoLogin()
                
                #if DEBUG
                print("[SplashScreenViewModel] autoLogin 成功，设置 navigationTarget = .home")
                #endif
                
                // 自动登录成功
                await MainActor.run {
                    self.isLoading = false
                    self.navigationTarget = .home
                }
            } catch {
                #if DEBUG
                print("[SplashScreenViewModel] autoLogin 失败: \(error)")
                #endif
                // 自动登录失败，跳转到登录页
                await MainActor.run {
                    self.isLoading = false
                    self.error = error.localizedDescription
                    self.navigationTarget = .login
                }
            }
        }
    }
}

/// 导航目标
enum NavigationTarget {
    case login
    case home
}
