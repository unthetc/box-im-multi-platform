// Feature/Profile/Domain/ViewModel/ProfileEditViewModel.swift

import Foundation
import Combine
import UIKit

@MainActor
final class ProfileEditViewModel: ObservableObject {
    @Published var nickName: String = ""
    @Published var userName: String = ""
    @Published var headImage: String = ""
    @Published var sex: Int = 0
    @Published var signature: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var phone: String?
    @Published var email: String?
    @Published var authStatus: Int = 0
    @Published var companyName: String?
    @Published var type: Int = 1
    @Published var status: Int = 0
    @Published var isBanned: Bool = false
    @Published var reason: String?
    @Published var isManualApprove: Bool = false
    @Published var isAudioTip: Bool = false
    @Published var online: Bool? = nil

    private let networkService = NetworkService.shared
    private let uploadManager = FileUploadManager.shared
    private var userId: Int64 = 0
    private var cancellables = Set<AnyCancellable>()

    func loadUserInfo() {
        isLoading = true

        networkService.requestPublisher(BoxIMAPI.getUserInfo)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] (user: UserInfo) in
                    self?.userId = user.id
                    self?.nickName = user.nickName ?? ""
                    self?.userName = user.userName
                    self?.headImage = user.headImage ?? ""
                    self?.sex = user.sex ?? 0
                    self?.signature = user.signature ?? ""
                    self?.phone = user.phone
                    self?.email = user.email
                    self?.authStatus = user.authStatus ?? (user.isRealName == true ? 2 : 0)
                    self?.companyName = user.companyName
                    self?.type = user.type ?? 1
                    self?.status = user.status ?? 0
                    self?.isBanned = user.isBanned ?? false
                    self?.reason = nil
                    self?.isManualApprove = user.manualApprove ?? false
                    self?.isAudioTip = user.audioTip ?? false
                    self?.online = user.online
                }
            )
            .store(in: &cancellables)
    }

    func saveProfile(completion: @escaping () -> Void) {
        guard InputValidator.isWithinTrimmedRange(
            nickName,
            minLength: InputConstraints.nickNameMin,
            maxLength: InputConstraints.nickNameMax
        ) else {
            errorMessage = BoxImStrings.FormInput.profileNicknameRangeError
            return
        }
        guard InputValidator.isWithinTrimmedMax(signature, maxLength: InputConstraints.signatureMax) else {
            errorMessage = BoxImStrings.FormInput.profileSignatureMaxError
            return
        }

        isLoading = true

        let request = UpdateUserRequest(
            id: userId,
            userName: userName,
            nickName: nickName.isEmpty ? nil : nickName,
            headImage: headImage.isEmpty ? nil : headImage,
            headImageThumb: nil,
            sex: sex,
            signature: signature.isEmpty ? nil : signature,
            phone: phone,
            email: email,
            companyName: companyName,
            type: type,
            isBanned: isBanned,
            reason: reason,
            isManualApprove: isManualApprove,
            isAudioTip: isAudioTip,
            status: status,
            authStatus: authStatus,
            online: online
        )

        networkService.requestPublisher(BoxIMAPI.updateUserInfo(request))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] result in
                    self?.isLoading = false
                    if case .failure(let error) = result {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { (_: EmptyResponse) in
                    GlobalStateManager.shared.notifyRefreshUserInfo()
                    GlobalStateManager.shared.notifyRefreshChats()
                    completion()
                }
            )
            .store(in: &cancellables)
    }

    func uploadAvatar(_ image: UIImage) {
        isLoading = true

        uploadManager.uploadImage(
            image: image,
            isPermanent: true,
            thumbSize: 200
        )
        .receive(on: DispatchQueue.main)
        .sink(
            receiveCompletion: { [weak self] (completion: Subscribers.Completion<Error>) in
                self?.isLoading = false
                if case .failure(let error) = completion {
                    self?.errorMessage = error.localizedDescription
                }
            },
            receiveValue: { [weak self] (response: FileUploadResponse) in
                self?.headImage = response.effectiveUrl
            }
        )
        .store(in: &cancellables)
    }

    var authStatusText: String {
        switch authStatus {
        case 0:
            return L("profile_unverified")
        case 1:
            return L("profile_pending")
        case 2:
            return L("profile_verified")
        case 3:
            return L("profile_failed")
        default:
            return L("profile_unverified")
        }
    }
}
