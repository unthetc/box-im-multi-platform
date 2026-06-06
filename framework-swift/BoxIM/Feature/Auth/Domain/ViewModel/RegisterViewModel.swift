// Feature/Auth/Domain/ViewModel/RegisterViewModel.swift

import Foundation
import Combine

@MainActor
final class RegisterViewModel: ObservableObject {
    @Published var phone: String = ""
    @Published var email: String = ""
    @Published var code: String = ""
    @Published var mode: String = "username"
    @Published var userName: String = ""
    @Published var password: String = ""
    @Published var confirmPassword: String = ""

    @Published var isAgree: Bool = false
    @Published var isShowPassword: Bool = false
    @Published var isShowConfirmPassword: Bool = false

    @Published var phoneLockTime: Int = 0
    @Published var emailLockTime: Int = 0

    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

    @Published var showCaptchaAlert: Bool = false
    @Published var captchaId: String = ""
    @Published var captchaImage: String?
    @Published var captchaCode: String = ""

    private var phoneTimer: Timer?
    private var emailTimer: Timer?
    private var cancellables = Set<AnyCancellable>()

    var availableModes: [String] {
        ["username", "phone", "email"]
    }

    var modeTitle: String {
        switch mode {
        case "username": return BoxImStrings.Auth.usernameRegister
        case "phone": return BoxImStrings.Auth.phoneRegister
        case "email": return BoxImStrings.Auth.emailRegister
        default: return BoxImStrings.Auth.register
        }
    }

    init() {
        if let firstMode = availableModes.first {
            mode = firstMode
        }
    }

    func switchMode(_ newMode: String) {
        mode = newMode
        code = ""
        errorMessage = nil
    }

    private func validPhone() -> Bool {
        guard !phone.isEmpty else {
            errorMessage = BoxImStrings.Auth.pleaseInputPhone
            return false
        }
        let regex = "^1[3-9]\\d{9}$"
        let predicate = NSPredicate(format: "SELF MATCHES %@", regex)
        guard predicate.evaluate(with: phone) else {
            errorMessage = BoxImStrings.Auth.phoneFormatError
            return false
        }
        return true
    }

    private func validEmail() -> Bool {
        guard !email.isEmpty else {
            errorMessage = BoxImStrings.Auth.pleaseInputEmail
            return false
        }
        let regex = "^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$"
        let predicate = NSPredicate(format: "SELF MATCHES %@", regex)
        guard predicate.evaluate(with: email) else {
            errorMessage = BoxImStrings.Auth.emailFormatError
            return false
        }
        return true
    }

    func sendSmsCode() {
        guard validPhone() else { return }
        getCaptchaImage { [weak self] in
            self?.showCaptchaAlert = true
        }
    }

    func verifyCaptchaAndSendSms() {
        showCaptchaAlert = false

        NetworkService.shared.requestPublisher(BoxIMAPI.verifyCaptchaImage(id: captchaId, code: captchaCode))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] (isPass: Bool) in
                    guard let self = self else { return }
                    if isPass {
                        self.doSendSmsCode()
                    } else {
                        self.errorMessage = L("error_captcha")
                        self.getCaptchaImage(completion: {
                            self.showCaptchaAlert = true
                        })
                    }
                }
            )
            .store(in: &cancellables)
    }

    private func doSendSmsCode() {
        phoneLockTime = 60
        phoneTimer?.invalidate()
        phoneTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] timer in
            guard let self = self else {
                timer.invalidate()
                return
            }
            Task { @MainActor in
                self.phoneLockTime -= 1
                if self.phoneLockTime <= 0 {
                    timer.invalidate()
                }
            }
        }

        let request = SendSmsCodeRequest(phone: phone, id: captchaId, code: captchaCode)
        NetworkService.shared.requestPublisher(BoxIMAPI.sendSmsCode(request))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { (_: EmptyResponse) in
                }
            )
            .store(in: &cancellables)
    }

    func sendMailCode() {
        guard validEmail() else { return }

        emailLockTime = 60
        emailTimer?.invalidate()
        emailTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] timer in
            guard let self = self else {
                timer.invalidate()
                return
            }
            Task { @MainActor in
                self.emailLockTime -= 1
                if self.emailLockTime <= 0 {
                    timer.invalidate()
                }
            }
        }

        NetworkService.shared.requestPublisher(BoxIMAPI.sendMailCode(email: email))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { (_: EmptyResponse) in
                }
            )
            .store(in: &cancellables)
    }

    private func getCaptchaImage(completion: @escaping () -> Void) {
        NetworkService.shared.requestPublisher(BoxIMAPI.getCaptchaImage)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] result in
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

    func submit() {
        errorMessage = nil

        if mode == "phone" {
            guard validPhone() else { return }
            guard !code.isEmpty else {
                errorMessage = BoxImStrings.Auth.pleaseInputCode
                return
            }
        }

        if mode == "email" {
            guard validEmail() else { return }
            guard !code.isEmpty else {
                errorMessage = BoxImStrings.Auth.pleaseInputCode
                return
            }
        }

        guard !userName.isEmpty else {
            errorMessage = BoxImStrings.Auth.pleaseInputUsername
            return
        }
        guard InputValidator.isValidUserName(userName) else {
            errorMessage = BoxImStrings.Auth.usernameRuleText
            return
        }

        guard !password.isEmpty else {
            errorMessage = BoxImStrings.Auth.pleaseInputPassword
            return
        }

        guard InputValidator.isValidPasswordLength(password) else {
            errorMessage = BoxImStrings.Auth.passwordRuleText
            return
        }

        if mode == "username" {
            guard !confirmPassword.isEmpty else {
                errorMessage = BoxImStrings.Auth.pleaseInputConfirmPassword
                return
            }
            guard password == confirmPassword else {
                errorMessage = BoxImStrings.Auth.passwordNotMatch
                return
            }
        }

        guard isAgree else {
            errorMessage = BoxImStrings.Auth.pleaseAgreeProtocol
            return
        }

        isLoading = true

        let request = RegisterRequest(
            userName: userName,
            password: password,
            mode: mode,
            phone: mode == "phone" ? phone : nil,
            email: mode == "email" ? email : nil,
            code: mode == "username" ? nil : code,
            confirmPassword: mode == "username" ? confirmPassword : nil
        )

        NetworkService.shared.requestPublisher(BoxIMAPI.register(request))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    self?.successMessage = String(format: L("register_success"), L("app_name"))
                    self?.login()
                }
            )
            .store(in: &cancellables)
    }

    private func login() {
        NetworkService.shared.requestPublisher(BoxIMAPI.login(userName: userName, password: password, terminal: 1))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { (loginInfo: LoginResponse) in
                    TokenManager.shared.saveTokens(loginInfo)
                    NotificationCenter.default.post(name: NSNotification.Name("UserDidLogin"), object: nil)
                }
            )
            .store(in: &cancellables)
    }
}
