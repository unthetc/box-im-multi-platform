// Feature/Profile/Domain/ViewModel/ComplaintInitiateViewModel.swift

import Foundation
import Combine
import UIKit

// - Complaint Initiate ViewModel

@MainActor
final class ComplaintInitiateViewModel: ObservableObject {
    @Published var selectedType: Int = 0
    @Published var content: String = ""
    @Published var images: [ComplaintImageItem] = []
    @Published var isSubmitting: Bool = false
    @Published var isSubmitted: Bool = false
    @Published var errorMessage: String?
    
    let maxUploadSize: Int = 9
    
    var selectedTypeName: String {
        ComplaintType.allCases.first { $0.rawValue == selectedType }?.name ?? L("complaint_select")
    }
    
    var remainingUploadCount: Int {
        max(0, maxUploadSize - images.count)
    }
    
    private let targetType: Int
    private let targetId: Int64
    private let targetName: String
    private let fileUploadManager: FileUploadManager
    private var maxImageId: Int = 1
    private var cancellables = Set<AnyCancellable>()
    
    init(
        targetType: Int,
        targetId: Int64,
        targetName: String,
        fileUploadManager: FileUploadManager
    ) {
        self.targetType = targetType
        self.targetId = targetId
        self.targetName = targetName
        self.fileUploadManager = fileUploadManager
    }
    
    func uploadImage(image: UIImage) {
        let id = maxImageId
        maxImageId += 1
        
        let imageItem = ComplaintImageItem(
            id: id,
            originUrl: "",
            thumbUrl: "",
            status: .uploading
        )
        images.append(imageItem)
        
        fileUploadManager.uploadImage(image: image, isPermanent: true, thumbSize: 200)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    guard let self = self else { return }
                    if let index = self.images.firstIndex(where: { $0.id == id }) {
                        if case .failure = completion {
                            self.images[index].status = .failed
                        }
                    }
                },
                receiveValue: { [weak self] response in
                    guard let self = self else { return }
                    if let index = self.images.firstIndex(where: { $0.id == id }) {
                        self.images[index].originUrl = response.originUrl ?? response.url ?? ""
                        self.images[index].thumbUrl = response.thumbUrl ?? response.originUrl ?? response.url ?? ""
                        self.images[index].status = .success
                    }
                }
            )
            .store(in: &cancellables)
    }
    
    func removeImage(_ image: ComplaintImageItem) {
        images.removeAll { $0.id == image.id }
    }
    
    func submit(completion: @escaping () -> Void) {
        guard selectedType > 0 else {
            errorMessage = L("complaint_input_reason")
            return
        }
        
        guard !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = L("complaint_input_content")
            return
        }

        guard InputValidator.isWithinTrimmedMax(content, maxLength: InputConstraints.complaintContentMax) else {
            errorMessage = BoxImStrings.Auth.inputRuleMaxChars(InputConstraints.complaintContentMax)
            return
        }

        // 检查是否有正在上传的图片
        if images.contains(where: { $0.status == .uploading }) {
            errorMessage = L("error_wait_upload")
            return
        }
        
        isSubmitting = true
        
        // 构建图片列表
        let complaintImages = images
            .filter { $0.status == .success }
            .map { ComplaintImage(originUrl: $0.originUrl, thumbUrl: $0.thumbUrl) }
        
        // 提交投诉
        let request = ComplaintRequest(
            targetType: targetType,
            targetId: targetId,
            targetName: targetName,
            type: selectedType,
            content: content,
            images: complaintImages
        )
        
        NetworkService.shared.requestPublisher(BoxIMAPI.submitComplaint(request))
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
                    self?.isSubmitted = true
                    completion()
                }
            )
            .store(in: &cancellables)
    }
    
    func clearError() {
        errorMessage = nil
    }
}
