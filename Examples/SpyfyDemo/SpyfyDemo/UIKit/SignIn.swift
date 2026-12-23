//
//  SignIn.swift
//  SpyfyDemo
//
//  Created by BOniani on 21/12/2026.
//

import UIKit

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
