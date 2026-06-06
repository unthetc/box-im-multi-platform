// Core/Common/Utils/AppStoreExperienceHelper.swift

import UIKit

/// 公开版裁剪功能统一提示：引导用户前往应用市场体验完整版
enum AppStoreExperienceHelper {
    static let message = "此功能在完整版客户端中提供，请前往应用市场下载体验"

    static func show() {
        DispatchQueue.main.async {
            guard let window = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .flatMap(\.windows)
                .first(where: { $0.isKeyWindow }),
                let root = window.rootViewController else { return }
            let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "知道了", style: .default))
            var presenter = root
            while let presented = presenter.presentedViewController {
                presenter = presented
            }
            presenter.present(alert, animated: true)
        }
    }
}
