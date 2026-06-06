
import Foundation

final class PushCidReporter {
    static let shared = PushCidReporter()

    private init() {}

    func onClientIdReceived(_ cid: String) {
        let trimmed = cid.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        PendingPushCidStore.shared.savePending(trimmed)
        guard TokenManager.shared.accessToken != nil else { return }
        reportAndClearOnSuccess(trimmed)
    }

    func syncAfterLogin() {
        guard let cid = PendingPushCidStore.shared.peekPending() else { return }
        guard TokenManager.shared.accessToken != nil else { return }
        reportAndClearOnSuccess(cid)
    }

    func removeOnLogout() {
        NetworkService.shared.request(BoxIMAPI.removeCid) { (_: Result<EmptyResponse, Error>) in }
        PendingPushCidStore.shared.clearPending()
    }

    private func reportAndClearOnSuccess(_ cid: String) {
        NetworkService.shared.request(BoxIMAPI.reportCid(cid: cid)) { (result: Result<EmptyResponse, Error>) in
            if case .success = result {
                PendingPushCidStore.shared.clearPending()
            }
        }
    }
}
