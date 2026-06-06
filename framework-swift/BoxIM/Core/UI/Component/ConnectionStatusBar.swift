// Core/UI/Component/ConnectionStatusBar.swift

import SwiftUI

/// 连接状态指示器
/// 显示 WebSocket 连接状态和离线消息加载状态
/// 新增 isSyncing 参数，用于重连时的轻量级提示
struct ConnectionStatusBar: View {
    let isLoading: Bool
    let isConnecting: Bool
    let isConnected: Bool
    let isInitializing: Bool
    var initPhase: ChatInitPhase = .ready
    var isSyncing: Bool = false // 轻量级


    
    var shouldShow: Bool {
        isLoading || isConnecting || !isConnected || isInitializing || isSyncing || initPhase != .ready
    }
    
    /// 是否是轻量级提示
    var isLightWeight: Bool {
        isSyncing && !isLoading && !isInitializing && isConnected
    }
    
    var statusText: String {
        switch initPhase {
        case .connectingSocket:
            return BoxImStrings.localized("message_connecting_socket")
        case .syncingMessages:
            return BoxImStrings.localized("message_syncing")
        case .networkSwitching:
            return BoxImStrings.localized("message_network_switching")
        case .reconnecting:
            return BoxImStrings.localized("message_reconnecting")
        case .ready:
            if isInitializing {
                return BoxImStrings.localized("message_initializing")
            } else if isLoading {
                return BoxImStrings.localized("message_loading")
            } else if isSyncing {
                return BoxImStrings.localized("message_syncing")
            } else if !isConnected {
                return BoxImStrings.localized("message_reconnecting")
            } else {
                return ""
            }
        }
    }
    
    var body: some View {
        if shouldShow {
            LoadingDotsText(
                baseText: statusText,
                color: BoxImColors.Text.hint,
                font: .system(size: isLightWeight ? BoxImDimens.TextSize.sm : BoxImDimens.TextSize.md)
            )
            .frame(maxWidth: .infinity)
            // 轻量级提示使用更小的 padding
            .padding(.vertical, isLightWeight ? BoxImDimens.Spacing.md : BoxImDimens.Spacing.lg)
            .background(BoxImColors.Background.default)
        }
    }
}
