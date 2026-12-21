//
//  ScreenTracker.swift
//  Spyfy
//
//  Created by BOniani on 24/11/2026.
//

import UIKit

/// Receives appear and disappear calls from every view controller and records screen events.
@MainActor
final class ScreenTracker {
    static let shared = ScreenTracker()

    private(set) var events: [ScreenEvent] = []
    /// The map built from `events`.
    private(set) var graph = ScreenGraph()
    var onEvent: ((ScreenEvent) -> Void)?
    var logsToConsole = true

    private var pendingTag: (name: String, date: Date)?
    private var lastTab: ObjectIdentifier?
    private var printedNamingHint = false
    private static var nameKey: UInt8 = 0

    func didAppear(_ controller: UIViewController) {
        guard let name = name(for: controller) else { return }

        let presented = [controller, controller.parent].compactMap { $0 }.first { $0.isBeingPresented }
        let tab = (controller.tabBarController?.selectedViewController).map { ObjectIdentifier($0) }
        let switchedTab = tab != nil && lastTab != nil && tab != lastTab
        if tab != nil { lastTab = tab }
        let stackCount = (controller.parent as? UINavigationController)?.viewControllers.count ?? 0

        let context = AppearContext(
            isFirstScreen: events.isEmpty,
            presentationStyle: presented?.modalPresentationStyle,
            switchedTab: switchedTab,
            isPushed: controller.isMovingToParent && stackCount > 1
        )
        record(name, TransitionClassifier.appearKind(context))
    }

    func didDisappear(_ controller: UIViewController) {
        guard let name = name(for: controller) else { return }
        let dismissed = controller.isBeingDismissed || controller.parent?.isBeingDismissed == true
        guard let kind = TransitionClassifier.disappearKind(
            isMovingFromParent: controller.isMovingFromParent,
            isBeingDismissed: dismissed
        ) else { return }
        record(name, kind)
    }

    /// Called by `.spyfy(_:)`. The next SwiftUI screen to appear takes this name.
    func tag(_ name: String) {
        pendingTag = (name, Date())
    }

    // MARK: - Private

    private func record(_ screen: String, _ kind: ScreenEvent.Kind) {
        let event = ScreenEvent(screen: screen, kind: kind)
        events.append(event)
        graph.add(event)
        onEvent?(event)
        guard logsToConsole else { return }
        print("🕵️ Spyfy  \(kind.symbol) \(kind.rawValue.padding(toLength: 10, withPad: " ", startingAt: 0)) \(screen)")
        if screen == ScreenName.unnamed, !printedNamingHint {
            printedNamingHint = true
            print("🕵️ Spyfy  💡 Add .spyfy(\"Name\") to the root view of a SwiftUI screen to name it.")
        }
    }

    /// The screen name, stored on the controller so it stays the same when it leaves.
    private func name(for controller: UIViewController) -> String? {
        if let stored = objc_getAssociatedObject(controller, &Self.nameKey) as? String {
            return stored
        }
        guard Self.isScreen(controller) else { return nil }
        let typeName = String(describing: type(of: controller))
        guard !ScreenName.isSystem(typeName) else { return nil }

        let tagged = typeName.contains("HostingController") ? takeTag() : nil
        let name = tagged ?? ScreenName.clean(typeName)
        objc_setAssociatedObject(controller, &Self.nameKey, name, .OBJC_ASSOCIATION_COPY_NONATOMIC)
        return name
    }

    /// Containers, wrappers around containers, alerts, and child controllers embedded inside
    /// other screens are not screens.
    static func isScreen(_ controller: UIViewController) -> Bool {
        if isContainer(controller) || controller is UIAlertController { return false }
        // SwiftUI wraps its TabView and NavigationStack in hosting controllers of its own
        // (the app's root, `TabHostingController`). They hold a container, not a screen.
        if controller.children.contains(where: isContainer) { return false }
        let parent = controller.parent
        return parent == nil || parent is UINavigationController || parent is UITabBarController
    }

    private static func isContainer(_ controller: UIViewController) -> Bool {
        controller is UINavigationController || controller is UITabBarController
            || controller is UISplitViewController || controller is UIPageViewController
    }

    private func takeTag() -> String? {
        defer { pendingTag = nil }
        guard let tag = pendingTag, Date().timeIntervalSince(tag.date) < 1 else { return nil }
        return tag.name
    }
}
