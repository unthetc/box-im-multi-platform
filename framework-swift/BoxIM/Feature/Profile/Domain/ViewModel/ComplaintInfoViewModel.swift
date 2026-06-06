// Feature/Profile/Domain/ViewModel/ComplaintInfoViewModel.swift

import Foundation
import Combine

@MainActor
final class ComplaintInfoViewModel: ObservableObject {
    @Published var complaint: ComplaintDetailResponse?
    @Published var isLoading: Bool = false

    private let complaintId: Int64
    private var cancellables = Set<AnyCancellable>()

    init(complaintId: Int64) {
        self.complaintId = complaintId
    }

    func loadComplaintInfo() {
        isLoading = true

        NetworkService.shared.requestPublisher(BoxIMAPI.getComplaintDetail(id: complaintId))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure = completion {
                    }
                },
                receiveValue: { [weak self] (response: ComplaintDetailResponse) in
                    self?.isLoading = false
                    self?.complaint = response
                }
            )
            .store(in: &cancellables)
    }
}
