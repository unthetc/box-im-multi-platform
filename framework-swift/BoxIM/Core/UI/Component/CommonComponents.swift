// Core/UI/Component/CommonComponents.swift

import SwiftUI

// - Toast 提示框

/// Toast 类型
enum ToastType {
    case success
    case error
    case info
    case warning
    
    var icon: String {
        switch self {
        case .success: return "checkmark.circle.fill"
        case .error: return "xmark.circle.fill"
        case .info: return "info.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .success: return BoxImColors.Status.success
        case .error: return BoxImColors.Status.error
        case .info: return BoxImColors.Primary.main
        case .warning: return BoxImColors.Status.warning
        }
    }
}

/// Toast 显示位置
enum ToastDisplayPosition {
    case top
    case bottom
}

/// Toast 提示框组件
struct ToastView: View {
    let message: String
    let type: ToastType
    var isCompact: Bool = false
    
    var body: some View {
        let spacing: CGFloat = isCompact ? BoxImDimens.Spacing.sm : BoxImDimens.Spacing.md
        let iconSize: CGFloat = isCompact ? 16 : 20
        let fontSize: CGFloat = isCompact ? BoxImDimens.TextSize.sm : BoxImDimens.TextSize.md
        let hPad: CGFloat = isCompact ? BoxImDimens.Spacing.lg : BoxImDimens.Spacing.xl
        let vPad: CGFloat = isCompact ? BoxImDimens.Spacing.sm : BoxImDimens.Spacing.lg
        let radius: CGFloat = isCompact ? BoxImDimens.Radius.md : BoxImDimens.Radius.lg
        return HStack(spacing: spacing) {
            Image(systemName: type.icon)
                .font(.system(size: iconSize))
                .foregroundColor(type.color)
            Text(message)
                .font(.system(size: fontSize))
                .foregroundColor(BoxImColors.Text.primary)
                .lineLimit(2)
        }
        .padding(.horizontal, hPad)
        .padding(.vertical, vPad)
        .background(
            RoundedRectangle(cornerRadius: radius)
                .fill(BoxImColors.Background.white)
                .shadow(color: Color.black.opacity(isCompact ? 0.22 : 0.15), radius: isCompact ? 8 : 10, y: isCompact ? 3 : 4)
        )
    }
}

/// Toast 修饰器
struct ToastModifier: ViewModifier {
    @Binding var isPresented: Bool
    let message: String
    let type: ToastType
    let duration: Double
    
    func body(content: Content) -> some View {
        ZStack {
            content
            
            if isPresented {
                VStack {
                    Spacer()
                    ToastView(message: message, type: type)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .padding(.bottom, 100)
                }
                .animation(.spring(response: 0.3, dampingFraction: 0.8), value: isPresented)
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
                        withAnimation {
                            isPresented = false
                        }
                    }
                }
            }
        }
    }
}

extension View {
    /// 显示 Toast 提示
    /// - isPresented: 是否显示
    /// - message: 提示消息
    /// - type: 提示类型
    /// - duration: 显示时长
    func toast(isPresented: Binding<Bool>, message: String, type: ToastType = .info, duration: Double = 2.0) -> some View {
        self.modifier(ToastModifier(isPresented: isPresented, message: message, type: type, duration: duration))
    }
}

// - 未读消息气泡

/// 未读消息气泡组件
struct UnreadBadge: View {
    let count: Int
    var maxCount: Int = 99
    var size: BadgeSize = .medium
    
    enum BadgeSize {
        case small // 用于列表项


        case medium // 用于 TabBar


        case large // 用于特殊场景


        
        var fontSize: CGFloat {
            switch self {
            case .small: return 10
            case .medium: return 11
            case .large: return 13
            }
        }
        
        var minSize: CGFloat {
            switch self {
            case .small: return 16
            case .medium: return 18
            case .large: return 22
            }
        }
        
        var padding: CGFloat {
            switch self {
            case .small: return 4
            case .medium: return 5
            case .large: return 6
            }
        }
    }
    
    var body: some View {
        if count > 0 {
            Text(displayText)
                .font(.system(size: size.fontSize, weight: .semibold))
                .foregroundColor(BoxImColors.Badge.text)
                .padding(.horizontal, size.padding)
                .frame(minWidth: size.minSize, minHeight: size.minSize)
                .background(
                    Capsule()
                        .fill(BoxImColors.Badge.background)
                )
        }
    }
    
    private var displayText: String {
        if count > maxCount {
            return "\(maxCount)+"
        }
        return "\(count)"
    }
}

/// 红点
struct RedDot: View {
    var size: CGFloat = 8
    
    var body: some View {
        Circle()
            .fill(BoxImColors.Badge.background)
            .frame(width: size, height: size)
    }
}

/// 免打扰标记
struct DndBadge: View {
    var size: CGFloat = 8
    
    var body: some View {
        Circle()
            .fill(BoxImColors.Badge.dnd)
            .frame(width: size, height: size)
    }
}

// - Loading 加载指示器

/// 全屏加载指示器
struct LoadingView: View {
    var message: String? = nil
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.3)
                .ignoresSafeArea()
            
            VStack(spacing: BoxImDimens.Spacing.lg) {
                ProgressView()
                    .scaleEffect(1.5)
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                
                if let message = message {
                    Text(message)
                        .font(.system(size: BoxImDimens.TextSize.md))
                        .foregroundColor(.white)
                }
            }
            .padding(BoxImDimens.Spacing.xxl)
            .background(
                RoundedRectangle(cornerRadius: BoxImDimens.Radius.lg)
                    .fill(Color.black.opacity(0.7))
            )
        }
    }
}

/// Loading 修饰器
struct LoadingModifier: ViewModifier {
    @Binding var isLoading: Bool
    let message: String?
    
    func body(content: Content) -> some View {
        ZStack {
            content
            
            if isLoading {
                LoadingView(message: message)
            }
        }
    }
}

extension View {
    /// 显示全屏加载指示器
    func loading(isLoading: Binding<Bool>, message: String? = nil) -> some View {
        self.modifier(LoadingModifier(isLoading: isLoading, message: message))
    }
}

// - Empty State 空状态

/// 空状态视图
struct EmptyStateView: View {
    let icon: String
    let title: String
    var message: String? = nil
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil
    
    var body: some View {
        VStack(spacing: BoxImDimens.Spacing.lg) {
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundColor(BoxImColors.Text.disabled)
            
            Text(title)
                .font(.system(size: BoxImDimens.TextSize.lg, weight: .medium))
                .foregroundColor(BoxImColors.Text.secondary)
            
            if let message = message {
                Text(message)
                    .font(.system(size: BoxImDimens.TextSize.sm))
                    .foregroundColor(BoxImColors.Text.hint)
                    .multilineTextAlignment(.center)
            }
            
            if let actionTitle = actionTitle, let action = action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(.system(size: BoxImDimens.TextSize.md, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, BoxImDimens.Spacing.xxl)
                        .padding(.vertical, BoxImDimens.Spacing.md)
                        .background(
                            RoundedRectangle(cornerRadius: BoxImDimens.Radius.lg)
                                .fill(BoxImColors.Primary.main)
                        )
                }
                .padding(.top, BoxImDimens.Spacing.md)
            }
        }
        .padding(BoxImDimens.Spacing.xxl)
    }
}

// - Confirm Alert 确认弹窗

/// 确认弹窗管理器
class AlertManager: ObservableObject {
    static let shared = AlertManager()
    
    @Published var isPresented: Bool = false
    @Published var title: String = ""
    @Published var message: String = ""
    @Published var confirmTitle: String = L("common_confirm")
    @Published var cancelTitle: String = L("common_cancel")
    @Published var isDestructive: Bool = false
    
    private var confirmAction: (() -> Void)?
    private var cancelAction: (() -> Void)?
    
    private init() {}
    
    /// 显示确认弹窗
    func showConfirm(
        title: String,
        message: String,
        confirmTitle: String = L("common_confirm"),
        cancelTitle: String = L("common_cancel"),
        isDestructive: Bool = false,
        onConfirm: @escaping () -> Void,
        onCancel: (() -> Void)? = nil
    ) {
        self.title = title
        self.message = message
        self.confirmTitle = confirmTitle
        self.cancelTitle = cancelTitle
        self.isDestructive = isDestructive
        self.confirmAction = onConfirm
        self.cancelAction = onCancel
        self.isPresented = true
    }
    
    func confirm() {
        confirmAction?()
        isPresented = false
    }
    
    func cancel() {
        cancelAction?()
        isPresented = false
    }
}

/// 全局 Alert 修饰器
struct GlobalAlertModifier: ViewModifier {
    @ObservedObject var alertManager = AlertManager.shared
    
    func body(content: Content) -> some View {
        content
            .alert(alertManager.title, isPresented: $alertManager.isPresented) {
                Button(alertManager.cancelTitle, role: .cancel) {
                    alertManager.cancel()
                }
                Button(alertManager.confirmTitle, role: alertManager.isDestructive ? .destructive : nil) {
                    alertManager.confirm()
                }
            } message: {
                Text(alertManager.message)
            }
    }
}

extension View {
    /// 添加全局 Alert 支持
    func globalAlert() -> some View {
        self.modifier(GlobalAlertModifier())
    }
}

// - Toast Manager

class ToastManager: ObservableObject {
    static let shared = ToastManager()
    
    @Published var isPresented: Bool = false
    @Published var message: String = ""
    @Published var type: ToastType = .info
    @Published var position: ToastDisplayPosition = .bottom
    @Published var isCompact: Bool = false
    
    private let defaultDuration: TimeInterval = 2.0
    private var dismissWorkItem: DispatchWorkItem?
    
    private init() {}
    
    /// 显示 Toast
    func show(_ message: String, type: ToastType = .info, position: ToastDisplayPosition = .bottom, isCompact: Bool = false) {
        dismissWorkItem?.cancel()
        self.message = message
        self.type = type
        self.position = position
        self.isCompact = isCompact
        withAnimation { self.isPresented = true }
        let work = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            DispatchQueue.main.async { withAnimation { self.isPresented = false } }
        }
        dismissWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + defaultDuration, execute: work)
    }
    
    /// 画中画开启提示：顶部、醒目
    func showPiPHint() {
        show(L("pip_started_hint"), type: .info, position: .top, isCompact: true)
    }
    
    /// 显示成功提示
    func success(_ message: String) {
        show(message, type: .success)
    }
    
    /// 显示错误提示
    func error(_ message: String) {
        show(message, type: .error)
    }
    
    /// 显示信息提示
    func info(_ message: String) {
        show(message, type: .info)
    }
    
    /// 显示警告提示
    func warning(_ message: String) {
        show(message, type: .warning)
    }
}

/// 全局 Toast 修饰器
struct GlobalToastModifier: ViewModifier {
    @ObservedObject var toastManager = ToastManager.shared
    
    func body(content: Content) -> some View {
        content
            .toast(isPresented: $toastManager.isPresented, message: toastManager.message, type: toastManager.type)
    }
}

/// 最外层 Toast 视图：盖在 fullScreenCover之上，支持顶部/底部
struct TopmostToastLayer: View {
    @ObservedObject private var toastManager = ToastManager.shared
    private let topPadding: CGFloat = 56
    private let bottomPadding: CGFloat = 100
    
    var body: some View {
        Group {
            if toastManager.isPresented {
                VStack {
                    if toastManager.position == .top {
                        ToastView(message: toastManager.message, type: toastManager.type, isCompact: toastManager.isCompact)
                            .transition(.move(edge: .top).combined(with: .opacity))
                            .padding(.top, topPadding)
                            .padding(.horizontal, 20)
                        Spacer()
                    } else {
                        Spacer()
                        ToastView(message: toastManager.message, type: toastManager.type, isCompact: toastManager.isCompact)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                            .padding(.bottom, bottomPadding)
                            .padding(.horizontal, 20)
                    }
                }
                .animation(.spring(response: 0.3, dampingFraction: 0.8), value: toastManager.isPresented)
                .allowsHitTesting(false)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

extension View {
    /// 添加全局 Toast 支持
    func globalToast() -> some View {
        self.modifier(GlobalToastModifier())
    }
}

// - TabBar Visibility Management

/// 自定义 TabBar 可见性状态管理
/// 1. **引用计数**：每层使用 `.hideTabBar` 的页面 appear/disappear 时 ±1
/// 2. **导航栈深度**：与 `NavigationStack` 的 `path.count`，可在子页 `onAppear` 之前就更新 TabBar
final class TabBarState: ObservableObject {
    @Published private var hiddenCounts: [Int: Int] = [:]
    @Published private var navigationStackDepths: [Int: Int] = [:]
    
    func incrementHidden(for tabIndex: Int) {
        var next = hiddenCounts
        next[tabIndex, default: 0] += 1
        hiddenCounts = next
    }
    
    func decrementHidden(for tabIndex: Int) {
        var next = hiddenCounts
        let current = next[tabIndex, default: 0]
        next[tabIndex] = max(current - 1, 0)
        hiddenCounts = next
    }
    
    /// 与程序化导航路径；回根时清零深度并校正引用计数，避免与 pop 动画脱节
    func setNavigationStackDepth(tabIndex: Int, count: Int) {
        var depths = navigationStackDepths
        var counts = hiddenCounts
        if count == 0 {
            depths.removeValue(forKey: tabIndex)
            counts[tabIndex] = 0
        } else {
            depths[tabIndex] = count
        }
        navigationStackDepths = depths
        hiddenCounts = counts
    }
    
    func isVisible(for tabIndex: Int) -> Bool {
        let depth = navigationStackDepths[tabIndex] ?? 0
        if depth > 0 { return false }
        return (hiddenCounts[tabIndex] ?? 0) == 0
    }
}

/// 当前所属 Tab 索引环境键
struct CurrentTabIndexKey: EnvironmentKey {
    static let defaultValue: Int = 0
}

extension EnvironmentValues {
    var currentTabIndex: Int {
        get { self[CurrentTabIndexKey.self] }
        set { self[CurrentTabIndexKey.self] = newValue }
    }
}

/// 隐藏自定义 TabBar
struct TabBarHiddenModifier: ViewModifier {
    @EnvironmentObject var tabBarState: TabBarState
    @Environment(\.currentTabIndex) var currentTabIndex
    
    func body(content: Content) -> some View {
        content
            .onAppear {
                withAnimation(.easeOut(duration: 0.12)) {
                    tabBarState.incrementHidden(for: currentTabIndex)
                }
            }
            .onDisappear {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.88)) {
                    tabBarState.decrementHidden(for: currentTabIndex)
                }
            }
    }
}

/// 根级 Tab 页标记
private struct TabBarRootVisibilityModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
    }
}

extension View {
    /// 隐藏底部 TabBar
    func hideTabBar() -> some View {
        self.modifier(TabBarHiddenModifier())
    }

    /// 根级 Tab 内容标记
    func tabBarAutomaticAtRoot() -> some View {
        modifier(TabBarRootVisibilityModifier())
    }
    
    /// 隐藏返回按钮标题
    func hideBackButtonTitle() -> some View {
        self.modifier(BackButtonTitleHiddenModifier())
    }
}

// - Back Button Title Hidden Modifier

struct BackButtonTitleHiddenModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .onAppear {
                // 隐藏返回按钮标题
                // 使用 UINavigationBarAppearance 设置
                let appearance = UINavigationBarAppearance()
                appearance.configureWithOpaqueBackground()
                
                // 设置返回按钮图标
                let backImage = UIImage(systemName: "chevron.left")?.withRenderingMode(.alwaysTemplate)
                appearance.setBackIndicatorImage(backImage, transitionMaskImage: backImage)
                
                // 隐藏返回按钮标题
                // 方法1：将标题移出可见区域
                appearance.backButtonAppearance.normal.titlePositionAdjustment = UIOffset(horizontal: -1000, vertical: 0)
                
                // 方法2：将标题文字设为透明
                var titleTextAttributes = appearance.backButtonAppearance.normal.titleTextAttributes
                titleTextAttributes[.foregroundColor] = UIColor.clear
                titleTextAttributes[.font] = UIFont.systemFont(ofSize: 0) // 字体大小设为0


                appearance.backButtonAppearance.normal.titleTextAttributes = titleTextAttributes
                
                // 应用到所有导航栏样式
                UINavigationBar.appearance().standardAppearance = appearance
                UINavigationBar.appearance().compactAppearance = appearance
                UINavigationBar.appearance().scrollEdgeAppearance = appearance
                
                // 通过 UIKit 方式设置返回按钮标题为空
                // 这需要在下一个视图出现时设置，使用 DispatchQueue 确保在视图层级更新后执行
                DispatchQueue.main.async {
                    // 遍历所有窗口，找到导航栏并设置返回按钮标题
                    for windowScene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
                        for window in windowScene.windows {
                            // 递归查找导航控制器
                            if let navController = findNavigationController(in: window.rootViewController) {
                                // 设置当前导航项的返回按钮标题为空
                                let backButton = UIBarButtonItem(title: "", style: .plain, target: nil, action: nil)
                                navController.navigationBar.topItem?.backBarButtonItem = backButton
                                
                                if let topViewController = navController.topViewController {
                                    topViewController.navigationItem.backBarButtonItem = backButton
                                }
                            }
                        }
                    }
                }
            }
    }
    
    /// 递归查找导航控制器
    private func findNavigationController(in viewController: UIViewController?) -> UINavigationController? {
        guard let viewController = viewController else { return nil }
        
        if let navController = viewController as? UINavigationController {
            return navController
        }
        
        if let presented = viewController.presentedViewController {
            if let navController = findNavigationController(in: presented) {
                return navController
            }
        }
        
        if let tabController = viewController as? UITabBarController {
            if let selected = tabController.selectedViewController {
                return findNavigationController(in: selected)
            }
        }
        
        for child in viewController.children {
            if let navController = findNavigationController(in: child) {
                return navController
            }
        }
        
        return nil
    }
}


struct CommonComponents_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 30) {
            // Toast
            ToastView(message: "操作成功", type: .success)
            ToastView(message: "操作失败", type: .error)
            ToastView(message: "提示信息", type: .info)
            ToastView(message: "警告信息", type: .warning)
            
            Divider()
            
            // Badge
            HStack(spacing: 20) {
                UnreadBadge(count: 5, size: .small)
                UnreadBadge(count: 99, size: .medium)
                UnreadBadge(count: 100, size: .large)
                RedDot()
                DndBadge()
            }
            
            Divider()
            
            // Empty State
            EmptyStateView(
                icon: "message.fill",
                title: "暂无消息",
                message: "添加好友开始聊天吧",
                actionTitle: "添加好友",
                action: {}
            )
        }
        .padding()
    }
}
