// Feature/Profile/Domain/ViewModel/RealNameAuthViewModel.swift

import Foundation
import Combine
import UIKit
// - Real Name Auth ViewModel

@MainActor
final class RealNameAuthViewModel: ObservableObject {
    @Published var authStatus: Int = 0 // 0-未认证 1-待审核 2-已认证 3-认证失败


    @Published var realName: String?
    @Published var idCardNumber: String?
    @Published var idCardFront: String?
    @Published var idCardBack: String?
    @Published var authTime: String?
    @Published var auditTime: String?
    @Published var failReason: String?
    @Published var showForm: Bool = false
    @Published var formRealName: String = ""
    @Published var formIdCardNumber: String = ""
    @Published var formIdCardFront: String?
    @Published var formIdCardBack: String?
    @Published var isLoading: Bool = false
    @Published var isSubmitting: Bool = false
    @Published var errorMessage: String?
    
    private let fileUploadManager = FileUploadManager.shared
    private var cancellables = Set<AnyCancellable>()
    
    func loadAuthInfo() {
        isLoading = true
        
        NetworkService.shared.requestPublisher(BoxIMAPI.getRealNameAuthInfo)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = String(format: L("error_load_auth_info_failed_with_reason"), error.localizedDescription)
                    }
                },
                receiveValue: { [weak self] (response: RealNameAuthInfoResponse) in
                    self?.isLoading = false
                    self?.authStatus = response.authStatus
                    self?.realName = response.realName
                    self?.idCardNumber = response.idCardNumber
                    self?.idCardFront = response.idCardFront
                    self?.idCardBack = response.idCardBack
                    self?.authTime = response.authTime
                    self?.auditTime = response.auditTime
                    self?.failReason = response.failReason
                    self?.showForm = response.authStatus == 0
                    
                    // 初始化表单数据
                    self?.formRealName = response.realName ?? ""
                    self?.formIdCardNumber = response.idCardNumber ?? ""
                    self?.formIdCardFront = response.idCardFront
                    self?.formIdCardBack = response.idCardBack
                }
            )
            .store(in: &cancellables)
    }
    
    func uploadFrontImage(image: UIImage) {
        fileUploadManager.uploadImage(image: image, isPermanent: true, thumbSize: 0)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.errorMessage = String(format: L("error_upload_failed_with_reason"), error.localizedDescription)
                    }
                },
                receiveValue: { [weak self] response in
                    self?.formIdCardFront = response.originUrl ?? response.url ?? ""
                }
            )
            .store(in: &cancellables)
    }
    
    func uploadBackImage(image: UIImage) {
        fileUploadManager.uploadImage(image: image, isPermanent: true, thumbSize: 0)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.errorMessage = String(format: L("error_upload_failed_with_reason"), error.localizedDescription)
                    }
                },
                receiveValue: { [weak self] response in
                    self?.formIdCardBack = response.originUrl ?? response.url ?? ""
                }
            )
            .store(in: &cancellables)
    }
    
    func submit() {
        // 验证表单
        guard !formRealName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = L("realname_input_name")
            return
        }
        
        guard !formIdCardNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = L("realname_input_idcard")
            return
        }
        
        // 验证身份证格式
        let idCardRegex = "^(\\d{15}|\\d{18}|\\d{17}[Xx])$"
        let predicate = NSPredicate(format: "SELF MATCHES %@", idCardRegex)
        guard predicate.evaluate(with: formIdCardNumber) else {
            errorMessage = L("realname_idcard_error")
            return
        }
        
        guard let front = formIdCardFront, !front.isEmpty else {
            errorMessage = L("realname_upload_front")
            return
        }
        
        guard let back = formIdCardBack, !back.isEmpty else {
            errorMessage = L("realname_upload_back")
            return
        }
        
        isSubmitting = true
        
        // 提交认证
        let request = RealNameAuthRequest(
            realName: formRealName,
            idCardNumber: formIdCardNumber,
            idCardFront: front,
            idCardBack: back
        )
        
        NetworkService.shared.requestPublisher(BoxIMAPI.submitRealNameAuth(request))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isSubmitting = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = String(format: L("error_submit_failed_with_reason"), error.localizedDescription)
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    self?.isSubmitting = false
                    self?.showForm = false
                    // 重新加载认证信息
                    self?.loadAuthInfo()
                }
            )
            .store(in: &cancellables)
    }
    
    func clearError() {
        errorMessage = nil
    }
}
