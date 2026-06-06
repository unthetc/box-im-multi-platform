// Core/UI/Component/MessageBubbleShape.swift

import SwiftUI

struct MessageBubbleShape: Shape {
    let isOutgoing: Bool

    func path(in rect: CGRect) -> Path {
        if #available(iOS 16.0, *) {
            let radii = RectangleCornerRadii(
                topLeading: isOutgoing ? BoxImDimens.Bubble.cornerLarge : BoxImDimens.Bubble.cornerSmall,
                bottomLeading: BoxImDimens.Bubble.cornerLarge,
                bottomTrailing: BoxImDimens.Bubble.cornerLarge,
                topTrailing: isOutgoing ? BoxImDimens.Bubble.cornerSmall : BoxImDimens.Bubble.cornerLarge
            )
            return Path(roundedRect: rect, cornerRadii: radii, style: .continuous)
        }
        return Path(
            roundedRect: rect,
            cornerSize: CGSize(width: BoxImDimens.Bubble.radius, height: BoxImDimens.Bubble.radius)
        )
    }
}

extension View {
    /// 文本类消息气泡：规范色 + 不对称圆角
    func messageTextBubbleChrome(isOutgoing: Bool) -> some View {
        let fill = isOutgoing ? BoxImColors.Bubble.`self` : BoxImColors.Bubble.other
        return padding(.horizontal, BoxImDimens.Bubble.paddingH)
            .padding(.vertical, BoxImDimens.Bubble.paddingV)
            .background(fill, in: MessageBubbleShape(isOutgoing: isOutgoing))
    }
}
