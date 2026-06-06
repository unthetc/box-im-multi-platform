// Feature/Profile/Domain/ViewModel/QrCodeViewModel.swift

import Foundation
import Combine
import UIKit
import Photos
import CoreImage.CIFilterBuiltins

@MainActor
final class QrCodeViewModel: ObservableObject {
    @Published var userInfo: UserInfo?
    @Published var qrCodeImage: UIImage?
    @Published var showSaveSuccessAlert = false
    @Published var showSaveErrorAlert = false
    @Published var saveError: String?
    
    private let networkService = NetworkService.shared
    private var cancellables = Set<AnyCancellable>()
    
    func loadUserInfo() {
        networkService.requestPublisher(BoxIMAPI.getUserInfo)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { _ in },
                receiveValue: { [weak self] (user: UserInfo) in
                    self?.userInfo = user
                    self?.generateQRCode(for: user)
                }
            )
            .store(in: &cancellables)
    }
    
    private func generateQRCode(for user: UserInfo) {
        // 生成二维码内容
        let qrContent = "\(Config.scanURL)?scan=1&userId=\(user.id)"
        
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        
        filter.message = Data(qrContent.utf8)
        filter.correctionLevel = "M"
        
        if let outputImage = filter.outputImage {
            // 放大二维码
            let transform = CGAffineTransform(scaleX: 10, y: 10)
            let scaledImage = outputImage.transformed(by: transform)
            
            if let cgImage = context.createCGImage(scaledImage, from: scaledImage.extent) {
                qrCodeImage = UIImage(cgImage: cgImage)
            }
        }
    }
    
    /// 保存二维码到相册
    func saveQrCodeToGallery() {
        guard let qrImage = qrCodeImage else {
            saveError = L("error_qrcode_not_generated")
            showSaveErrorAlert = true
            return
        }
        
        // 请求相册权限
        PHPhotoLibrary.requestAuthorization { [weak self] status in
            guard let self = self else { return }
            
            if status == .authorized || status == .limited {
                // 保存到相册
                PHPhotoLibrary.shared().performChanges({
                    PHAssetChangeRequest.creationRequestForAsset(from: qrImage)
                }) { success, error in
                    DispatchQueue.main.async {
                        if success {
                            self.showSaveSuccessAlert = true
                        } else {
                            self.saveError = error?.localizedDescription ?? L("alert_save_failed")
                            self.showSaveErrorAlert = true
                        }
                    }
                }
            } else {
                DispatchQueue.main.async {
                    self.saveError = L("error_need_album_permission")
                    self.showSaveErrorAlert = true
                }
            }
        }
    }
}
