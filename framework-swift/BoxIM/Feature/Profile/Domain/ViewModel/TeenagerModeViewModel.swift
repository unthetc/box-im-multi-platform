// Feature/Profile/Domain/ViewModel/TeenagerModeViewModel.swift

import Foundation
import Combine
// - Teenager Mode ViewModel

@MainActor
final class TeenagerModeViewModel: ObservableObject {
    @Published var step: Int = 1 // 1-主界面, 2-设置密码, 3-确认密码, 4-验证密码


    @Published var isEnabled: Bool = false
    @Published var password: String = ""
    @Published var confirmPassword: String = ""
    @Published var verifyPassword: String = ""
    @Published var errorMessage: String?
    @Published var showCloseAlert: Bool = false
    
    /// 存储的密码
    private var savedPassword: String = ""
    private let storageKey: String
    
    init() {
        let userId = TokenManager.shared.userId ?? 0
        storageKey = "chats-app-\(userId)-teenagerMode"
    }
    
    func loadState() {
        // 从 UserDefaults 加载状态
        if let data = UserDefaults.standard.dictionary(forKey: storageKey),
           let enabled = data["enabled"] as? Bool,
           let password = data["password"] as? String {
            self.isEnabled = enabled
            self.savedPassword = password
        }
    }
    
    func enableTeenagerMode() {
        step = 2
        password = ""
        confirmPassword = ""
        errorMessage = nil
    }
    
    func goToConfirmStep() {
        confirmPassword = ""
        errorMessage = nil
        step = 3
    }
    
    func startVerifyPassword() {
        step = 4
        verifyPassword = ""
        errorMessage = nil
    }
    
    func confirmPasswordInput() {
        if password == confirmPassword {
            // 保存到 UserDefaults
            savedPassword = password
            UserDefaults.standard.set([
                "enabled": true,
                "password": password
            ], forKey: storageKey)
            
            UserDefaults.standard.set(true, forKey: "isTeenagerModeEnabled")
            
            isEnabled = true
            step = 1
            password = ""
            confirmPassword = ""
            errorMessage = nil
            
            // 显示成功提示
            ToastManager.shared.success(L("teenager_enabled"))
        } else {
            errorMessage = L("teenager_password_not_match")
            confirmPassword = ""
        }
    }
    
    func verifyPasswordInput() {
        if verifyPassword == savedPassword {
            // 清除存储
            UserDefaults.standard.removeObject(forKey: storageKey)
            
            UserDefaults.standard.set(false, forKey: "isTeenagerModeEnabled")
            
            isEnabled = false
            step = 1
            verifyPassword = ""
            password = ""
            savedPassword = ""
            errorMessage = nil
            
            // 显示成功提示
            ToastManager.shared.success(L("teenager_disabled"))
        } else {
            errorMessage = L("teenager_password_error")
            verifyPassword = ""
        }
    }
}
