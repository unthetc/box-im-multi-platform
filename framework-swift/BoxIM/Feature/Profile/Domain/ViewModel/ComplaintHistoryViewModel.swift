// Feature/Profile/Domain/ViewModel/ComplaintHistoryViewModel.swift

import Foundation
import Combine

@MainActor
final class ComplaintHistoryViewModel: ObservableObject {
    @Published var complaints: [ComplaintPageItem] = []
    @Published var isLoading: Bool = false
    @Published var noMoreData: Bool = false
    
    private var currentTab: Int = 0
    private var maxPageId: Int64 = -1
    private var cancellables = Set<AnyCancellable>()
    
    func onTabChange(_ tab: Int) {
        currentTab = tab
        maxPageId = -1
        noMoreData = false
        complaints = []
        loadNextPage()
    }
    
    /// 刷新数据
    func refresh() {
        maxPageId = -1
        noMoreData = false
        complaints = []
        loadNextPage()
    }
    
    func loadNextPage() {
        guard !noMoreData && !isLoading else { return }
        
        isLoading = true
        let status = currentTab + 1

        NetworkService.shared.requestPublisher(BoxIMAPI.getComplaintPage(maxPageId: maxPageId, status: status))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure = completion {
                    }
                },
                receiveValue: { [weak self] (items: [ComplaintPageItem]) in
                    self?.isLoading = false
                    self?.complaints.append(contentsOf: items)
                    self?.noMoreData = items.count < 10
                    if let lastId = items.last?.id {
                        self?.maxPageId = lastId
                    }
                }
            )
            .store(in: &cancellables)
    }
}
