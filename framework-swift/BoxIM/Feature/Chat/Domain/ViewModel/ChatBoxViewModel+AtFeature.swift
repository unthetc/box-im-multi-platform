import Foundation

/// ChatBoxViewModel 扩展：群聊 @ 功能
extension ChatBoxViewModel {
    // - @功能
    
    func createAtTextForSend() -> String {
        guard isGroupChat, !atUserIds.isEmpty else { return "" }
        
        var parts: [String] = []
        for id in atUserIds {
            if id == -1 {
                // 这里用字符串拼接避免在插值字符串里嵌套引号导致语法错误
                parts.append(" @" + L("at_all_members"))
            } else if let name = groupMemberDisplayNames[id]?.trimmingCharacters(in: .whitespacesAndNewlines),
                      !name.isEmpty {
                parts.append(" @\(name)")
            }
        }
        return parts.joined()
    }
    
    /// 显示@成员选择器
    func presentAtSelector() {
        guard isGroupChat else { return }
        showAtSelector = true
    }
    
    /// 隐藏@成员选择器
    func dismissAtSelector() {
        showAtSelector = false
    }
    
    /// 添加@用户
    func addAtUser(userId: Int64, userName: String) {
        guard isGroupChat else { return }
        
        let trimmedName = userName.trimmingCharacters(in: .whitespacesAndNewlines)
        if userId != -1, !trimmedName.isEmpty {
            var names = groupMemberDisplayNames
            names[userId] = trimmedName
            groupMemberDisplayNames = names
        }
        
        // 如果已存在，不重复添加
        if !atUserIds.contains(userId) {
            atUserIds.append(userId)
        }
        
        showAtSelector = false
    }
    
    /// 移除@用户
    func removeAtUser(userId: Int64) {
        atUserIds.removeAll { $0 == userId }
    }
    
    func setAtUserIds(_ ids: [Int64]) {
        atUserIds = ids
    }
}

