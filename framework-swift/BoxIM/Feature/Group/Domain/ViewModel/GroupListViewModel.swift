// Feature/Group/Domain/ViewModel/GroupListViewModel.swift

import Foundation
import Combine
import SwiftUI

/// 群组列表 ViewModel
@MainActor
final class GroupListViewModel: ObservableObject {
    @Published var groups: [GroupEntity] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var searchText: String = ""
    @Published var showSearch: Bool = false
    
    private let groupRepository: GroupRepository
    private let globalStateManager: GlobalStateManager
    private var cancellables = Set<AnyCancellable>()
    
    init(groupRepository: GroupRepository, globalStateManager: GlobalStateManager) {
        self.groupRepository = groupRepository
        self.globalStateManager = globalStateManager
        
        #if DEBUG
        print("[GroupListViewModel] 初始化")
        #endif
        
        setupObservers()
        loadGroups()
    }
    
    
    private func setupObservers() {
        // 监听群组列表
        groupRepository.observeGroups()
            .receive(on: DispatchQueue.main)
            .assign(to: &$groups)
        
        // observeGroups 已经会在 refreshGroupsEvent 触发时重新查询数据库
    }
    
    
    /// 加载群组列表
    func loadGroups() {
        // 防止重复加载
        guard !isLoading else { return }
        
        #if DEBUG
        print("[GroupListViewModel] 开始加载群组列表")
        #endif
        isLoading = true
        groupRepository.loadGroups()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[GroupListViewModel] 加载群组列表失败: \(error)")
                        #endif
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] _ in
                    #if DEBUG
                    print("[GroupListViewModel] 加载群组列表成功")
                    #endif
                    // 触发刷新事件，让 observeGroups 重新查询数据库
                    self?.globalStateManager.notifyRefreshGroups()
                }
            )
            .store(in: &cancellables)
    }
    
    /// 搜索群组
    var filteredGroups: [GroupEntity] {
        if searchText.isEmpty {
            return groups
        }
        return groupRepository.searchGroups(keyword: searchText)
    }
}
