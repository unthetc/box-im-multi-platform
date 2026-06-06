// Feature/Auth/Domain/ViewModel/QrLoginConfirmViewModel.swift

import Foundation
import Combine

@MainActor
final class QrLoginConfirmViewModel: ObservableObject {
    @Published var qrCode: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var loginSuccess: Bool = false

    private var cancellables = Set<AnyCancellable>()

    func setQrCode(_ qrCode: String) {
        self.qrCode = qrCode
    }

    func confirmLogin() {
        guard !qrCode.isEmpty else {
            errorMessage = L("error_qrcode_invalid")
            return
        }

        isLoading = true

        let request = QrLoginRequest(qrCode: qrCode)

        NetworkService.shared.requestPublisher(BoxIMAPI.confirmQrLogin(request))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = String(format: L("error_login_failed_with_reason"), error.localizedDescription)
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    self?.isLoading = false
                    self?.loginSuccess = true
                }
            )
            .store(in: &cancellables)
    }

    func cancelLogin(completion: @escaping () -> Void) {
        guard !qrCode.isEmpty else {
            completion()
            return
        }

        let request = QrLoginRequest(qrCode: qrCode)

        NetworkService.shared.requestPublisher(BoxIMAPI.cancelQrLogin(request))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { (_: Subscribers.Completion<Error>) in
                    completion()
                },
                receiveValue: { (_: EmptyResponse) in
                    completion()
                }
            )
            .store(in: &cancellables)
    }

    func clearError() {
        errorMessage = nil
    }
}
