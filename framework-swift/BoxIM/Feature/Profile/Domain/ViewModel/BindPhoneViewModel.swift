// Feature/Profile/Domain/ViewModel/BindPhoneViewModel.swift

import Foundation
import Combine

// - Bind Phone ViewModel

@MainActor
final class BindPhoneViewModel: ObservableObject {
    @Published var phone: String = ""
    @Published var code: String = ""
    @Published var countdown: Int = 0
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var successMessage: String?
    
    private var cancellables = Set<AnyCancellable>()
    private var timer: Timer?

    // 图形验证码
    @Published var showCaptchaSheet: Bool = false
    @Published var captchaId: String = ""
    @Published var captchaImage: String?
    @Published var captchaCode: String = ""
    @Published var isCaptchaLoading: Bool = false
    @Published var isCaptchaSubmitting: Bool = false
    
    func sendCode() {
        // 清除之前的消息
        errorMessage = nil
        successMessage = nil

        // 验证手机号格式
        let regex = "^1[3-9]\\d{9}$"
        let predicate = NSPredicate(format: "SELF MATCHES %@", regex)
        guard predicate.evaluate(with: phone) else {
            errorMessage = L("auth_phone_format_error")
            return
        }

        loadCaptchaImage { [weak self] in
            self?.showCaptchaSheet = true
        }
    }

    func refreshCaptcha() {
        loadCaptchaImage {}
    }

    func dismissCaptcha() {
        showCaptchaSheet = false
        captchaCode = ""
    }

    func verifyCaptchaAndSendSms() {
        errorMessage = nil
        successMessage = nil

        let codeInput = captchaCode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !captchaId.isEmpty, !codeInput.isEmpty else {
            errorMessage = L("captcha_image_hint")
            return
        }

        isCaptchaSubmitting = true

        NetworkService.shared.requestPublisher(BoxIMAPI.verifyCaptchaImage(id: captchaId, code: codeInput))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.isCaptchaSubmitting = false
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] (isPass: Bool) in
                    guard let self = self else { return }
                    if isPass {
                        self.doSendSmsCode()
                    } else {
                        self.isCaptchaSubmitting = false
                        self.errorMessage = L("error_captcha")
                        self.loadCaptchaImage { [weak self] in
                            self?.showCaptchaSheet = true
                        }
                    }
                }
            )
            .store(in: &cancellables)
    }

    private func doSendSmsCode() {
        // 60s 倒计时在“发送短信请求”前就开始
        startCountdown()
        
        // 发送短信验证码
        let request = SendSmsCodeRequest(phone: phone, id: captchaId, code: captchaCode)
        NetworkService.shared.requestPublisher(BoxIMAPI.sendSmsCode(request))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isCaptchaSubmitting = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    guard let self = self else { return }
                    self.isCaptchaSubmitting = false
                    self.showCaptchaSheet = false
                    self.captchaCode = ""
                    self.successMessage = L("auth_code_sent_to_phone")
                }
            )
            .store(in: &cancellables)
    }

    private func startCountdown() {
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
    }

    private func loadCaptchaImage(completion: @escaping () -> Void) {
        isCaptchaLoading = true
        NetworkService.shared.requestPublisher(BoxIMAPI.getCaptchaImage)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] result in
                    self?.isCaptchaLoading = false
                    if case .failure(let error) = result {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] (response: CaptchaImageResponse) in
                    self?.captchaId = response.id
                    self?.captchaImage = response.image
                    self?.captchaCode = ""
                    completion()
                }
            )
            .store(in: &cancellables)
    }
    
    func bindPhone(completion: @escaping () -> Void) {
        // 清除之前的消息
        errorMessage = nil
        successMessage = nil

        guard !phone.isEmpty && !code.isEmpty else {
            return
        }
        
        isLoading = true
        
        // 调用绑定手机号 API
        let request = BindPhoneRequest(phone: phone, code: code)
        
        NetworkService.shared.requestPublisher(BoxIMAPI.bindPhone(request))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    self?.isLoading = false
                    self?.successMessage = L("label_phone_bind_success")
                    // 绑定成功，延迟返回
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        completion()
                    }
                }
            )
            .store(in: &cancellables)
    }
}
