import Foundation

/// 聊天草稿读写：从 ViewModel 抽离，避免 UI 层直接操作 DAO/线程
final class ChatDraftService {
    func loadDraftTextIfNeeded(chatId: String, ownerId: Int64, currentInputText: String) async -> String? {
        guard currentInputText.isEmpty, ownerId > 0 else { return nil }

        let draftText: String? = await withCheckedContinuation { cont in
            DispatchQueue.global(qos: .utility).async {
                do {
                    let draft = try BoxImDatabase.shared.draftDAO.getDraft(chatId: chatId, ownerId: ownerId)
                    cont.resume(returning: draft?.content)
                } catch {
                    cont.resume(returning: nil)
                }
            }
        }

        guard currentInputText.isEmpty else { return nil }
        guard let draftText, !draftText.isEmpty else { return nil }
        return draftText
    }

    func saveDraft(chatId: String, ownerId: Int64, content: String) {
        guard ownerId > 0 else { return }

        DispatchQueue.global(qos: .utility).async {
            do {
                if content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    try BoxImDatabase.shared.draftDAO.deleteDraft(chatId: chatId, ownerId: ownerId)
                } else {
                    let now = Int64(Date().timeIntervalSince1970 * 1000)
                    try BoxImDatabase.shared.draftDAO.upsertDraft(chatId: chatId, ownerId: ownerId, content: content, updateTime: now)
                }

                DispatchQueue.main.async {
                    GlobalStateManager.shared.notifyRefreshChats()
                }
            } catch { }
        }
    }

    func clearDraft(chatId: String, ownerId: Int64) {
        guard ownerId > 0 else { return }

        DispatchQueue.global(qos: .utility).async {
            try? BoxImDatabase.shared.draftDAO.deleteDraft(chatId: chatId, ownerId: ownerId)
            DispatchQueue.main.async {
                GlobalStateManager.shared.notifyRefreshChats()
            }
        }
    }
}

