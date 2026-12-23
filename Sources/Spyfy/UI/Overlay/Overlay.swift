//
//  Overlay.swift
//  Spyfy
//
//  Created by BOniani on 21/12/2026.
//

import SwiftUI
import UIKit

@MainActor
enum Overlay {
    private static var buttonWindow: SpyfyWindow?
    private static var mapWindow: SpyfyWindow?
    /// Gets its keyboard focus back when the map closes.
    private static weak var appKeyWindow: UIWindow?
    private static var observer: NSObjectProtocol?

    static func install() {
        guard observer == nil else { return }
        observer = NotificationCenter.default.addObserver(
            forName: UIScene.didActivateNotification, object: nil, queue: .main
        ) { _ in
            MainActor.assumeIsolated { showButton() }
        }
        showButton()
    }

    static func openMap() {
        guard mapWindow == nil, let scene = activeScene else { return }
        let window = SpyfyWindow(windowScene: scene)
        window.windowLevel = .alert + 2
        window.overrideUserInterfaceStyle = .dark
        window.rootViewController = clearHost(MapView(tracker: .shared, onClose: closeMap))
        window.alpha = 0
        appKeyWindow = scene.windows.first { $0.isKeyWindow }
        window.makeKeyAndVisible()
        mapWindow = window
        buttonWindow?.isHidden = true
        UIView.animate(withDuration: 0.25) { window.alpha = 1 }
    }

    static func closeMap() {
        guard let window = mapWindow else { return }
        UIView.animate(withDuration: 0.2, animations: { window.alpha = 0 }) { _ in
            window.isHidden = true
            mapWindow = nil
            appKeyWindow?.makeKey()
            buttonWindow?.isHidden = false
        }
    }

    // MARK: - Private

    private static var activeScene: UIWindowScene? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
    }

    private static func showButton() {
        guard let scene = activeScene, buttonWindow?.windowScene !== scene else { return }
        let window = SpyfyWindow(windowScene: scene)
        window.windowLevel = .alert + 1
        let button = ButtonPosition(window: window)
        window.touchArea = { [weak button] in button?.frame ?? .zero }
        window.rootViewController = clearHost(FloatingButton(position: button, action: openMap))
        window.isHidden = false
        buttonWindow = window
        _ = ShakeSwizzle.install
    }

    private static func clearHost(_ view: some View) -> UIViewController {
        let host = UIHostingController(rootView: view)
        host.view.backgroundColor = .clear
        return host
    }
}
