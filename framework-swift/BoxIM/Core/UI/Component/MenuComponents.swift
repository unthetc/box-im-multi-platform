// Core/UI/Component/MenuComponents.swift

import SwiftUI

// - Menu Group

/// 菜单组容器
struct MenuGroup<Content: View>: View {
    let content: Content
    
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    
    var body: some View {
        VStack(spacing: 0) {
            content
        }
        .background(Color.white)
        .cornerRadius(12)
    }
}

// - Arrow Menu Item

/// 带箭头的菜单项
struct ArrowMenuItem: View {
    var icon: String? = nil
    var iconColor: Color = .blue
    let title: String
    var subtitle: String? = nil // 用于显示值


    var value: String? = nil // 兼容旧版本，等


    var showDivider: Bool = true
    var action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                // 图标
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 20))
                        .foregroundColor(iconColor)
                        .frame(width: 28, height: 28)
                }
                
                // 标题
                Text(title)
                    .font(.system(size: 16))
                    .foregroundColor(.primary)
                
                Spacer()
                
                // 副标题/值
                if let subtitle = subtitle ?? value, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                }
                
                // 箭头
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.gray.opacity(0.5))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Color.white)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        
        if showDivider {
            Divider()
                .padding(.leading, icon != nil ? 56 : 16)
        }
    }
}

// - Button Menu Item

/// 按钮菜单项
struct ButtonMenuItem: View {
    let title: String
    var isDestructive: Bool = false
    var action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Spacer()
                Text(title)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(isDestructive ? .red : .blue)
                Spacer()
            }
            .padding(.vertical, 14)
            .background(Color.white)
            .contentShape(Rectangle()) // 确保整个按钮区域可点击


        }
        .buttonStyle(.plain)
    }
}

// - Switch Menu Item

/// 带开关的菜单项
struct SwitchMenuItem: View {
    let icon: String
    let iconColor: Color
    let title: String
    @Binding var isOn: Bool
    var showDivider: Bool = true
    
    var body: some View {
        HStack(spacing: 12) {
            // 图标
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(iconColor)
                .frame(width: 28, height: 28)
            
            // 标题
            Text(title)
                .font(.system(size: 16))
                .foregroundColor(.primary)
            
            Spacer()
            
            // 开关
            Toggle("", isOn: $isOn)
                .labelsHidden()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.white)
        
        if showDivider {
            Divider()
                .padding(.leading, 56)
        }
    }
}

// - User Info Card

/// 用户信息卡片
struct UserInfoCard: View {
    let nickName: String
    let userName: String
    let headImage: String?
    let signature: String?
    var onCardTap: () -> Void
    var onQrCodeTap: () -> Void
    
    var body: some View {
        Button(action: onCardTap) {
            HStack(spacing: 16) {
                // 头像
                CircleAvatarView(url: headImage, size: 70, placeholder: .person)
                
                // 用户信息
                VStack(alignment: .leading, spacing: 4) {
                    Text(nickName)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.primary)
                    
                    Text(BoxImStrings.localized("menu_username", userName))
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                    
                    if let signature = signature, !signature.isEmpty {
                        Text(signature)
                            .font(.system(size: 13))
                            .foregroundColor(.gray)
                            .lineLimit(1)
                    }
                }
                
                Spacer()
                
                // 二维码和箭头
                HStack(spacing: 12) {
                    Button(action: onQrCodeTap) {
                        Image(systemName: "qrcode")
                            .font(.system(size: 20))
                            .foregroundColor(.gray)
                    }
                    
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.gray.opacity(0.5))
                }
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }
}


/// 统一头像组件
/// 头像组件
/// - 列表项：圆角矩形
/// - 个人中心：圆形
struct Avatar: View {
    let url: String?
    let name: String?
    var size: CGFloat = 50
    var isGroup: Bool = false
    var isCircular: Bool = false // 是否使用圆形


    
    var body: some View {
        AsyncImage(url: URL(string: url ?? "")) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            case .failure, .empty:
                // 默认头像
                ZStack {
                    if isCircular {
                        Circle()
                            .fill(Color.gray.opacity(0.2))
                    } else {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.gray.opacity(0.2))
                    }
                    
                    if let name = name, !name.isEmpty {
                        Text(String(name.prefix(1)))
                            .font(.system(size: size * 0.4, weight: .medium))
                            .foregroundColor(.gray)
                    } else {
                        Image(systemName: isGroup ? "person.3.fill" : "person.fill")
                            .font(.system(size: size * 0.4))
                            .foregroundColor(.gray)
                    }
                }
            @unknown default:
                EmptyView()
            }
        }
        .frame(width: size, height: size)
        .clipShape(isCircular ? AnyShape(Circle()) : AnyShape(RoundedRectangle(cornerRadius: 6)))
    }
}

// - Shape Type Erasure

struct AnyShape: Shape {
    private let _path: (CGRect) -> Path
    
    init<S: Shape>(_ shape: S) {
        _path = shape.path(in:)
    }
    
    func path(in rect: CGRect) -> Path {
        return _path(rect)
    }
}
