// Feature/Profile/Domain/ViewModel/ChangePasswordViewModel.swift

import Foundation
import Combine

// - Change Password ViewModel

@MainActor
final class ChangePasswordViewModel: ObservableObject {
    @Published var oldPassword: String = ""
    @Published var newPassword: String = ""
    @Published var confirmPassword: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    private var cancellables = Set<AnyCancellable>()
    
    func changePassword(completion: @escaping () -> Void) {
        guard !oldPassword.isEmpty else {
            errorMessage = L("label_input_old_password")
            return
        }
        
        guard newPassword.count >= 6 else {
            errorMessage = L("password_too_short")
            return
        }
        
        guard newPassword == confirmPassword else {
            errorMessage = L("label_password_not_match")
            return
        }
        
        guard newPassword != oldPassword else {
            errorMessage = L("label_password_same")
            return
        }
        
        isLoading = true
        
        // 调用修改密码 API
        let request = ChangePasswordRequest(
            oldPassword: oldPassword,
            newPassword: newPassword,
            confirmPassword: confirmPassword
        )
        
        NetworkService.shared.requestPublisher(BoxIMAPI.changePassword(request))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = String(format: L("error_change_password_failed_with_reason"), error.localizedDescription)
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    self?.isLoading = false
                    // 修改成功，延迟返回
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                        completion()
                    }
                }
            )
            .store(in: &cancellables)
    }
}
