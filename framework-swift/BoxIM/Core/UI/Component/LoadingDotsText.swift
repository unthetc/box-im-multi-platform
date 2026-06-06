import SwiftUI

/// 固定主文案，仅尾部点位动态变化
struct LoadingDotsText: View {
    let baseText: String
    var color: Color = BoxImColors.Text.hint
    var font: Font = .system(size: BoxImDimens.TextSize.md)
    var interval: TimeInterval = 0.45

    @State private var dotCount: Int = 0

    var body: some View {
        HStack(spacing: 0) {
            Text(baseText)
                .foregroundColor(color)
                .font(font)

            // 预留固定宽度，避免 "." ".." "..." 造成文案抖动
            ZStack(alignment: .leading) {
                Text("...")
                    .foregroundColor(.clear)
                    .font(font)
                Text(String(repeating: ".", count: dotCount))
                    .foregroundColor(color)
                    .font(font)
            }
        }
        .task {
            dotCount = 0
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
                dotCount = (dotCount + 1) % 4
            }
        }
    }
}
