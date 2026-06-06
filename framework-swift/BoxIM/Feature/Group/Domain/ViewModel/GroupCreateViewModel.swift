// Feature/Group/Domain/ViewModel/GroupCreateViewModel.swift

import Foundation
import Combine
import UIKit

@MainActor
final class GroupCreateViewModel: ObservableObject {
    @Published var groupName: String = ""
    @Published var headImage: String?
    @Published var headImageThumb: String?
    @Published var remarkGroupName: String = ""
    @Published var remarkNickName: String = ""
    @Published var notice: String = ""
    @Published var isLoading = false
    @Published var isUploadingImage = false
    @Published var errorMessage: String?

    private let networkService = NetworkService.shared
    private let uploadManager = FileUploadManager.shared
    private let tokenManager: TokenManager
    private var cancellables = Set<AnyCancellable>()

    var userNickName: String {
        tokenManager.nickName ?? ""
    }

    var canCreate: Bool {
        !groupName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    init() {
        self.tokenManager = AppContainer.shared.resolve(TokenManager.self)!
    }

    func uploadGroupImage(_ image: UIImage) {
        isUploadingImage = true

        uploadManager.uploadImage(
            image: image,
            isPermanent: true,
            thumbSize: 200
        )
        .receive(on: DispatchQueue.main)
        .sink(
            receiveCompletion: { [weak self] (completion: Subscribers.Completion<Error>) in
                self?.isUploadingImage = false
                if case .failure(let error) = completion {
                    self?.errorMessage = error.localizedDescription
                }
            },
            receiveValue: { [weak self] (response: FileUploadResponse) in
                self?.headImage = response.originUrl ?? response.url
                self?.headImageThumb = response.thumbUrl ?? response.url
            }
        )
        .store(in: &cancellables)
    }

    func createGroup(completion: @escaping (Int64) -> Void) {
        guard canCreate else { return }
        guard InputValidator.isWithinTrimmedRange(
            groupName,
            minLength: InputConstraints.groupNameMin,
            maxLength: InputConstraints.groupNameMax
        ) else {
            errorMessage = BoxImStrings.FormInput.groupNameRangeError
            return
        }
        guard InputValidator.isWithinTrimmedMax(remarkGroupName, maxLength: InputConstraints.groupRemarkMax) else {
            errorMessage = BoxImStrings.FormInput.groupRemarkMaxError
            return
        }
        guard InputValidator.isWithinTrimmedMax(remarkNickName, maxLength: InputConstraints.groupNickNameMax) else {
            errorMessage = BoxImStrings.FormInput.groupNickInGroupMaxError
            return
        }
        guard InputValidator.isWithinTrimmedMax(notice, maxLength: InputConstraints.groupNoticeMax) else {
            errorMessage = BoxImStrings.FormInput.groupNoticeMaxError
            return
        }

        isLoading = true
        errorMessage = nil

        guard let groupRepository = AppContainer.shared.resolve(GroupRepository.self) else {
            errorMessage = L("error_system")
            isLoading = false
            return
        }

        groupRepository.createGroup(name: groupName, headImage: headImage, memberIds: [])
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] result in
                    self?.isLoading = false
                    if case .failure(let error) = result {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] (group: GroupEntity) in
                    guard let self = self else { return }
                    let groupId = group.id

                    if let chatRepository = AppContainer.shared.resolve(ChatRepository.self) {
                        chatRepository.openChat(
                            type: "GROUP",
                            targetId: groupId,
                            showName: group.name,
                            headImage: group.headImageThumb ?? group.headImage ?? ""
                        )
                    }

                    groupRepository.syncGroupMembers(groupId: groupId)
                        .sink(receiveCompletion: { _ in }, receiveValue: { _ in })
                        .store(in: &self.cancellables)

                    GlobalStateManager.shared.notifyRefreshGroups()
                    GlobalStateManager.shared.notifyRefreshChats()

                    completion(groupId)
                }
            )
            .store(in: &cancellables)
    }
}
