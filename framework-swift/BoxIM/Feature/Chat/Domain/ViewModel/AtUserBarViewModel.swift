// Feature/Chat/Domain/ViewModel/AtUserBarViewModel.swift

import Foundation
import Combine

@MainActor
final class AtUserBarViewModel: ObservableObject {
    private var memberMap: [Int64: String] = [:]
    private let groupRepository: GroupRepository

    init() {
        groupRepository = AppContainer.shared.resolve(GroupRepository.self)!
    }

    func loadMembers(groupId: Int64) {
        do {
            let members = try groupRepository.getGroupMembers(groupId: groupId)
            memberMap = Dictionary(uniqueKeysWithValues: members.map { ($0.userId, $0.remarkNickName ?? $0.nickName) })
        } catch {
        }
    }

    func getUserName(userId: Int64) -> String {
        if userId == -1 {
            return L("at_all_members")
        }
        return memberMap[userId] ?? String(format: L("user_with_id"), userId)
    }
}
