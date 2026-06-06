// Feature/Group/Domain/ViewModel/GroupEditViewModel.swift

import Foundation
import Combine
import UIKit

// - Group Edit ViewModel

@MainActor
final class GroupEditViewModel: ObservableObject {
    @Published var isCreateMode: Bool = false
    @Published var groupId: Int64 = 0
    @Published var name: String = ""
    @Published var headImage: String = ""
    @Published var headImageThumb: String = ""
    @Published var notice: String = ""
    @Published var remarkGroupName: String = ""
    @Published var remarkNickName: String = ""
    @Published var ownerId: Int64 = 0
    @Published var isOwner: Bool = false
    @Published var isLoading: Bool = true
    @Published var isSubmitting: Bool = false
    @Published var isUploading: Bool = false
    @Published var errorMessage: String?
    
    private let groupRepository: GroupRepository
    private let tokenManager: TokenManager
    private let fileUploadManager: FileUploadManager
    private var cancellables = Set<AnyCancellable>()
    
    var canEditName: Bool {
        isCreateMode || isOwner || isManager
    }
    
    var canEditNotice: Bool {
        isCreateMode || isOwner || isManager
    }
    
    var title: String {
        isCreateMode ? BoxImStrings.Group.create : L("group_edit_modify")
    }
    
    private let isManager: Bool
    
    init(
        groupId: Int64?,
        isManager: Bool,
        groupRepository: GroupRepository,
        tokenManager: TokenManager,
        fileUploadManager: FileUploadManager
    ) {
        self.groupRepository = groupRepository
        self.tokenManager = tokenManager
        self.fileUploadManager = fileUploadManager
        self.isManager = isManager
        
        if let groupId = groupId {
            loadGroupInfo(groupId: groupId)
        } else {
            initNewGroup()
        }
    }
    
    private func initNewGroup() {
        isCreateMode = true
        name = L("group_new")
        ownerId = tokenManager.userId ?? 0
        isLoading = false
    }
    
    private func loadGroupInfo(groupId: Int64) {
        isLoading = true
        
        do {
            if let group = try groupRepository.getGroupById(groupId) {
                let currentUserId = tokenManager.userId ?? 0
                self.groupId = group.id
                self.name = group.name
                self.headImage = group.headImage ?? ""
                self.headImageThumb = group.headImage ?? ""
                self.notice = group.notice ?? ""
                self.remarkGroupName = group.remarkGroupName ?? ""
                self.ownerId = group.creatorId
                self.isOwner = group.creatorId == (tokenManager.userId ?? 0)
                // 我在本群的昵称反显：从群成员表中读取当前用户的 remarkNickName/showNickName/nickName
                if let member = try? groupRepository.getGroupMembers(groupId: groupId).first(where: { $0.userId == currentUserId }) {
                    if let remark = member.remarkNickName, !remark.isEmpty {
                        self.remarkNickName = remark
                    } else if let show = member.showNickName, !show.isEmpty {
                        self.remarkNickName = show
                    } else if !member.nickName.isEmpty {
                        self.remarkNickName = member.nickName
                    }
                }
                self.isLoading = false
            }
        } catch {
            errorMessage = L("error_load_group")
            isLoading = false
        }
    }
    
    func uploadImage(image: UIImage) {
        isUploading = true
        
        fileUploadManager.uploadImage(image: image, isPermanent: true, thumbSize: 20)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isUploading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = String(format: L("error_upload_avatar_failed_with_reason"), error.localizedDescription)
                    }
                },
                receiveValue: { [weak self] response in
                    self?.headImage = response.originUrl ?? response.url ?? ""
                    self?.headImageThumb = response.thumbUrl ?? response.originUrl ?? response.url ?? ""
                    self?.isUploading = false
                }
            )
            .store(in: &cancellables)
    }
    
    func submit(completion: @escaping () -> Void) {
        guard !name.isEmpty else {
            errorMessage = L("error_input_group_name")
            return
        }
        guard InputValidator.isWithinTrimmedRange(
            name,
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
        
        isSubmitting = true
        
        if isCreateMode {
            // 创建群聊
            groupRepository.createGroup(name: name, headImage: headImage.isEmpty ? nil : headImage, memberIds: [])
                .receive(on: DispatchQueue.main)
                .sink(
                    receiveCompletion: { [weak self] completion in
                        self?.isSubmitting = false
                        if case .failure(let error) = completion {
                            self?.errorMessage = String(format: L("error_create_group_failed_with_reason"), error.localizedDescription)
                        }
                    },
                    receiveValue: { [weak self] (_: GroupEntity) in
                        self?.isSubmitting = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                            completion()
                        }
                    }
                )
                .store(in: &cancellables)
        } else {
            // 修改群聊
            let request = UpdateGroupRequest(
                id: groupId,
                name: name,
                headImage: headImage.isEmpty ? nil : headImage,
                headImageThumb: headImageThumb.isEmpty ? nil : headImageThumb,
                notice: notice.isEmpty ? nil : notice,
                remarkGroupName: remarkGroupName.isEmpty ? nil : remarkGroupName,
                remarkNickName: remarkNickName.isEmpty ? nil : remarkNickName
            )
            
            NetworkService.shared.requestPublisher(BoxIMAPI.updateGroup(request))
                .receive(on: DispatchQueue.main)
                .sink(
                    receiveCompletion: { [weak self] completion in
                        self?.isSubmitting = false
                        if case .failure(let error) = completion {
                            self?.errorMessage = String(format: L("error_update_group_failed_with_reason"), error.localizedDescription)
                        }
                    },
                    receiveValue: { [weak self] (groupResponse: GroupResponse) in
                        guard let self = self else { return }
                        self.isSubmitting = false
                        
                        do {
                            let groupDAO = BoxImDatabase.shared.groupDAO
                            let ownerId = self.tokenManager.userId ?? 0
                            
                            // 构建更新后的群组实体
                            let entity = GroupEntity()
                            entity.id = groupResponse.id
                            entity.ownerId = ownerId
                            // 优先使用 showGroupName，其次 name
                            entity.name = groupResponse.showGroupName ?? groupResponse.name
                            entity.headImage = groupResponse.headImage
                            entity.headImageThumb = groupResponse.headImageThumb
                            entity.creatorId = groupResponse.ownerId ?? 0
                            entity.notice = groupResponse.notice
                            entity.remarkGroupName = groupResponse.remarkGroupName
                            entity.isDnd = groupResponse.isDnd ?? false
                            entity.isTop = groupResponse.isTop ?? false
                            entity.isMuted = groupResponse.isMuted ?? false
                            entity.isAllMuted = groupResponse.isAllMuted ?? false
                            entity.isAllowInvite = groupResponse.isAllowInvite ?? true
                            entity.isAllowShareCard = groupResponse.isAllowShareCard ?? true
                            entity.quit = groupResponse.quit ?? false
                            entity.dissolve = groupResponse.dissolve ?? false
                            
                            try groupDAO.updateGroup(entity)
                            
                            let chatDAO = BoxImDatabase.shared.chatDAO
                            let chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, entity.id)
                            // 使用 showGroupName，头像优先缩略图
                            try chatDAO.updateChatInfo(
                                chatId,
                                ownerId: ownerId,
                                showName: entity.showGroupName,
                                headImage: entity.headImageThumb ?? entity.headImage
                            )
                            
                            // 触发会话列表刷新
                            GlobalStateManager.shared.notifyRefreshChats()
                            // 触发群列表刷新
                            GlobalStateManager.shared.notifyRefreshGroups()
                            
                        } catch {
                        }
                        
                        // 延迟返回，显示成功提示
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                            completion()
                        }
                    }
                )
                .store(in: &cancellables)
        }
    }
    
    func clearError() {
        errorMessage = nil
    }
}
