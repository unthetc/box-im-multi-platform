// Feature/Friend/Domain/ViewModel/AddFriendViewModel.swift

import Foundation
import Combine

@MainActor
final class AddFriendViewModel: ObservableObject {
    @Published var searchText: String = ""
    @Published var searchResults: [SearchUserResult] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let networkService = NetworkService.shared
    private let friendRepository: FriendRepository
    private var cancellables = Set<AnyCancellable>()
    private var friendIds: Set<Int64> = []

    init() {
        self.friendRepository = AppContainer.shared.resolve(FriendRepository.self)!
        loadFriendIds()
    }

    private func loadFriendIds() {
        friendRepository.observeFriends()
            .sink { [weak self] friends in
                self?.friendIds = Set(friends.map { $0.id })
                #if DEBUG
                print("[AddFriendViewModel] 好友 ID 列表更新: \(self?.friendIds.count ?? 0) 个")
                #endif
            }
            .store(in: &cancellables)
    }

    func refreshFriendIds() {
        friendRepository.observeFriends()
            .first()
            .sink { [weak self] friends in
                self?.friendIds = Set(friends.map { $0.id })
            }
            .store(in: &cancellables)
    }

    func isFriend(_ userId: Int64) -> Bool {
        friendIds.contains(userId)
    }

    func search() {
        guard !searchText.isEmpty else { return }

        isLoading = true
        errorMessage = nil

        networkService.requestPublisher(BoxIMAPI.searchUser(keyword: searchText))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] (users: [SearchUserResult]) in
                    self?.searchResults = users
                }
            )
            .store(in: &cancellables)
    }
}
