import UIKit
import Photos
import ZLPhotoBrowser

/// SwiftUI 桥接层：封装 ZLPhotoBrowser 调用，提供统一的图片/视频/相机/头像选择 API
final class ZLPhotoPickerHelper {

    // - 选择图片

    static func pickImages(
        maxCount: Int = 9,
        allowCamera: Bool = true,
        allowEdit: Bool = true,
        completion: @escaping ([UIImage]) -> Void
    ) {
        guard let vc = topViewController() else { return }

        let config = ZLPhotoConfiguration.default()
        config.maxSelectCount = maxCount
        config.allowSelectImage = true
        config.allowSelectVideo = false
        config.allowSelectGif = true
        config.allowSelectLivePhoto = false
        config.allowTakePhotoInLibrary = allowCamera
        config.allowEditImage = allowEdit
        config.showSelectedIndex = true

        let picker = ZLPhotoPicker()
        picker.selectImageBlock = { results, _ in
            let images = results.map { $0.image }
            completion(images)
        }
        picker.cancelBlock = { }
        picker.showPhotoLibrary(sender: vc)
    }

    // - 选择视频

    static func pickVideo(
        maxDuration: Int = 120,
        completion: @escaping (PHAsset) -> Void
    ) {
        guard let vc = topViewController() else { return }

        let config = ZLPhotoConfiguration.default()
        config.maxSelectCount = 1
        config.allowSelectImage = false
        config.allowSelectVideo = true
        config.maxSelectVideoDuration = maxDuration
        config.allowEditVideo = false
        // 与相册选图一致：在缩略图界面显示相机入口；仅视频时由 ZL 走录像
        config.allowTakePhotoInLibrary = true
        config.cameraConfiguration.maxRecordDuration = maxDuration

        let picker = ZLPhotoPicker()
        picker.selectImageBlock = { results, _ in
            guard let asset = results.first?.asset else { return }
            completion(asset)
        }
        picker.cancelBlock = { }
        picker.showPhotoLibrary(sender: vc)
    }

    // - 打开相机拍照

    static func openCamera(completion: @escaping (UIImage) -> Void) {
        guard let vc = topViewController() else { return }

        let config = ZLPhotoConfiguration.default()
        config.allowSelectImage = true
        config.allowSelectVideo = false
        config.allowEditImage = false

        let camera = ZLCustomCamera()
        camera.takeDoneBlock = { image, _ in
            vc.dismiss(animated: true)
            if let image = image {
                completion(image)
            }
        }
        camera.cancelBlock = {
            vc.dismiss(animated: true)
        }
        vc.showDetailViewController(camera, sender: nil)
    }

    // - 选择头像

    static func pickAvatar(completion: @escaping (UIImage) -> Void) {
        guard let vc = topViewController() else { return }

        let config = ZLPhotoConfiguration.default()
        config.maxSelectCount = 1
        config.allowSelectImage = true
        config.allowSelectVideo = false
        config.allowSelectGif = false
        config.allowSelectLivePhoto = false
        config.allowTakePhotoInLibrary = true
        config.allowEditImage = true
        config.editAfterSelectThumbnailImage = true
        config.showSelectedIndex = false

        let editConfig = ZLEditImageConfiguration()
        editConfig.tools([.clip])
        editConfig.clipRatios([.wh1x1])
        editConfig.showClipDirectlyIfOnlyHasClipTool = true
        config.editImageConfiguration = editConfig

        let picker = ZLPhotoPicker()
        picker.selectImageBlock = { results, _ in
            guard let image = results.first?.image else { return }
            completion(image)
        }
        picker.cancelBlock = { }
        picker.showPhotoLibrary(sender: vc)
    }

    // - 获取当前最顶层 ViewController

    private static func topViewController() -> UIViewController? {
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }),
              let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController
        else { return nil }

        var top = root
        while let presented = top.presentedViewController {
            top = presented
        }
        return top
    }
}
