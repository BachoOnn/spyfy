//
//  Overlay.swift
//  Spyfy
//
//  Created by BOniani on 21/12/2026.
//

import SwiftUI
import UIKit

/// A window Spyfy draws in. Screens inside it are Spyfy's own and are never tracked.
final class SpyfyWindow: UIWindow {
    /// Where Spyfy takes touches. Everywhere else they go to the app below. `nil` takes them all.
    var touchArea: (() -> CGRect)?

    /// Touching the button must not take the keyboard, or VoiceOver, away from the app.
    override var canBecomeKey: Bool { touchArea == nil }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        if let touchArea, !touchArea().contains(point) { return nil }
        return super.hitTest(point, with: event)
    }
}

/// Puts the floating button above the app and opens the map over everything when it is tapped.
@MainActor
enum Overlay {
    private static var buttonWindow: SpyfyWindow?
    private static var mapWindow: SpyfyWindow?
    /// The app's key window before the map opened. It gets its keyboard focus back on close.
    private static weak var appKeyWindow: UIWindow?
    private static var observer: NSObjectProtocol?

    /// Shows the button now if the app has an active scene, otherwise as soon as one is active.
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
        window.rootViewController = clearHost(MapView(tracker: .shared, onClose: closeMap))
        window.alpha = 0
        appKeyWindow = scene.windows.first { $0.isKeyWindow }
        // Key, so search can bring up the keyboard.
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
        installShake()
    }

    /// Shaking the device opens the map too.
    private static func installShake() {
        _ = ShakeSwizzle.install
    }

    private static func clearHost(_ view: some View) -> UIViewController {
        let host = UIHostingController(rootView: view)
        host.view.backgroundColor = .clear
        return host
    }
}

/// Where the floating button is, in its window's coordinates.
@MainActor
final class ButtonPosition: ObservableObject {
    static let size: CGFloat = 52

    @Published var center: CGPoint
    private weak var window: UIWindow?

    init(window: UIWindow) {
        self.window = window
        let bounds = window.bounds
        center = Self.snapped(CGPoint(x: bounds.maxX, y: bounds.midY + 80), size: CGSize(width: Self.size, height: Self.size),
                              in: bounds, insets: window.safeAreaInsets)
    }

    var frame: CGRect {
        CGRect(x: center.x - Self.size / 2, y: center.y - Self.size / 2, width: Self.size, height: Self.size)
    }

    /// Moves the button to the nearest side after a drag.
    func snap() {
        guard let window else { return }
        center = Self.snapped(center, size: frame.size, in: window.bounds, insets: window.safeAreaInsets)
    }

    /// The center that keeps the button inside the safe area, against the nearest side.
    nonisolated static func snapped(_ center: CGPoint, size: CGSize, in bounds: CGRect, insets: UIEdgeInsets) -> CGPoint {
        let margin: CGFloat = 12
        let left = bounds.minX + insets.left + margin + size.width / 2
        let right = bounds.maxX - insets.right - margin - size.width / 2
        let top = bounds.minY + insets.top + margin + size.height / 2
        let bottom = bounds.maxY - insets.bottom - margin - size.height / 2
        return CGPoint(x: center.x < bounds.midX ? left : right, y: min(max(center.y, top), bottom))
    }
}

/// The small round button that opens the map. Drag it anywhere; it settles on the nearest side.
struct FloatingButton: View {
    @ObservedObject var position: ButtonPosition
    let action: () -> Void

    @State private var dragStart: CGPoint?

    var body: some View {
        Image(systemName: "point.3.connected.trianglepath.dotted")
            .font(.system(size: 20, weight: .semibold))
            .foregroundStyle(Color(hex: 0xB4C3FF))
            .frame(width: ButtonPosition.size, height: ButtonPosition.size)
            .background(Circle().fill(Color(hex: 0x151826)))
            .overlay(Circle().stroke(Color(hex: 0x8FA3FF, opacity: 0.45), lineWidth: 1.5))
            .shadow(color: .black.opacity(0.35), radius: 8, y: 4)
            .contentShape(Circle())
            .onTapGesture(perform: action)
            .gesture(
                DragGesture(minimumDistance: 4, coordinateSpace: .global)
                    .onChanged { drag in
                        let start = dragStart ?? position.center
                        dragStart = start
                        position.center = CGPoint(x: start.x + drag.translation.width, y: start.y + drag.translation.height)
                    }
                    .onEnded { _ in
                        dragStart = nil
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { position.snap() }
                    }
            )
            .position(position.center)
            .accessibilityElement()
            .accessibilityLabel("Open the Spyfy screen map")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { action() }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea()
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}
