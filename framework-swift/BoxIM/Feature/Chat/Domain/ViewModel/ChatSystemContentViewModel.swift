// Feature/Chat/Domain/ViewModel/ChatSystemContentViewModel.swift

import Foundation
import Combine

/// 系统消息详情 ViewModel
@MainActor
final class ChatSystemContentViewModel: ObservableObject {
    @Published var isLoading = true
    @Published var contentType: Int = 0 // 0: 富文本, 1: 外部链接


    @Published var richText: String? = nil
    @Published var externLink: String? = nil
    
    private let networkService: NetworkService
    private var cancellables = Set<AnyCancellable>()
    
    init(networkService: NetworkService) {
        self.networkService = networkService
    }
    
    /// 加载系统消息内容
    func loadContent(messageId: Int64) {
        isLoading = true
        
        networkService.requestPublisher(BoxIMAPI.getSystemMessageContent(messageId: messageId))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        #if DEBUG
                        print("[ChatSystemContentViewModel] Load content error: \(error)")
                        #endif
                    }
                },
                receiveValue: { [weak self] (response: SystemMessageContentResponse) in
                    guard let self = self else { return }
                    
                    // 解码 Base64 富文本
                    let decodedRichText: String?
                    if let richText = response.richText, !richText.isEmpty {
                        if let data = Data(base64Encoded: richText),
                           let decoded = String(data: data, encoding: .utf8) {
                            decodedRichText = decoded
                        } else {
                            decodedRichText = richText
                        }
                    } else {
                        decodedRichText = nil
                    }
                    
                    self.contentType = response.contentType
                    self.richText = decodedRichText
                    self.externLink = response.externLink
                    self.isLoading = false
                }
            )
            .store(in: &cancellables)
    }
}
