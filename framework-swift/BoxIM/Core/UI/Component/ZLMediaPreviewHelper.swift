import UIKit
import Kingfisher
import ZLPhotoBrowser

/// 聊天媒体预览：统一使用 ZLPhotoBrowser 的预览能力
final class ZLMediaPreviewHelper {
    private init() {}
    
    /// 预览一组媒体，支持图片/视频混合
    /// - urls: 媒体 URL
    /// - startIndex: 初始展示索引
    static func preview(urls: [URL], startIndex: Int = 0) {
        guard !urls.isEmpty, let vc = topViewController() else { return }
        
        let safeIndex = max(0, min(startIndex, urls.count - 1))
        let datas: [Any] = urls
        
        // 常见视频后缀
        let videoSuffixes: Set<String> = [
            "mp4", "mov", "avi", "rmvb", "rm", "flv", "3gp", "wmv", "vob", "dat", "m4v", "f4v", "mkv", "webm"
        ]
        
        let previewVC = ZLImagePreviewController(
            datas: datas,
            index: safeIndex,
            showSelectBtn: false
        ) { url -> ZLURLType in
            let ext = url.pathExtension.lowercased()
            return videoSuffixes.contains(ext) ? .video : .image
        } urlImageLoader: { url, imageView, progress, loadFinish in
            // ZL 预览网络图时由调用方提供加载逻辑；本地 fileURL 交给 KF
            imageView.kf.setImage(with: url) { receivedSize, totalSize in
                guard totalSize > 0 else { return }
                progress(CGFloat(receivedSize) / CGFloat(totalSize))
            } completionHandler: { _ in
                loadFinish()
            }
        }
        
        previewVC.modalPresentationStyle = .fullScreen
        vc.showDetailViewController(previewVC, sender: nil)
    }
    
    /// 预览单个媒体
    static func preview(url: URL) {
        preview(urls: [url], startIndex: 0)
    }
    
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

