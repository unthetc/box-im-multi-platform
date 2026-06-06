import SwiftUI

struct BoxImFocusedLengthHintLine: View {
    let visible: Bool
    let ruleText: String
    let currentLength: Int
    let maxLength: Int

    var body: some View {
        Text("\(ruleText) · \(currentLength)/\(maxLength)")
            .font(.system(size: BoxImDimens.TextSize.xs))
            .foregroundColor(BoxImColors.Text.hint)
            .frame(maxWidth: .infinity, alignment: .leading)
            .opacity(visible ? 1 : 0)
            .animation(.easeInOut(duration: 0.2), value: visible)
            .accessibilityHidden(!visible)
    }
}

/// 登录 / 注册 / 重置页共用：圆角输入行 + 可选获焦长度提示
struct AuthFormFieldWithLengthHint<Content: View>: View {
    let isFocused: Bool
    let lengthRuleText: String?
    let currentLength: Int
    let maxLength: Int?
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: BoxImDimens.Spacing.xs) {
            content()
            if let rule = lengthRuleText, let max = maxLength {
                BoxImFocusedLengthHintLine(
                    visible: isFocused,
                    ruleText: rule,
                    currentLength: currentLength,
                    maxLength: max
                )
            }
        }
    }
}
