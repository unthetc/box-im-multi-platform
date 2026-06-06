
import Foundation

final class PendingPushCidStore {
    static let shared = PendingPushCidStore()

    private let defaults = UserDefaults.standard
    private let key = "boxim_pending_getui_cid"

    private init() {}

    func savePending(_ cid: String) {
        defaults.set(cid, forKey: key)
    }

    func peekPending() -> String? {
        defaults.string(forKey: key)
    }

    func clearPending() {
        defaults.removeObject(forKey: key)
    }
}
