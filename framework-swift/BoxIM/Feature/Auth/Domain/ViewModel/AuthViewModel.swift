// Feature/Auth/Domain/ViewModel/AuthViewModel.swift

import Foundation
import Combine
import SwiftUI

/// 认证 ViewModel
@MainActor
final class AuthViewModel: ObservableObject {
    // 测试默认值
    @Published var userName: String = ""
    @Published var password: String = ""
    @Published var rememberPassword: Bool = false // 记住密码


    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var isLoggedIn: Bool = false
    
    private let authRepository: AuthRepository
    private var cancellables = Set<AnyCancellable>()
    
    init(authRepository: AuthRepository) {
        self.authRepository = authRepository
        
        // 检查是否已登录
        self.isLoggedIn = TokenManager.shared.isLoggedIn
        
        // 加载保存的凭据
        loadStoredCredentials()
    }
    
    // - 记住密码功能
    
    /// 加载保存的用户凭据
    private func loadStoredCredentials() {
        if let credentials = TokenManager.shared.getStoredCredentials() {
            userName = InputValidator.clamp(credentials.userName, maxLength: InputConstraints.loginAccountInputMax)
            password = InputValidator.clamp(credentials.password, maxLength: InputConstraints.passwordMax)
            rememberPassword = credentials.rememberPassword
        }
    }
    
    /// 切换记住密码状态
    func toggleRememberPassword() {
        rememberPassword.toggle()
    }
    
    
    /// 登录
    func login() {
        guard !userName.isEmpty else {
            errorMessage = L("error_input_account")
            return
        }
        
        guard !password.isEmpty else {
            errorMessage = L("error_input_password")
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        // 临时保存用户名和密码，供闭包内使用
        let currentUserName = userName
        let currentPassword = password
        let shouldRemember = rememberPassword
        
        authRepository.login(userName: userName, password: password)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] loginInfo in
                    // 保存或清除密码
                    if shouldRemember {
                        TokenManager.shared.saveCredentials(userName: currentUserName, password: currentPassword)
                    } else {
                        TokenManager.shared.clearCredentials()
                    }
                    
                    self?.isLoggedIn = true
                    // 发送登录成功通知
                    NotificationCenter.default.post(name: NSNotification.Name("UserDidLogin"), object: nil)
                }
            )
            .store(in: &cancellables)
    }
    
    
    /// 注册
    /// - mode: 注册模式 "username", "phone", "email"
    /// - phone: 手机号
    /// - email: 邮箱
    /// - code: 验证码
    /// - confirmPassword: 确认密码
    func register(mode: String, phone: String? = nil, email: String? = nil, code: String? = nil, confirmPassword: String? = nil) {
        guard !userName.isEmpty else {
            errorMessage = L("error_input_username")
            return
        }
        
        guard !password.isEmpty else {
            errorMessage = L("error_input_password")
            return
        }
        
        if mode == "username" {
            guard let confirmPassword = confirmPassword, !confirmPassword.isEmpty else {
                errorMessage = L("error_input_confirm_password")
                return
            }
            
            guard password == confirmPassword else {
                errorMessage = L("error_password_mismatch")
                return
            }
        } else if mode == "phone" {
            guard let phone = phone, !phone.isEmpty else {
                errorMessage = L("error_input_phone")
                return
            }
            guard let code = code, !code.isEmpty else {
                errorMessage = L("error_input_code")
                return
            }
        } else if mode == "email" {
            guard let email = email, !email.isEmpty else {
                errorMessage = L("error_input_email")
                return
            }
            guard let code = code, !code.isEmpty else {
                errorMessage = L("error_input_code")
                return
            }
        }
        
        isLoading = true
        errorMessage = nil
        
        let request = RegisterRequest(
            userName: userName,
            password: password,
            mode: mode,
            phone: phone,
            email: email,
            code: code,
            confirmPassword: confirmPassword
        )
        
        authRepository.register(request)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] loginInfo in
                    self?.isLoggedIn = true
                    // 注册成功，自动登录
                    NotificationCenter.default.post(name: NSNotification.Name("UserDidLogin"), object: nil)
                }
            )
            .store(in: &cancellables)
    }
}
