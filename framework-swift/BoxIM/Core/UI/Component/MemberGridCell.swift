// Core/UI/Component/MemberGridCell.swift

import SwiftUI

struct MemberGridCell: View {
    let headImage: String?
    let displayName: String
    var online: Bool = false

    private let cellWidth: CGFloat = 60

    var body: some View {
        VStack(spacing: BoxImDimens.Spacing.xs) {
            ZStack(alignment: .bottomTrailing) {
                AvatarView(
                    url: headImage,
                    size: BoxImDimens.Avatar.md,
                    cornerRadius: 6,
                    placeholder: .text(displayName)
                )
                Circle()
                    .fill(online ? BoxImColors.Online.online : BoxImColors.Online.offline)
                    .frame(width: 12, height: 12)
                    .overlay(Circle().stroke(Color.white, lineWidth: 2))
                    .offset(x: 4, y: 4)
            }
            Text(displayName)
                .font(.system(size: BoxImDimens.TextSize.xs))
                .foregroundColor(BoxImColors.Text.secondary)
                .lineLimit(1)
                .truncationMode(.tail)
                .multilineTextAlignment(.center)
                .frame(maxWidth: cellWidth)
        }
        .frame(width: cellWidth)
    }
}
