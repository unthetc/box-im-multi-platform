import Foundation

/// ChatBoxViewModel 扩展：输入模式切换
extension ChatBoxViewModel {
    // - Mode Toggle
    
    /// 切换回执消息模式
    func toggleReceiptMode() {
        guard isGroupChat else { return }
        isReceiptMode.toggle()
    }
    
    /// 切换语音输入模式
    func toggleVoiceMode() {
        isVoiceMode.toggle()
        
        // 切换模式时关闭其他面板
        if isVoiceMode {
            showEmojiPanel = false
            showToolsPanel = false
        }
    }
}

