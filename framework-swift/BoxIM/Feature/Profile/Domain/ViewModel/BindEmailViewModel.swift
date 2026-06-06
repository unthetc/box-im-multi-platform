// Feature/Profile/Domain/ViewModel/BindEmailViewModel.swift

import Foundation
import Combine

// - Bind Email ViewModel

@MainActor
final class BindEmailViewModel: ObservableObject {
    @Published var email: String = ""
    @Published var code: String = ""
    @Published var countdown: Int = 0
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var successMessage: String?
    
    private var cancellables = Set<AnyCancellable>()
    private var timer: Timer?
    
    func sendCode() {
        // 清除之前的消息
        errorMessage = nil
        successMessage = nil
        
        // 验证邮箱格式
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format:"SELF MATCHES %@", emailRegex)
        guard emailPredicate.evaluate(with: email) else {
            errorMessage = L("label_email_format_error")
            return
        }
        
        isLoading = true
        
        // 启动倒计时
        countdown = 60
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] timer in
            guard let self = self else {
                timer.invalidate()
                return
            }
            Task { @MainActor in
                self.countdown -= 1
                if self.countdown <= 0 {
                    timer.invalidate()
                }
            }
        }
        
        // 调用发送验证码 API
        NetworkService.shared.requestPublisher(BoxIMAPI.sendMailCode(email: email))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] result in
                    self?.isLoading = false
                    if case .failure(let error) = result {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    // 发送成功
                    self?.successMessage = L("auth_code_sent_to_email")
                }
            )
            .store(in: &cancellables)
    }
    
    func bindEmail(completion: @escaping () -> Void) {
        guard !email.isEmpty && !code.isEmpty else {
            return
        }
        
        // 清除之前的消息
        errorMessage = nil
        successMessage = nil
        isLoading = true
        
        // 调用绑定邮箱 API
        let request = BindEmailRequest(email: email, code: code)
        
        NetworkService.shared.requestPublisher(BoxIMAPI.bindEmail(request))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] result in
                    self?.isLoading = false
                    if case .failure(let error) = result {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    self?.isLoading = false
                    // 绑定成功
                    self?.successMessage = L("label_email_bind_success")
                    // 延迟返回
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        completion()
                    }
                }
            )
            .store(in: &cancellables)
    }
}
