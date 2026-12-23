//
//  UIKitScreens.swift
//  SpyfyDemo
//
//  Created by BOniani on 21/12/2026.
//

import SwiftUI
import UIKit

/// Puts a plain UIKit navigation stack inside the second tab.
struct UIKitTab: UIViewControllerRepresentable {
    @EnvironmentObject private var demo: Demo

    func makeUIViewController(context: Context) -> UINavigationController {
        let navigation = UINavigationController(rootViewController: InboxViewController())
        demo.uiKitNavigation = navigation
        return navigation
    }

    func updateUIViewController(_ controller: UINavigationController, context: Context) {}
}

final class InboxViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Inbox"
        view.backgroundColor = .systemBackground
        let stack = UIStackView(arrangedSubviews: [
            button("Push a message") { [weak self] in self?.navigationController?.pushViewController(MessageViewController(), animated: true) },
            button("Open a sheet") { [weak self] in self?.present(UINavigationController(rootViewController: FiltersViewController()), animated: true) },
            button("Open full screen") { [weak self] in
                let camera = CameraViewController()
                camera.modalPresentationStyle = .fullScreen
                self?.present(camera, animated: true)
            },
            button("Open a bottom sheet") { [weak self] in
                self?.present(BottomSheetContainer(content: AmountViewController()), animated: true)
            },
            button("Preview a receipt") { [weak self] in self?.present(Receipt.previewController(), animated: true) },
            button("Open a leaking screen") { [weak self] in self?.navigationController?.pushViewController(LeakingViewController(), animated: true) },
            button("Sign out") { [weak self] in Session.signOut(from: self?.view) },
        ])
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
    }
}

final class MessageViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Message"
        view.backgroundColor = .systemBackground
    }
}

/// Leaks on purpose: it stores a closure that holds the screen itself. Go back and Spyfy marks
/// it red after 2 seconds. Writing `[weak self]` in the closure fixes it.
final class LeakingViewController: UIViewController {
    private var onRefresh: (() -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Leaking"
        view.backgroundColor = .systemBackground
        onRefresh = { self.title = "Refreshed" }
    }
}

final class FiltersViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Filters"
        view.backgroundColor = .systemBackground
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })
    }
}

final class CameraViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        let close = button("Close") { [weak self] in self?.dismiss(animated: true) }
        close.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(close)
        NSLayoutConstraint.activate([
            close.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            close.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
    }
}

private func button(_ title: String, action: @escaping () -> Void) -> UIButton {
    UIButton(configuration: .filled(), primaryAction: UIAction(title: title) { _ in action() })
}
