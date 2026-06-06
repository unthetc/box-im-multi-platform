import SwiftUI
import Foundation

/// 统一用户头部卡片
struct UserHeaderCard<TitleAccessory: View, InfoExtra: View, TrailingContent: View>: View {
    let avatarUrl: String?
    let avatarSize: CGFloat
    let title: String
    let subtitle: String?
    let secondarySubtitle: String?
    let signature: String?
    let onCardTap: (() -> Void)?
    @ViewBuilder let titleAccessory: () -> TitleAccessory
    @ViewBuilder let infoExtra: () -> InfoExtra
    @ViewBuilder let trailingContent: () -> TrailingContent

    init(
        avatarUrl: String?,
        avatarSize: CGFloat = BoxImDimens.Avatar.xl,
        title: String,
        subtitle: String? = nil,
        secondarySubtitle: String? = nil,
        signature: String? = nil,
        onCardTap: (() -> Void)? = nil,
        @ViewBuilder titleAccessory: @escaping () -> TitleAccessory,
        @ViewBuilder infoExtra: @escaping () -> InfoExtra,
        @ViewBuilder trailingContent: @escaping () -> TrailingContent
    ) {
        self.avatarUrl = avatarUrl
        self.avatarSize = avatarSize
        self.title = title
        self.subtitle = subtitle
        self.secondarySubtitle = secondarySubtitle
        self.signature = signature
        self.onCardTap = onCardTap
        self.titleAccessory = titleAccessory
        self.infoExtra = infoExtra
        self.trailingContent = trailingContent
    }

    private func previewAvatar() {
        guard
            let avatarUrl,
            !avatarUrl.isEmpty,
            let url = URL(string: avatarUrl)
        else { return }
        
        ZLMediaPreviewHelper.preview(url: url)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                // 左侧：头像 + 标题/副标题
                HStack(spacing: BoxImDimens.Content.cardPadding) {
                    // 头像支持点击全屏预览
                    CircleAvatarView(url: avatarUrl, size: avatarSize, placeholder: .person)
                        .highPriorityGesture(
                            TapGesture().onEnded {
                                previewAvatar()
                            }
                        )

                    VStack(alignment: .leading, spacing: BoxImDimens.Spacing.xs) {
                        HStack(spacing: BoxImDimens.Spacing.sm) {
                            Text(title)
                                .font(.system(size: BoxImDimens.TextSize.titleSm, weight: .semibold))
                                .foregroundColor(BoxImColors.Text.primary)
                                .lineLimit(1)

                            titleAccessory()
                        }

                        if let subtitle = subtitle, !subtitle.isEmpty {
                            Text(subtitle)
                                .font(.system(size: BoxImDimens.TextSize.sm))
                                .foregroundColor(BoxImColors.Text.secondary)
                                .lineLimit(1)
                        }

                        if let secondarySubtitle = secondarySubtitle, !secondarySubtitle.isEmpty {
                            Text(secondarySubtitle)
                                .font(.system(size: BoxImDimens.TextSize.sm))
                                .foregroundColor(BoxImColors.Text.secondary)
                                .lineLimit(1)
                        }

                        infoExtra()
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    onCardTap?()
                }

                Spacer()
                trailingContent()
            }

            if let signature = signature, !signature.isEmpty {
                Spacer().frame(height: BoxImDimens.Content.paddingMd)
                Divider()
                    .background(BoxImColors.Border.divider)
                Spacer().frame(height: BoxImDimens.Content.paddingMd)
                Text(signature)
                    .font(.system(size: BoxImDimens.TextSize.sm))
                    .foregroundColor(BoxImColors.Text.secondary)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onTapGesture {
                        onCardTap?()
                    }
            }
        }
        .padding(BoxImDimens.Content.cardPadding)
        .background(BoxImColors.Background.white)
        .cornerRadius(BoxImDimens.Radius.card)
    }
}
