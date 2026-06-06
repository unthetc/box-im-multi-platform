import Foundation

/// ChatBoxViewModel 扩展：滚动与定位
extension ChatBoxViewModel {
    
    func scrollToBottom() {
        isInBottom = true
        // 滚动到底部由 MessageListView 处理
    }
    
    /// 定位到指定消息
    /// 如果消息不在当前列表中，先加载包含该消息的历史消息
    func scrollToMessage(messageId: Int64) {
        #if DEBUG
        print("[ChatBoxViewModel] 定位到消息: messageId=\(messageId), 当前消息数=\(messages.count), displayLimit=\(displayLimit)")
        #endif
        
        // 检查消息是否已在 messages 数组中
        if let messageIndex = messages.firstIndex(where: { $0.id == messageId }) {
            // 消息已存在，检查是否在 displayedMessages 范围内
            // displayedMessages 是 messages 数组的后 displayLimit 条
            // messages[startIndex...] where startIndex = max
            let startIndex = max(0, messages.count - displayLimit)
            
            if messageIndex < startIndex {
                // 消息不在显示范围内，需要扩展 displayLimit
                // 扩展到能显示目标消息的位置
                let newDisplayLimit = messages.count - messageIndex
                #if DEBUG
                print("[ChatBoxViewModel] 扩展 displayLimit: \(displayLimit) -> \(newDisplayLimit), 消息索引=\(messageIndex)")
                #endif
                displayLimit = newDisplayLimit
            }
            
            // 延迟设置 scrollToMessageId，等待 UI 更新
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                self.scrollToMessageId = messageId
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    if self.scrollToMessageId == messageId {
                        self.scrollToMessageId = nil
                    }
                }
            }
            #if DEBUG
            print("[ChatBoxViewModel]  消息已在列表中，直接定位: messageId=\(messageId), 索引=\(messageIndex)")
            #endif
        } else {
            // 消息不存在，需要先加载包含该消息的历史消息
            #if DEBUG
            print("[ChatBoxViewModel] 消息不在当前列表，开始加载历史消息...")
            #endif
            
            Task { @MainActor in
                do {
                    // 使用 beforeId = messageId 来加载包含该消息的历史消息
                    let loadedMessages = try chatRepository.getMessages(chatId: self.chatId, limit: 50, beforeId: messageId)
                    
                    if !loadedMessages.isEmpty {
                        // 检查目标消息是否在加载的消息中
                        if let targetMessage = loadedMessages.first(where: { $0.id == messageId }) {
                            #if DEBUG
                            print("[ChatBoxViewModel]  找到目标消息，开始合并消息列表...")
                            #endif
                            
                            let reversedMessages = Array(loadedMessages.reversed())
                            
                            // 合并消息列表
                            var mergedMessages = self.messages
                            for newMessage in reversedMessages {
                                if !mergedMessages.contains(where: { $0.id == newMessage.id }) {
                                    mergedMessages.append(newMessage)
                                }
                            }
                            
                            // 按时间排序
                            // 当 sendTime 相，按 id 排序，确保排序稳定
                            mergedMessages.sort { msg1, msg2 in
                                if msg1.sendTime != msg2.sendTime {
                                    return msg1.sendTime < msg2.sendTime
                                }
                                return msg1.id < msg2.id
                            }
                            
                            self.messages = mergedMessages
                            
                            #if DEBUG
                            print("[ChatBoxViewModel]  消息列表已更新: 总消息数=\(self.messages.count), 目标消息ID=\(messageId)")
                            #endif
                            
                            // 扩展 displayLimit 确保目标消息在显示范围内
                            if let targetIndex = self.messages.firstIndex(where: { $0.id == messageId }) {
                                let startIndex = max(0, self.messages.count - self.displayLimit)
                                if targetIndex < startIndex {
                                    let newDisplayLimit = self.messages.count - targetIndex
                                    #if DEBUG
                                    print("[ChatBoxViewModel] 加载后扩展 displayLimit: \(self.displayLimit) -> \(newDisplayLimit)")
                                    #endif
                                    self.displayLimit = newDisplayLimit
                                }
                            }
                            
                            // 延迟设置 scrollToMessageId，等待 UI 更新
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                // 再次检查消息是否在列表中
                                if self.messages.contains(where: { $0.id == messageId }) {
                                    #if DEBUG
                                    print("[ChatBoxViewModel]  设置 scrollToMessageId: messageId=\(messageId)")
                                    #endif
                                    self.scrollToMessageId = messageId
                                    // 2 秒后清除高亮
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                                        if self.scrollToMessageId == messageId {
                                            self.scrollToMessageId = nil
                                        }
                                    }
                                } else {
                                    #if DEBUG
                                    print("[ChatBoxViewModel]  消息列表更新后仍未找到目标消息: messageId=\(messageId)")
                                    #endif
                                }
                            }
                        } else {
                            #if DEBUG
                            print("[ChatBoxViewModel]  加载的消息中未找到目标消息: messageId=\(messageId), 加载的消息数=\(loadedMessages.count)")
                            #endif
                        }
                    } else {
                        #if DEBUG
                        print("[ChatBoxViewModel]  未加载到任何消息: messageId=\(messageId)")
                        #endif
                    }
                } catch {
                    #if DEBUG
                    print("[ChatBoxViewModel]  加载历史消息失败: \(error)")
                    #endif
                }
            }
        }
    }
    
    // - Load More Messages
    
    /// 加载更多历史消息
    /// 当前实现：优先展示已加载到 messages 中的更多内容
    /// 当 displayLimit 已经覆盖到当前 messages 最旧端时，再从 DB 按 beforeId 拉取下一页历史
    func loadMoreMessages() {
        guard !isLoadingMore else {
            #if DEBUG
            print("[ChatBoxViewModel] 跳过加载: 正在加载中")
            #endif
            return
        }
        
        isLoadingMore = true

        // 1) 当前 messages 里还有“未展示”的部分：只增大 displayLimit
        if displayLimit < messages.count {
            let previousLimit = displayLimit
            displayLimit = min(displayLimit + 20, messages.count)
            
            #if DEBUG
            print("[ChatBoxViewModel] 增加显示数量: \(previousLimit) -> \(displayLimit), total=\(messages.count)")
            #endif
            
            // 短暂延迟后解锁，防止频繁触发
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.isLoadingMore = false
            }
            return
        }
        
        // 2) displayLimit 已覆盖当前 messages：需要从 DB 拉取更早的一页历史
        guard let oldestId = messages.first?.id else {
            // messages 为空时直接结束
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                self?.isLoadingMore = false
            }
            return
        }
        
        Task { @MainActor in
            defer {
                // 短暂延迟后解锁，防止频繁触发
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                    self?.isLoadingMore = false
                }
            }
            
            do {
                // getMessages 返回 [newest...oldest]，所以要 reverse 再合并
                let loaded = try chatRepository.getMessages(chatId: self.chatId, limit: 20, beforeId: oldestId)
                guard !loaded.isEmpty else {
                    #if DEBUG
                    print("[ChatBoxViewModel] DB 已无更多历史: beforeId=\(oldestId)")
                    #endif
                    return
                }
                
                let newPageNewestToOldest = loaded
                let newPageOldestToNewest = Array(newPageNewestToOldest.reversed())
                
                let existingIds = Set(self.messages.map { $0.id })
                let uniqueToPrepend = newPageOldestToNewest.filter { !existingIds.contains($0.id) }
                
                guard !uniqueToPrepend.isEmpty else {
                    #if DEBUG
                    print("[ChatBoxViewModel] DB 拉取到的历史与当前列表无新增: beforeId=\(oldestId)")
                    #endif
                    return
                }
                
                // 旧消息插入到 messages 最前端
                self.messages.insert(contentsOf: uniqueToPrepend, at: 0)
                
                // 用户已经展示到最旧端：为了让新加载的历史也可见，扩展 displayLimit
                let previousLimit = self.displayLimit
                self.displayLimit = min(previousLimit + uniqueToPrepend.count, self.messages.count)
                
                #if DEBUG
                print("[ChatBoxViewModel] 从 DB 加载历史: +\(uniqueToPrepend.count), displayLimit=\(previousLimit)->\(self.displayLimit), total=\(self.messages.count)")
                #endif
            } catch {
                #if DEBUG
                print("[ChatBoxViewModel] 加载历史失败: \(error)")
                #endif
            }
        }
    }
    
    /// 是否还有更多消息可显示
    var hasMoreMessages: Bool {
        displayLimit < messages.count
    }
}

