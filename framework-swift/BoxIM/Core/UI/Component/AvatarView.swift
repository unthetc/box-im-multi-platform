// Core/UI/Component/AvatarView.swift
// 统一头像组件

import SwiftUI
import Kingfisher

// - Avatar Placeholder Type

/// 头像占位类型
enum AvatarPlaceholder {
    case person // 个人头像


    case group // 群组头像


    case system // 系统头像


    case text(String) // 文字占位


    
    var icon: String {
        switch self {
        case .person: return BoxImIcons.User.person
        case .group: return BoxImIcons.Group.group
        case .system: return "bell.fill"
        case .text: return ""
        }
    }
}


/// 统一头像组件
/// 特性
/// - 内存缓存：图片秒显
/// - 磁盘缓存：退出应用后再进入也能快速加载
/// - 下采样根据显示尺寸优化内存占用
/// - 淡入动画：加载完成后平滑显示
struct AvatarView: View {
    let url: String?
    let size: CGFloat
    var cornerRadius: CGFloat = 6
    var placeholder: AvatarPlaceholder = .person
    
    var body: some View {
        avatarContent
    }
    
    @ViewBuilder
    private var avatarContent: some View {
        if let urlString = url, !urlString.isEmpty {
            if let imageUrl = URL(string: urlString) {
                KFImage.url(imageUrl)
                    .placeholder { _ in
                        placeholderView
                    }
                    .onFailure { error in
                        #if DEBUG
                        print("[Avatar]  加载失败: \(urlString), error: \(error.localizedDescription)")
                        #endif
                    }
                    .fade(duration: 0.2)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: size, height: size)
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
                    .background(placeholderView)
            } else {
                // URL 格式无效
                let _ = {
                    #if DEBUG
                    print("[Avatar]  URL 格式无效: \(urlString)")
                    #endif
                }()
                placeholderView
            }
        } else {
            // URL 为空
            let _ = {
                #if DEBUG
                print("[Avatar] ℹ️ URL 为空或 nil")
                #endif
            }()
            placeholderView
        }
    }
    
    private var placeholderView: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(BoxImColors.Background.surfaceVariant)
            
            switch placeholder {
            case .person:
                Image(systemName: BoxImIcons.User.person)
                    .font(.system(size: size * 0.4))
                    .foregroundColor(BoxImColors.Text.hint)
            case .group:
                Image(systemName: BoxImIcons.Group.group)
                    .font(.system(size: size * 0.4))
                    .foregroundColor(BoxImColors.Text.hint)
            case .system:
                Image(systemName: "bell.fill")
                    .font(.system(size: size * 0.4))
                    .foregroundColor(BoxImColors.Text.hint)
            case .text(let text):
                Text(String(text.prefix(1)).uppercased())
                    .font(.system(size: size * 0.4, weight: .semibold))
                    .foregroundColor(BoxImColors.Primary.main)
            }
        }
        .frame(width: size, height: size)
    }
}


/// 圆形头像组件
struct CircleAvatarView: View {
    let url: String?
    let size: CGFloat
    var placeholder: AvatarPlaceholder = .person
    
    private var cardCornerRadius: CGFloat {
        max(6, min(12, size * 0.16))
    }
    
    var body: some View {
        avatarContent
    }
    
    @ViewBuilder
    private var avatarContent: some View {
        if let urlString = url, !urlString.isEmpty, let imageUrl = URL(string: urlString) {
            KFImage.url(imageUrl)
                .placeholder { _ in
                    placeholderView
                }
                .onFailure { error in
                    #if DEBUG
                    print("[Avatar]  Circle加载失败: \(urlString), error: \(error.localizedDescription)")
                    #endif
                }
                .fade(duration: 0.2)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: cardCornerRadius))
                .background(placeholderView)
        } else {
            placeholderView
        }
    }
    
    private var placeholderView: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cardCornerRadius)
                .fill(BoxImColors.Background.surfaceVariant)
            
            switch placeholder {
            case .person:
                Image(systemName: BoxImIcons.User.person)
                    .font(.system(size: size * 0.4))
                    .foregroundColor(BoxImColors.Text.hint)
            case .group:
                Image(systemName: BoxImIcons.Group.group)
                    .font(.system(size: size * 0.4))
                    .foregroundColor(BoxImColors.Text.hint)
            case .system:
                Image(systemName: "bell.fill")
                    .font(.system(size: size * 0.4))
                    .foregroundColor(BoxImColors.Text.hint)
            case .text(let text):
                Text(String(text.prefix(1)).uppercased())
                    .font(.system(size: size * 0.4, weight: .semibold))
                    .foregroundColor(BoxImColors.Primary.main)
            }
        }
        .frame(width: size, height: size)
    }
}

// - Kingfisher Configuration

/// Kingfisher 缓存配置
enum KingfisherConfig {
    
    /// 配置 Kingfisher 缓存策略
    /// 建议在 AppDelegate.didFinishLaunchingWithOptions 中调用
    static func configure() {
        // 内存缓存配置
        ImageCache.default.memoryStorage.config.totalCostLimit = 100 * 1024 * 1024 // 100MB


        ImageCache.default.memoryStorage.config.countLimit = 150 // 最多缓存 150 张图片


        
        // 磁盘缓存配置
        ImageCache.default.diskStorage.config.sizeLimit = 200 * 1024 * 1024 // 200MB


        ImageCache.default.diskStorage.config.expiration = .days(7) // 7天过期


        
        // 下载配置
        KingfisherManager.shared.downloader.downloadTimeout = 15 // 15秒超时


        
        #if DEBUG
        print("[Kingfisher] 缓存配置完成：内存 100MB，磁盘 200MB")
        #endif
    }
    
    /// 清除所有缓存
    static func clearCache(completion: (() -> Void)? = nil) {
        ImageCache.default.clearMemoryCache()
        ImageCache.default.clearDiskCache {
            #if DEBUG
            print("[Kingfisher] 缓存已清除")
            #endif
            completion?()
        }
    }
    
    /// 获取缓存大小
    static func getCacheSize(completion: @escaping (Int64) -> Void) {
        ImageCache.default.calculateDiskStorageSize { result in
            switch result {
            case .success(let size):
                completion(Int64(size))
            case .failure:
                completion(0)
            }
        }
    }
    
    /// 格式化缓存大小为可读字符串
    static func formatCacheSize(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
}


struct AvatarView_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 20) {
            // 圆角矩形头像
            HStack(spacing: 20) {
                AvatarView(url: nil, size: 42, placeholder: .person)
                AvatarView(url: nil, size: 42, placeholder: .group)
                AvatarView(url: nil, size: 42, placeholder: .text("张"))
            }
            
            // 圆形头像
            HStack(spacing: 20) {
                CircleAvatarView(url: nil, size: 60, placeholder: .person)
                CircleAvatarView(url: nil, size: 80, placeholder: .person)
            }
        }
        .padding()
    }
}
