//
//  BottomSheet.swift
//  SpyfyDemo
//
//  Created by BOniani on 21/12/2026.
//

import UIKit

/// A small bottom sheet built the way sheet libraries often do it: a wrapper controller,
/// presented with a custom presentation, that holds the real screen as its only child.
final class BottomSheetContainer: UIViewController, UIViewControllerTransitioningDelegate {
    init(content: UIViewController) {
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .custom
        transitioningDelegate = self
        addChild(content)
        view.addSubview(content.view)
        content.view.frame = view.bounds
        content.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        content.didMove(toParent: self)
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.layer.cornerRadius = 24
        view.clipsToBounds = true
    }

    func presentationController(
        forPresented presented: UIViewController, presenting: UIViewController?, source: UIViewController
    ) -> UIPresentationController? {
        LowerHalfPresentation(presentedViewController: presented, presenting: presenting)
    }
}

/// Puts the presented screen on the lower part of the screen over a dimmed background.
final class LowerHalfPresentation: UIPresentationController {
    private let dimming = UIView()

    override var frameOfPresentedViewInContainerView: CGRect {
        guard let bounds = containerView?.bounds else { return .zero }
        return CGRect(x: 0, y: bounds.height * 0.55, width: bounds.width, height: bounds.height * 0.45)
    }

    override func presentationTransitionWillBegin() {
        guard let containerView else { return }
        dimming.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        dimming.frame = containerView.bounds
        dimming.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(close)))
        containerView.insertSubview(dimming, at: 0)
    }

    override func dismissalTransitionDidEnd(_ completed: Bool) {
        if completed { dimming.removeFromSuperview() }
    }

    @objc private func close() {
        presentedViewController.dismiss(animated: true)
    }
}

final class AmountViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .secondarySystemBackground
        let label = UILabel()
        label.text = "Pick an amount. Tap outside to close."
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
    }
}

/// Signing out swaps the window's root for a sign-in screen; signing in puts the app back.
@MainActor
enum Session {
    private static var appRoot: UIViewController?

    static func signOut(from view: UIView?) {
        guard let window = view?.window, appRoot == nil else { return }
        appRoot = window.rootViewController
        window.rootViewController = UINavigationController(rootViewController: SignInViewController())
    }

    static func signIn(from view: UIView?) {
        guard let window = view?.window, let appRoot else { return }
        window.rootViewController = appRoot
        self.appRoot = nil
    }
}

final class SignInViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Sign in"
        view.backgroundColor = .systemBackground
        let signIn = UIButton(configuration: .filled(), primaryAction: UIAction(title: "Sign in") { [weak self] _ in
            Session.signIn(from: self?.view)
        })
        signIn.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(signIn)
        NSLayoutConstraint.activate([
            signIn.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            signIn.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
    }
}
