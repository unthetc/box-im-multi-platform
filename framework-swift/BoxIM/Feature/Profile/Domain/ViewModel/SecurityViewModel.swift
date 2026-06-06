// Feature/Profile/Domain/ViewModel/SecurityViewModel.swift

import Foundation
import Combine

@MainActor
final class SecurityViewModel: ObservableObject {
    @Published var maskedPhone: String?
    @Published var maskedEmail: String?
    @Published var showDeleteAccountAlert = false
    
    private let networkService = NetworkService.shared
    private var cancellables = Set<AnyCancellable>()
    
    func loadUserInfo() {
        networkService.requestPublisher(BoxIMAPI.getUserInfo)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { _ in },
                receiveValue: { [weak self] (user: UserInfo) in
                    if let phone = user.phone, !phone.isEmpty {
                        self?.maskedPhone = self?.maskPhone(phone)
                    }
                    if let email = user.email, !email.isEmpty {
                        self?.maskedEmail = self?.maskEmail(email)
                    }
                }
            )
            .store(in: &cancellables)
    }
    
    func deleteAccount() {
        networkService.requestPublisher(BoxIMAPI.unregister)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { _ in
                },
                receiveValue: { (_: EmptyResponse) in
                    AppStateManager.shared.logout(clearLocalData: true)
                }
            )
            .store(in: &cancellables)
    }
    
    private func maskPhone(_ phone: String) -> String {
        guard phone.count >= 7 else { return phone }
        let start = phone.prefix(3)
        let end = phone.suffix(4)
        return "\(start)****\(end)"
    }
    
    private func maskEmail(_ email: String) -> String {
        guard let atIndex = email.firstIndex(of: "@") else { return email }
        let prefix = email.prefix(upTo: atIndex)
        let suffix = email.suffix(from: atIndex)
        
        if prefix.count <= 2 {
            return "\(prefix)***\(suffix)"
        } else {
            let visiblePrefix = prefix.prefix(2)
            return "\(visiblePrefix)***\(suffix)"
        }
    }
}
