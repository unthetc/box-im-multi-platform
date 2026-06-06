// Feature/Friend/Domain/ViewModel/FriendListViewModel.swift

import Foundation
import Combine
import SwiftUI

/// 好友分组
struct FriendGroup: Identifiable {
    /// 在线好友分组键
    static let onlineSectionKey = "*"

    let key: String // 字母索引，`*` 表示在线好友，`#` 表示特殊字符


    let friends: [FriendEntity]
    
    var id: String { key }

    var isOnlineSection: Bool { key == Self.onlineSectionKey }
}

/// 好友列表 ViewModel
@MainActor
final class FriendListViewModel: ObservableObject {
    @Published var friends: [FriendEntity] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var searchText: String = ""
    @Published var showSearch: Bool = false
    @Published var pendingRequestCount: Int = 0
    @Published var selectedIndex: String? // 选中的索引字母


    
    private let friendRepository: FriendRepository
    private let globalStateManager: GlobalStateManager
    private var cancellables = Set<AnyCancellable>()
    
    init(friendRepository: FriendRepository, globalStateManager: GlobalStateManager) {
        self.friendRepository = friendRepository
        self.globalStateManager = globalStateManager
        
        #if DEBUG
        print("[FriendListViewModel] 初始化")
        #endif
        
        setupObservers()
        loadFriends()
        loadPendingRequestCount()
    }
    
    
    private func setupObservers() {
        // 监听好友列表
        friendRepository.observeFriends()
            .receive(on: DispatchQueue.main)
            .assign(to: &$friends)
        
        // 监听刷新好友列表事件
        // 这里只需要从数据库重新读取，避免重复发起网络请求
        // FriendRequestViewModel 会直接调用 loadFriends
        globalStateManager.refreshFriendsEvent
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                #if DEBUG
                print("[FriendListViewModel] 收到 refreshFriendsEvent，从数据库刷新")
                #endif
                self?.reloadFromDatabase() // 只从数据库刷新，不发网络请求


                self?.loadPendingRequestCount()
            }
            .store(in: &cancellables)
        
        // 监听好友请求计数更新
        // 添加 removeDuplicates 避免重复更新触发 UI 重绘导致导航闪退
        globalStateManager.friendRequestCount
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] count in
                guard let self = self, self.pendingRequestCount != count else { return }
                #if DEBUG
                print("[FriendNav] FriendListViewModel.pendingRequestCount: \(self.pendingRequestCount) -> \(count)")
                #endif
                self.pendingRequestCount = count
            }
            .store(in: &cancellables)
    }
    
    // - Load Pending Requests
    
    func loadPendingRequestCount() {
        pendingRequestCount = friendRepository.getPendingRequestCount()
    }
    
    
    /// 加载好友列表
    func loadFriends() {
        // 防止重复加载
        guard !isLoading else { return }
        
        #if DEBUG
        print("[FriendListViewModel] 开始加载好友列表")
        #endif
        isLoading = true
        friendRepository.loadFriends()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[FriendListViewModel] 加载好友列表失败: \(error)")
                        #endif
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] _ in
                    #if DEBUG
                    print("[FriendListViewModel] 加载好友列表成功")
                    #endif
                    // 不再调用 notifyRefreshFriends，避免循环调用
                    // 直接从数据库读取更新 friends
                    self?.reloadFromDatabase()
                }
            )
            .store(in: &cancellables)
    }
    
    /// 从数据库重新读取好友列表
    private func reloadFromDatabase() {
        friends = friendRepository.getAllFriendsFromDatabase()
        #if DEBUG
        print("[FriendListViewModel] 从数据库重新加载好友: \(friends.count) 条")
        for friend in friends.prefix(5) {
            print("[Avatar] 好友headImage: id=\(friend.id), headImage='\(friend.headImage ?? "nil")'")
        }
        #endif
    }
    
    /// 搜索好友
    var filteredFriends: [FriendEntity] {
        if searchText.isEmpty {
            return friends
        }
        return friendRepository.searchFriends(keyword: searchText)
    }
    
    var groupedFriends: [FriendGroup] {
        if showSearch && !searchText.isEmpty {
            return [FriendGroup(key: L("search_result"), friends: filteredFriends)]
        }

        let source = friends
        let onlineFriends = source
            .filter(\.online)
            .sorted { normalizedSortKey(for: resolvedDisplayName(for: $0)) < normalizedSortKey(for: resolvedDisplayName(for: $1)) }
        let offlineFriends = source.filter { !$0.online }

        var groups: [FriendGroup] = []
        if !onlineFriends.isEmpty {
            groups.append(FriendGroup(key: FriendGroup.onlineSectionKey, friends: onlineFriends))
        }

        var groupMap: [String: [FriendEntity]] = [:]
        for friend in offlineFriends {
            let displayName = resolvedDisplayName(for: friend)
            var letter = firstLetter(of: displayName).uppercased()
            let isFirstLetter = letter.first?.isLetter ?? false
            if !isFirstLetter || !isEnglishLetter(letter) {
                letter = "#"
            }
            groupMap[letter, default: []].append(friend)
        }

        let sortedKeys = groupMap.keys.sorted { a, b in
            if a == "#" { return false }
            if b == "#" { return true }
            return a < b
        }

        for key in sortedKeys {
            guard let groupFriends = groupMap[key] else { continue }
            let sortedFriends = groupFriends.sorted {
                normalizedSortKey(for: resolvedDisplayName(for: $0)) < normalizedSortKey(for: resolvedDisplayName(for: $1))
            }
            groups.append(FriendGroup(key: key, friends: sortedFriends))
        }

        return groups
    }
    
    /// 索引键列表
    var indexKeys: [String] {
        groupedFriends.map { $0.key }
    }
    
    // - Private Helpers
    
    /// 获取字符串的首字母
    private func firstLetter(of text: String) -> String {
        guard let first = text.first else { return "#" }
        
        // 如果是英文字母，直接返回
        if first.isASCII && first.isLetter {
            return String(first).uppercased()
        }
        
        // 中文转拼音
        let mutableString = NSMutableString(string: String(first))
        CFStringTransform(mutableString, nil, kCFStringTransformToLatin, false)
        CFStringTransform(mutableString, nil, kCFStringTransformStripDiacritics, false)
        
        let pinyin = mutableString as String
        if let firstChar = pinyin.first, firstChar.isASCII && firstChar.isLetter {
            return String(firstChar).uppercased()
        }
        
        return "#"
    }
    
    private func resolvedDisplayName(for friend: FriendEntity) -> String {
        let remark = friend.remarkNickName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !remark.isEmpty {
            return remark
        }
        let nickname = friend.nickName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !nickname.isEmpty {
            return nickname
        }
        return String(friend.id)
    }
    
    private func normalizedSortKey(for value: String) -> String {
        let mutable = NSMutableString(string: value) as CFMutableString
        CFStringTransform(mutable, nil, kCFStringTransformToLatin, false)
        CFStringTransform(mutable, nil, kCFStringTransformStripDiacritics, false)
        return (mutable as String).uppercased()
    }
    
    /// 检查是否是英文字母
    private func isEnglishLetter(_ str: String) -> Bool {
        guard let char = str.first else { return false }
        return char >= "A" && char <= "Z"
    }
}
