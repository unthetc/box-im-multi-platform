import Foundation
import Combine
import SwiftUI
import UIKit

/// ChatBoxViewModel 扩展：消息/菜单动作
extension ChatBoxViewModel {
    // - Message Actions

    /// 复制消息内容
    func copyMessageContent(from message: MessageEntity) -> String? {
        if message.type == MessageType.location.rawValue {
            if let info = LocationMessageUtils.parseLocationInfo(fromTextContent: message.content) {
                return LocationMessageUtils.displayLabel(from: info)
            }
            return L("msg_type_location")
        }
        if message.type == MessageType.text.rawValue {
            return MessagePreviewUtils.parseTextContent(message.content)
        }
        return nil
    }


    private func isFavoriteSupported(messageType: Int) -> Bool {
        guard let t = MessageType(rawValue: messageType) else { return false }
        switch t {
        case .text, .location, .image, .file, .video, .userCard, .groupCard:
            return true
        default:
            return false
        }
    }

    /// 用于长按菜单“收藏/取消收藏”标题
    func isMessageFavorited(_ message: MessageEntity) -> Bool {
        guard currentUserId > 0, message.id > 0 else { return false }
        guard isFavoriteSupported(messageType: message.type) else { return false }
        return (try? BoxImDatabase.shared.favoriteDAO.isFavorite(
            ownerId: currentUserId,
            chatId: message.chatId,
            messageId: message.id
        )) ?? false
    }

    /// 切换收藏状态
    func toggleFavoriteMessage(_ message: MessageEntity) {
        guard currentUserId > 0, message.id > 0 else { return }
        guard isFavoriteSupported(messageType: message.type) else { return }

        let ownerId = currentUserId
        let chatId = message.chatId
        let messageId = message.id
        let sourceMessageType = message.type
        let preview = MessagePreviewUtils.getMessagePreview(message)
        let createdAt = Int64(Date().timeIntervalSince1970 * 1000)

        DispatchQueue.global(qos: .utility).async {
            do {
                let exists = try BoxImDatabase.shared.favoriteDAO.isFavorite(ownerId: ownerId, chatId: chatId, messageId: messageId)
                if exists {
                    try BoxImDatabase.shared.favoriteDAO.removeFavorite(ownerId: ownerId, chatId: chatId, messageId: messageId)
                    DispatchQueue.main.async {
                        ToastManager.shared.info(L("favorite_removed"))
                        NotificationCenter.default.post(name: NSNotification.Name("FavoriteDidChange"), object: nil)
                    }
                } else {
                    try BoxImDatabase.shared.favoriteDAO.addFavorite(
                        ownerId: ownerId,
                        chatId: chatId,
                        messageId: messageId,
                        sourceMessageType: sourceMessageType,
                        preview: preview,
                        messageContent: message.content,
                        localPath: message.localPath,
                        sendId: message.sendId,
                        sendTime: message.sendTime,
                        status: message.status,
                        createdAt: createdAt
                    )
                    DispatchQueue.main.async {
                        ToastManager.shared.success(L("favorite_saved"))
                        NotificationCenter.default.post(name: NSNotification.Name("FavoriteDidChange"), object: nil)
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    ToastManager.shared.error(L("favorite_operation_failed"))
                }
            }
        }
    }

    func isSelectableForMultiSelect(_ message: MessageEntity) -> Bool {
        message.id > 0 && MessageType.isMultiSelectSelectable(message.type)
    }

    func enterMultiSelectMode(initialMessageId: Int64?) {
        isMultiSelectMode = true
        showEmojiPanel = false
        showToolsPanel = false
        showAtSelector = false
        if let mid = initialMessageId {
            selectedMessageIds = [mid]
            multiSelectRangeAnchorId = mid
        } else {
            selectedMessageIds = []
            multiSelectRangeAnchorId = nil
        }
    }

    func exitMultiSelectMode() {
        isMultiSelectMode = false
        selectedMessageIds = []
        multiSelectRangeAnchorId = nil
    }

    func toggleMessageSelection(messageId: Int64) {
        guard isMultiSelectMode else { return }
        guard let m = messages.first(where: { $0.id == messageId }), isSelectableForMultiSelect(m) else { return }
        var next = selectedMessageIds
        if next.contains(messageId) {
            next.remove(messageId)
        } else {
            next.insert(messageId)
        }
        selectedMessageIds = next
        if multiSelectRangeAnchorId == nil {
            multiSelectRangeAnchorId = messageId
        }
    }

    /// 将锚点与目标之间的可选消息并入选中
    func selectToHere(targetMessageId: Int64) {
        guard isMultiSelectMode, let anchorId = multiSelectRangeAnchorId else { return }
        if anchorId == targetMessageId { return }
        guard let anchorMessage = messages.first(where: { $0.id == anchorId }),
              let targetMessage = messages.first(where: { $0.id == targetMessageId }),
              isSelectableForMultiSelect(anchorMessage),
              isSelectableForMultiSelect(targetMessage) else { return }
        guard let ai = messages.firstIndex(where: { $0.id == anchorId }),
              let ti = messages.firstIndex(where: { $0.id == targetMessageId }) else { return }
        let from = min(ai, ti)
        let to = max(ai, ti)
        let ids = messages[from...to].filter { isSelectableForMultiSelect($0) }.map { $0.id }
        selectedMessageIds = selectedMessageIds.union(ids)
    }

    /// 多选转发：按 sendTime、id 排序后写入全局并打开联系人页
    func forwardSelectedMessages() {
        let picked = messages.filter { selectedMessageIds.contains($0.id) && isSelectableForMultiSelect($0) }
        let sorted = picked.sorted {
            if $0.sendTime != $1.sendTime { return $0.sendTime < $1.sendTime }
            return $0.id < $1.id
        }
        guard !sorted.isEmpty else { return }
        GlobalStateManager.shared.setForwardMessages(sorted)
        forwardSelectorType = "forward_message"
        exitMultiSelectMode()
        showContactSelector = true
    }

    /// 支持对好友与群聊 recipients
    /// 构建 1 条 `MERGE_FORWARD` payload，payload 内 messages 按 `id` 升序；并瘦身嵌套 MERGE_FORWARD
    func mergeForwardSelectedMessages() {
        // 过滤：仅可转发+ 支持的多选类型
        let picked = messages.filter {
            selectedMessageIds.contains($0.id) &&
            isSelectableForMultiSelect($0) &&
            $0.id > 0
        }
        let sorted = picked.sorted { $0.id < $1.id }
        guard !sorted.isEmpty else { return }

        let currentUserId = tokenManager.userId ?? 0

        // 构建 inner message senderNickName/headImage
        let friendRepo = AppContainer.shared.resolve(FriendRepository.self)
        let allFriends: [FriendEntity] = friendRepo?.getAllFriendsFromDatabase() ?? []
        var friendMap: [Int64: FriendEntity] = [:]
        for f in allFriends {
            friendMap[f.id] = f
        }

        let mineNickName = tokenManager.nickName ?? ""
        let mineHeadImage = tokenManager.headImage ?? ""

        func resolveSenderNickName(_ sendId: Int64) -> String {
            if sendId == currentUserId { return mineNickName }
            if isGroupChat {
                return groupMemberDisplayNames[sendId] ?? String(sendId)
            }
            return friendMap[sendId]?.remarkNickName?.isEmpty == false
                ? friendMap[sendId]!.remarkNickName!
                : (friendMap[sendId]?.nickName ?? String(sendId))
        }

        func resolveSenderHeadImage(_ sendId: Int64) -> String {
            if sendId == currentUserId { return mineHeadImage }
            if isGroupChat {
                return groupMemberAvatars[sendId] ?? ""
            }
            return friendMap[sendId]?.headImage ?? ""
        }

        let chatTitle: String = {
            guard let chat = chat else { return L("chat_history") }
            if chat.type == ChatEntity.TYPE_GROUP {
                return L("merge_forward_title_group", chat.showName)
            } else {
                return L("merge_forward_title_private", chat.showName, mineNickName)
            }
        }()

        let chatTypeValue = chat?.type ?? (isGroupChat ? ChatEntity.TYPE_GROUP : ChatEntity.TYPE_PRIVATE)

        // 嵌套 MERGE_FORWARD content 瘦身：messages 仅保留 id 数组
        func thinNestedMergeContentIfNeeded(content: String, innerType: Int) -> String {
            guard innerType == MessageType.mergeForward.rawValue else { return content }
            guard let data = content.data(using: .utf8),
                  var obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return content
            }
            let rawMsgs = obj["messages"] as? [Any]
            let ids: [Int64] = (rawMsgs ?? []).compactMap { item in
                if let dict = item as? [String: Any], let id = dict["id"] as? NSNumber {
                    return id.int64Value
                }
                if let n = item as? NSNumber { return n.int64Value }
                return nil
            }
            obj["messages"] = ids
            guard let outData = try? JSONSerialization.data(withJSONObject: obj),
                  let outStr = String(data: outData, encoding: .utf8) else {
                return content
            }
            return outStr
        }

        var innerMessages: [[String: Any]] = []
        innerMessages.reserveCapacity(sorted.count)

        for msg in sorted {
            let innerObj: [String: Any] = [
                "id": msg.id,
                "type": msg.type,
                "sendId": msg.sendId,
                "sendNickName": resolveSenderNickName(msg.sendId),
                "sendHeadImage": resolveSenderHeadImage(msg.sendId),
                "sendTime": msg.sendTime,
                "content": thinNestedMergeContentIfNeeded(content: msg.content, innerType: msg.type)
            ]
            innerMessages.append(innerObj)
        }

        let mergePayload: [String: Any] = [
            "messages": innerMessages,
            "title": chatTitle,
            "chatType": chatTypeValue
        ]

        let mergeContent: String = {
            guard let data = try? JSONSerialization.data(withJSONObject: mergePayload),
                  let s = String(data: data, encoding: .utf8) else {
                return "{}"
            }
            return s
        }()

        let mergeMessage = MessageEntity()
        mergeMessage.type = MessageType.mergeForward.rawValue
        mergeMessage.content = mergeContent

        // 给 contact selector 发送
        GlobalStateManager.shared.setForwardMessages([mergeMessage])
        forwardSelectorType = "merge_forward"
        exitMultiSelectMode()
        showContactSelector = true
    }

    func deleteSelectedMessages() {
        let toDelete = messages.filter { selectedMessageIds.contains($0.id) && isSelectableForMultiSelect($0) }
        for m in toDelete {
            deleteLocalMessage(message: m)
        }
        exitMultiSelectMode()
    }

    /// 删除本地消息
    /// 支持通过 id 或 tmpId 删除；删除后刷新会话列表最后一条与 UI
    func deleteLocalMessage(message: MessageEntity) {
        #if DEBUG
        print("[ChatBoxViewModel] 删除消息: id=\(message.id), tmpId=\(message.tmpId ?? "nil"), chatId=\(message.chatId)")
        #endif

        do {
            if message.id > 0 {
                try chatRepository.deleteMessageAndRefreshChat(chatId: message.chatId, messageId: message.id)
                #if DEBUG
                print("[ChatBoxViewModel] 通过 id 删除消息并刷新会话: \(message.id)")
                #endif
            } else if let tmpId = message.tmpId, !tmpId.isEmpty {
                let messageCacheManager = MessageCacheManager.shared
                try messageCacheManager.deleteMessageByTmpId(chatId: message.chatId, ownerId: message.ownerId, tmpId: tmpId)
                GlobalStateManager.shared.notifyRefreshChats()
                #if DEBUG
                print("[ChatBoxViewModel] 通过 tmpId 删除消息成功: \(tmpId)")
                #endif
            } else {
                #if DEBUG
                print("[ChatBoxViewModel] 删除消息失败: 消息既没有 id 也没有 tmpId")
                #endif
            }
        } catch {
            #if DEBUG
            print("[ChatBoxViewModel] Delete message error: \(error)")
            #endif
        }
    }

    func resendMessage(_ message: MessageEntity) {
        guard let tmpId = message.tmpId, !tmpId.isEmpty else { return }

        if message.type == MessageType.text.rawValue {
            chatRepository.resendMessage(chatId: chatId, tmpId: tmpId)
                .receive(on: DispatchQueue.main)
                .sink(
                    receiveCompletion: { [weak self] completion in
                        guard let self = self else { return }
                        if case .failure(let error) = completion {
                            self.errorMessage = error.localizedDescription
                        }
                    },
                    receiveValue: { [weak self] _ in
                        self?.scrollToBottom()
                    }
                )
                .store(in: &cancellables)
            return
        }

        guard message.status == MessageStatus.failed.rawValue else {
            errorMessage = L("resend_media_only_failed")
            return
        }

        switch message.type {
        case MessageType.image.rawValue, MessageType.video.rawValue, MessageType.file.rawValue:
            resendFailedMediaMessage(message, tmpId: tmpId)
        default:
            errorMessage = L("resend_only_text_message")
        }
    }

    private func resendFailedMediaMessage(_ message: MessageEntity, tmpId: String) {
        do {
            try MessageCacheManager.shared.deleteMessageByTmpId(chatId: chatId, ownerId: message.ownerId, tmpId: tmpId)
            GlobalStateManager.shared.notifyRefreshChats()
        } catch {
            #if DEBUG
            print("[ChatBoxViewModel] resend delete tmp failed: \(error)")
            #endif
            errorMessage = L("error_send_failed")
            return
        }

        let raw = message.localPath?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !raw.isEmpty, let fileURL = Self.resolveLocalMediaFileURL(raw) else {
            errorMessage = L("resend_media_no_local_file")
            return
        }
        guard let data = try? Data(contentsOf: fileURL) else {
            errorMessage = L("resend_media_no_local_file")
            return
        }

        switch message.type {
        case MessageType.image.rawValue:
            guard let image = UIImage(data: data) else {
                errorMessage = L("resend_media_no_local_file")
                return
            }
            uploadAndSendImage(image: image)
        case MessageType.video.rawValue:
            let name = fileURL.lastPathComponent.isEmpty ? "video.mp4" : fileURL.lastPathComponent
            let duration = parseVideoDurationFromContent(message.content)
            uploadAndSendVideo(videoData: data, fileName: name, duration: duration, existingTmpId: nil)
        case MessageType.file.rawValue:
            let (name, size) = parseFileMetaFromContent(
                message.content,
                fallbackFileName: fileURL.lastPathComponent,
                dataByteCount: data.count
            )
            uploadAndSendFile(data: data, fileName: name, fileSize: size)
        default:
            break
        }
    }

    private func parseVideoDurationFromContent(_ content: String) -> Int? {
        guard let d = content.data(using: .utf8),
              let v = try? JSONDecoder().decode(VideoJsonContent.self, from: d) else { return nil }
        return v.duration
    }

    private func parseFileMetaFromContent(_ content: String, fallbackFileName: String, dataByteCount: Int) -> (String, Int64) {
        let fallback = fallbackFileName.isEmpty ? "file" : fallbackFileName
        guard let d = content.data(using: .utf8),
              let f = try? JSONDecoder().decode(FileJsonContent.self, from: d) else {
            return (fallback, Int64(dataByteCount))
        }
        let trimmed = f.name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let finalName = trimmed.isEmpty ? fallback : trimmed
        let size = f.size > 0 ? f.size : Int64(dataByteCount)
        return (finalName, size)
    }

    /// 与聊天记录页 `resolveMediaURL` 一致：支持 http/file URL 与绝对路径
    private static func resolveLocalMediaFileURL(_ raw: String) -> URL? {
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else { return nil }
        if let url = URL(string: s), url.scheme != nil { return url }
        return URL(fileURLWithPath: s)
    }

    func persistVideoDataForPendingSend(tmpId: String, data: Data, fileName: String) {
        let safe = (fileName as NSString).lastPathComponent.replacingOccurrences(of: "/", with: "_")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("video_pending_\(tmpId)_\(safe)")
        do {
            try data.write(to: url, options: .atomic)
            try chatRepository.updateMessageLocalPathByTmpId(tmpId: tmpId, localPath: url.absoluteString)
        } catch {
            #if DEBUG
            print("[ChatBoxViewModel] persistVideoDataForPendingSend failed: \(error)")
            #endif
        }
    }

    /// 设置引用消息
    func setQuoteMessage(_ message: MessageEntity) {
        quoteMessage = message
    }

    /// 清除引用消息
    func clearQuote() {
        quoteMessage = nil
    }
}

