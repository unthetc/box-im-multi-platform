import Foundation

/// ChatBoxViewModel 扩展：错误处理
extension ChatBoxViewModel {
    /// 清除错误消息
    func clearError() {
        errorMessage = nil
    }
    
    /// 提取错误消息
    func extractErrorMessage(from error: Error) -> String {
        if let apiError = error as? APIError {
            return apiError.errorDescription ?? L("error_send_failed")
        }
        // iOS 内部一致化：避免将数据库更新失败的内部文案直接展示给用户
        if let desc = (error as NSError?)?.localizedDescription,
           desc.contains("Message not found after update") {
            return L("error_send_failed")
        }
        return error.localizedDescription
    }
}

