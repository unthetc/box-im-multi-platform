// Feature/Friend/Domain/ViewModel/FriendRequestViewModel.swift

import Foundation
import Combine

@MainActor
final class FriendRequestViewModel: ObservableObject {
    @Published var receivedRequests: [FriendRequestEntity] = []
    @Published var sentRequests: [FriendRequestEntity] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var processingRequestIds: Set<Int64> = []

    private let networkService = NetworkService.shared
    private let tokenManager = TokenManager.shared
    private let friendRepository: FriendRepository
    private var cancellables = Set<AnyCancellable>()

    init() {
        self.friendRepository = AppContainer.shared.resolve(FriendRepository.self)!
    }

    private var currentUserId: Int64 {
        tokenManager.userId ?? 0
    }

    func loadRequests() {
        isLoading = true

        networkService.requestPublisher(BoxIMAPI.getFriendRequests)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] (requests: [FriendRequestListItemResponse]) in
                    guard let self = self else { return }

                    var received: [FriendRequestEntity] = []
                    var sent: [FriendRequestEntity] = []

                    for (index, response) in requests.enumerated() {
                        let entity = FriendRequestEntity()
                        entity.id = response.id ?? Int64(index + 1) * -1
                        entity.sendId = response.sendId
                        entity.recvId = response.receiveId
                        entity.sendNickName = response.sendNickName ?? ""
                        entity.sendHeadImage = response.sendHeadImage
                        entity.recvNickName = response.recvNickName
                        entity.recvHeadImage = response.recvHeadImage
                        entity.remark = response.message
                        entity.status = response.status
                        entity.createTime = response.createTime ?? 0
                        entity.ownerId = self.currentUserId

                        if response.receiveId == self.currentUserId {
                            received.append(entity)
                        } else if response.sendId == self.currentUserId {
                            sent.append(entity)
                        }
                    }

                    self.receivedRequests = received
                    self.sentRequests = sent
                }
            )
            .store(in: &cancellables)
    }

    func refresh() async {
        loadRequests()
    }

    func acceptRequest(_ request: FriendRequestEntity) {
        let requestId = request.id
        guard !processingRequestIds.contains(requestId) else { return }
        processingRequestIds.insert(requestId)

        networkService.requestPublisher(BoxIMAPI.acceptFriendRequest(requestId: requestId))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.processingRequestIds.remove(requestId)
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    guard let self = self else { return }
                    if let index = self.receivedRequests.firstIndex(where: { $0.id == requestId }) {
                        self.receivedRequests[index].status = 2
                        let updated = self.receivedRequests
                        self.receivedRequests = updated
                    }
                    self.friendRepository.loadFriends()
                        .receive(on: DispatchQueue.main)
                        .sink(
                            receiveCompletion: { _ in },
                            receiveValue: { _ in
                                if let globalStateManager = AppContainer.shared.resolve(GlobalStateManager.self) {
                                    globalStateManager.notifyRefreshFriends()
                                }
                            }
                        )
                        .store(in: &self.cancellables)
                }
            )
            .store(in: &cancellables)
    }

    func rejectRequest(_ request: FriendRequestEntity) {
        let requestId = request.id
        guard !processingRequestIds.contains(requestId) else { return }
        processingRequestIds.insert(requestId)

        networkService.requestPublisher(BoxIMAPI.rejectFriendRequest(requestId: requestId))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.processingRequestIds.remove(requestId)
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    guard let self = self else { return }
                    if let index = self.receivedRequests.firstIndex(where: { $0.id == requestId }) {
                        self.receivedRequests[index].status = 3
                        let updated = self.receivedRequests
                        self.receivedRequests = updated
                    }
                }
            )
            .store(in: &cancellables)
    }

    func recallRequest(_ request: FriendRequestEntity) {
        let requestId = request.id
        guard !processingRequestIds.contains(requestId) else { return }
        processingRequestIds.insert(requestId)

        networkService.requestPublisher(BoxIMAPI.recallFriendRequest(requestId: requestId))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.processingRequestIds.remove(requestId)
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    self?.sentRequests.removeAll { $0.id == requestId }
                }
            )
            .store(in: &cancellables)
    }
}

/// 好友申请列表接口单项
struct FriendRequestListItemResponse: Codable {
    let id: Int64?
    let sendId: Int64
    let recvId: Int64
    let sendNickName: String?
    let sendHeadImage: String?
    let recvNickName: String?
    let recvHeadImage: String?
    let remark: String?
    let status: Int
    let applyTime: String?

    enum CodingKeys: String, CodingKey {
        case id
        case sendId
        case recvId
        case sendNickName
        case sendHeadImage
        case recvNickName
        case recvHeadImage
        case remark
        case status
        case applyTime
    }

    var receiveId: Int64 { recvId }
    var message: String? { remark }
    var createTime: Int64? {
        guard let applyTime = applyTime else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: applyTime) {
            return Int64(date.timeIntervalSince1970 * 1000)
        }
        return nil
    }
}
