// Core/UI/Component/MemberListRow.swift

import SwiftUI

/// 公共成员列表行：头像 + 昵称 + 可选标签/副标题 + 可选右侧区域
struct MemberListRow<Trailing: View>: View {
    let headImage: String?
    let displayName: String
    var subtitle: String? = nil
    var subtitleColor: Color = BoxImColors.Text.secondary
    var nameColor: Color = BoxImColors.Text.primary
    var tags: [(String, Color)] = []
    var showOnline: Bool = false
    var online: Bool = false
    @ViewBuilder let trailing: () -> Trailing
    
    var body: some View {
        HStack(spacing: BoxImDimens.Spacing.md) {
            avatarView
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .center, spacing: BoxImDimens.Spacing.xs) {
                    Text(displayName)
                        .font(.system(size: BoxImDimens.TextSize.md))
                        .foregroundColor(nameColor)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .layoutPriority(0)
                    ForEach(Array(tags.enumerated()), id: \.offset) { _, item in
                        MemberListTagView(text: item.0, color: item.1)
                            .layoutPriority(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let sub = subtitle, !sub.isEmpty {
                    Text(sub)
                        .font(.system(size: BoxImDimens.TextSize.sm))
                        .foregroundColor(subtitleColor)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Spacer()
            trailing()
        }
        .padding(.vertical, BoxImDimens.Spacing.sm)
        .contentShape(Rectangle())
    }
    
    /// 头像
    @ViewBuilder
    private var avatarView: some View {
        let avatar = AvatarView(url: headImage, size: BoxImDimens.Avatar.md, cornerRadius: 6, placeholder: .text(displayName))
        if showOnline {
            ZStack(alignment: .bottomTrailing) {
                avatar
                Circle()
                    .fill(online ? BoxImColors.Online.online : BoxImColors.Online.offline)
                    .frame(width: 12, height: 12)
                    .overlay(Circle().stroke(Color.white, lineWidth: 2))
                    .offset(x: 4, y: 4)
            }
        } else {
            avatar
        }
    }
}

/// 成员行内标签
struct MemberListTagView: View {
    let text: String
    let color: Color
    var body: some View {
        Text(text)
            .font(.system(size: BoxImDimens.TextSize.xs))
            .foregroundColor(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.1))
            .cornerRadius(4)
    }
}

// 无右侧区域时的便捷初始化
extension MemberListRow where Trailing == EmptyView {
    init(headImage: String?, displayName: String, subtitle: String? = nil, subtitleColor: Color = BoxImColors.Text.secondary, nameColor: Color = BoxImColors.Text.primary, tags: [(String, Color)] = [], showOnline: Bool = false, online: Bool = false) {
        self.headImage = headImage
        self.displayName = displayName
        self.subtitle = subtitle
        self.subtitleColor = subtitleColor
        self.nameColor = nameColor
        self.tags = tags
        self.showOnline = showOnline
        self.online = online
        self.trailing = { EmptyView() }
    }
}

extension View {
    func memberListRowInsets() -> some View {
        listRowInsets(EdgeInsets(
            top: 0,
            leading: BoxImDimens.Content.paddingLg,
            bottom: 0,
            trailing: BoxImDimens.Content.paddingLg
        ))
    }
}
