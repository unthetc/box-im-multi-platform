// Core/UI/Component/BoxImNavigationBack.swift

import SwiftUI
import UIKit

/// 由 `GroupSubPageHost` 等外层已提供返回时，子页勿再叠加返回
private struct BoxImSubPageHostBackKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var boxImSubPageHostBack: Bool {
        get { self[BoxImSubPageHostBackKey.self] }
        set { self[BoxImSubPageHostBackKey.self] = newValue }
    }
}

// - UIKit 返回

/// 在 `NavigationStack` 子页安装系统样式的 `leftBarButtonItem`，避免 SwiftUI Toolbar 与 `List` 导航栏错位
struct BoxImNavigationBarSystemBackInstaller: UIViewControllerRepresentable {
    let action: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(action: action)
    }

    func updateUIViewController(_ uiViewController: BackInstallerViewController, context: Context) {
        uiViewController.coordinator = context.coordinator
        uiViewController.scheduleInstall()
    }

    func makeUIViewController(context: Context) -> BackInstallerViewController {
        let controller = BackInstallerViewController()
        controller.coordinator = context.coordinator
        return controller
    }

    final class Coordinator: NSObject {
        var action: () -> Void
        init(action: @escaping () -> Void) { self.action = action }

        @objc func didTap() {
            action()
        }
    }

    final class BackInstallerViewController: UIViewController {
        var coordinator: Coordinator?

        override func viewDidLoad() {
            super.viewDidLoad()
            view.isHidden = true
            view.isUserInteractionEnabled = false
        }

        override func didMove(toParent parent: UIViewController?) {
            super.didMove(toParent: parent)
            scheduleInstall()
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            scheduleInstall()
        }

        func scheduleInstall() {
            DispatchQueue.main.async { [weak self] in
                self?.installSystemStyleBackButton()
            }
        }

        private func installSystemStyleBackButton() {
            guard let coordinator else { return }
            guard let item = resolveNavigationItem() else { return }

            let configuration = UIImage.SymbolConfiguration(
                pointSize: BoxImDimens.NavigationBar.backChevronPointSize,
                weight: .medium
            )
            let image = UIImage(systemName: BoxImIcons.Navigation.back, withConfiguration: configuration)?
                .withRenderingMode(.alwaysTemplate)
            item.leftBarButtonItem = UIBarButtonItem(
                image: image,
                style: .plain,
                target: coordinator,
                action: #selector(Coordinator.didTap)
            )
            item.backBarButtonItem = UIBarButtonItem(title: "", style: .plain, target: nil, action: nil)
        }

        private func resolveNavigationItem() -> UINavigationItem? {
            var current: UIViewController? = parent ?? self
            while let viewController = current {
                if viewController.navigationController != nil {
                    return viewController.navigationItem
                }
                current = viewController.parent
            }
            return nil
        }
    }
}

// - SwiftUI Modifier

struct BoxImNavigationBackModifier: ViewModifier {
    let action: () -> Void

    func body(content: Content) -> some View {
        content
            .navigationBarBackButtonHidden(true)
            .background(BoxImNavigationBarSystemBackInstaller(action: action))
    }
}

struct BoxImDismissBackModifier: ViewModifier {
    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        content.modifier(BoxImNavigationBackModifier(action: { dismiss() }))
    }
}

extension View {
    func boxImNavigationBack(action: @escaping () -> Void) -> some View {
        modifier(BoxImNavigationBackModifier(action: action))
    }

    func boxImDismissBack() -> some View {
        modifier(BoxImDismissBackModifier())
    }

    @ViewBuilder
    func boxImDismissBackUnlessSubPageHost() -> some View {
        modifier(BoxImSubPageHostBackModifier())
    }

    /// 子页 Host：`managesBackInternally == true` 时由子视图自行安装返回
    func boxImSubPageHostChrome(onClose: @escaping () -> Void, managesBackInternally: Bool) -> some View {
        environment(\.boxImSubPageHostBack, true)
            .modifier(
                BoxImSubPageHostChromeModifier(
                    onClose: onClose,
                    managesBackInternally: managesBackInternally
                )
            )
    }
}

private struct BoxImSubPageHostChromeModifier: ViewModifier {
    let onClose: () -> Void
    let managesBackInternally: Bool

    func body(content: Content) -> some View {
        if managesBackInternally {
            content.navigationBarBackButtonHidden(true)
        } else {
            content.modifier(BoxImNavigationBackModifier(action: onClose))
        }
    }
}

private struct BoxImSubPageHostBackModifier: ViewModifier {
    @Environment(\.boxImSubPageHostBack) private var hostProvidesBack

    func body(content: Content) -> some View {
        if hostProvidesBack {
            content
        } else {
            content.modifier(BoxImDismissBackModifier())
        }
    }
}
