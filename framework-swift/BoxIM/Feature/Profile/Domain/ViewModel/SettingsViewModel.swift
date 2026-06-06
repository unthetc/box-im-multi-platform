// Feature/Profile/Domain/ViewModel/SettingsViewModel.swift

import Foundation
import Combine
import UserNotifications

/// 定时清理选项
enum SelfDestructTimerOption: Int, CaseIterable, Equatable {
    case close = 0
    case day = 1
    case week = 2
    case month = 3
    case custom = 4

    var fixedDays: Int? {
        switch self {
        case .day: return 1
        case .week: return 7
        case .month: return 30 // 1月按固定 30 天实现


        default: return nil
        }
    }
}

@MainActor
final class SettingsViewModel: ObservableObject {
    @Published var isTeenagerModeEnabled: Bool = false
    @Published var isManualApprove: Bool = false {
        didSet {
            if oldValue != isManualApprove {
                syncManualApprove()
            }
        }
    }
    @Published var isAudioTip: Bool = true {
        didSet {
            if oldValue != isAudioTip {
                syncAudioTip()
            }
        }
    }

    // - SelfDestruct Timer 

    @Published var selfDestructOption: SelfDestructTimerOption = .close
    @Published var selfDestructCustomDays: Int = 7

    /// 通用设置页显示用
    var selfDestructDisplayText: String {
        switch selfDestructOption {
        case .close:
            return L("self_destruct_timer_off_display")
        case .day:
            return L("self_destruct_timer_1day_display")
        case .week:
            return L("self_destruct_timer_1week_display")
        case .month:
            return L("self_destruct_timer_1month_display")
        case .custom:
            return L("self_destruct_timer_custom_display", selfDestructCustomDays)
        }
    }

    private let networkService = NetworkService.shared
    private var cancellables = Set<AnyCancellable>()
    private var isLoading = false

    func loadSettings() {
        isLoading = true

        networkService.requestPublisher(BoxIMAPI.getUserInfo)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure = completion {
                        self?.loadFromLocal()
                    }
                },
                receiveValue: { [weak self] (user: UserInfo) in
                    self?.isLoading = false
                    self?.isManualApprove = user.manualApprove ?? false
                    self?.isAudioTip = user.audioTip ?? true
                    UserDefaults.standard.set(user.manualApprove ?? false, forKey: "isManualApprove")
                    UserDefaults.standard.set(user.audioTip ?? true, forKey: "isAudioTip")
                }
            )
            .store(in: &cancellables)

        isTeenagerModeEnabled = UserDefaults.standard.bool(forKey: "isTeenagerModeEnabled")

        loadSelfDestructFromLocal()
    }

    private func loadFromLocal() {
        isManualApprove = UserDefaults.standard.bool(forKey: "isManualApprove")
        isAudioTip = UserDefaults.standard.bool(forKey: "isAudioTip")

        loadSelfDestructFromLocal()
    }

    private func loadSelfDestructFromLocal() {
        let optionRaw = UserDefaults.standard.integer(forKey: "self_destruct_timer_option")
        selfDestructOption = SelfDestructTimerOption(rawValue: optionRaw) ?? .close

        let days = UserDefaults.standard.integer(forKey: "self_destruct_timer_custom_days")
        selfDestructCustomDays = min(max(days, 1), 365)
        if selfDestructOption != .custom && selfDestructCustomDays == 0 {
            selfDestructCustomDays = 7
        }
    }

    func applySelfDestructOption(option: SelfDestructTimerOption, customDays: Int) {
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        let notificationId = "self_destruct_timer_notification"

        // 防止切换周期后旧通知继续触发“误提醒”
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [notificationId])

        switch option {
        case .close:
            UserDefaults.standard.set(option.rawValue, forKey: "self_destruct_timer_option")
            UserDefaults.standard.set(0, forKey: "self_destruct_timer_custom_days")
            UserDefaults.standard.set(Int64(0), forKey: "self_destruct_timer_expiry_timestamp_ms")
        case .day, .week, .month:
            let days = option.fixedDays ?? 1
            let expiryMs = nowMs + Int64(days) * 24 * 60 * 60 * 1000
            UserDefaults.standard.set(option.rawValue, forKey: "self_destruct_timer_option")
            UserDefaults.standard.set(days, forKey: "self_destruct_timer_custom_days")
            UserDefaults.standard.set(expiryMs, forKey: "self_destruct_timer_expiry_timestamp_ms")

            scheduleLocalNotificationIfPossible(expiryMs: expiryMs, notificationId: notificationId)
        case .custom:
            let normalizedDays = min(max(customDays, 1), 365)
            let expiryMs = nowMs + Int64(normalizedDays) * 24 * 60 * 60 * 1000
            UserDefaults.standard.set(option.rawValue, forKey: "self_destruct_timer_option")
            UserDefaults.standard.set(normalizedDays, forKey: "self_destruct_timer_custom_days")
            UserDefaults.standard.set(expiryMs, forKey: "self_destruct_timer_expiry_timestamp_ms")

            scheduleLocalNotificationIfPossible(expiryMs: expiryMs, notificationId: notificationId)
        }

        // 立即更新本地展示状态；清空与通知调度由 SelfDestructTimerManager 统一处理
        selfDestructOption = option
        selfDestructCustomDays = min(max(customDays, 1), 365)
    }

    private func scheduleLocalNotificationIfPossible(expiryMs: Int64, notificationId: String) {
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        let remainMs = expiryMs - nowMs
        guard remainMs > 0 else { return }

        let remainSeconds = max(1, remainMs / 1000)
        let content = UNMutableNotificationContent()
        content.title = L("self_destruct_timer_notification_title")
        content.body = L("self_destruct_timer_notification_body")
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(remainSeconds), repeats: false)
        let request = UNNotificationRequest(identifier: notificationId, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    private func syncManualApprove() {
        guard !isLoading else { return }

        networkService.requestPublisher(BoxIMAPI.setManualApprove(enabled: isManualApprove))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { _ in
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    guard let self = self else { return }
                    UserDefaults.standard.set(self.isManualApprove, forKey: "isManualApprove")
                }
            )
            .store(in: &cancellables)
    }

    private func syncAudioTip() {
        guard !isLoading else { return }

        networkService.requestPublisher(BoxIMAPI.setAudioTip(enabled: isAudioTip))
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { _ in
                },
                receiveValue: { [weak self] (_: EmptyResponse) in
                    guard let self = self else { return }
                    UserDefaults.standard.set(self.isAudioTip, forKey: "isAudioTip")
                }
            )
            .store(in: &cancellables)
    }
}
