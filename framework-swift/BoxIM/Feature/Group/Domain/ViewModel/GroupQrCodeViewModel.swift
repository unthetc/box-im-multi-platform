// Feature/Group/Domain/ViewModel/GroupQrCodeViewModel.swift

import Foundation
import Combine
import UIKit
import CoreImage

@MainActor
final class GroupQrCodeViewModel: ObservableObject {
    @Published var groupInfo: GroupEntity?
    @Published var qrCodeImage: UIImage?

    private let groupRepository: GroupRepository
    private let networkService: NetworkService
    private var cancellables = Set<AnyCancellable>()

    init() {
        groupRepository = AppContainer.shared.resolve(GroupRepository.self)!
        networkService = NetworkService.shared
    }

    func loadGroupInfo(groupId: Int64) {
        do {
            if let group = try groupRepository.getGroupById(groupId) {
                self.groupInfo = group
                self.generateQRCode(for: groupId)
            }
        } catch {
            #if DEBUG
            print("[GroupQrCodeViewModel] Load group info error: \(error)")
            #endif
        }
    }

    private func generateQRCode(for groupId: Int64) {
        networkService.requestPublisher(BoxIMAPI.generateGroupQrcodeToken(groupId: groupId))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    #if DEBUG
                    if case .failure(let error) = completion {
                        print("[GroupQrCodeViewModel] generateGroupQrcodeToken failed: \(error)")
                    }
                    #endif
                },
                receiveValue: { [weak self] (token: BizTokenResponse) in
                    guard let self = self else { return }
                    let expiredInString = token.expiredIn.map { String($0) } ?? ""
                    let qrContent =
                        "\(Config.scanURL)?scan=1&groupId=\(groupId)&token=\(token.token)&tokenType=\(token.type)&expiredIn=\(expiredInString)"

                    let context = CIContext()
                    let filter = CIFilter.qrCodeGenerator()
                    filter.message = Data(qrContent.utf8)
                    filter.correctionLevel = "M"

                    if let outputImage = filter.outputImage {
                        let transform = CGAffineTransform(scaleX: 10, y: 10)
                        let scaledImage = outputImage.transformed(by: transform)
                        if let cgImage = context.createCGImage(scaledImage, from: scaledImage.extent) {
                            self.qrCodeImage = UIImage(cgImage: cgImage)
                        }
                    }
                }
            )
            .store(in: &cancellables)
    }
}
