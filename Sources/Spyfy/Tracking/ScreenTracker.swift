//
//  ScreenTracker.swift
//  Spyfy
//
//  Created by BOniani on 24/11/2026.
//

import SwiftUI
import UIKit

/// Receives appear and disappear calls from every view controller and records screen events.
@MainActor
final class ScreenTracker: ObservableObject {
    /// One button of the app's tab bar.
    struct TabItem: Equatable {
        let title: String
        let image: UIImage?
    }

    static let shared = ScreenTracker()

    private(set) var events: [ScreenEvent] = []
    /// The map built from `events`.
    @Published private(set) var graph = ScreenGraph()
    /// The buttons of the app's tab bar, empty if it has none.
    @Published private(set) var tabs: [TabItem] = []
    /// For the first screen of each tab, the index of its tab bar button.
    @Published private(set) var tabIndex: [String: Int] = [:]
    var onEvent: ((ScreenEvent) -> Void)?
    var logsToConsole = true

    private var pendingTag: (name: String, date: Date)?
    private var lastTab: ObjectIdentifier?
    private var printedNamingHint = false
    private static var nameKey: UInt8 = 0

    func didAppear(_ controller: UIViewController) {
        guard !Self.isSpyfy(controller), let name = name(for: controller) else { return }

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
        if let tabBar = controller.tabBarController { noteTab(of: name, in: tabBar) }
    }

    func didDisappear(_ controller: UIViewController) {
        guard !Self.isSpyfy(controller), let name = name(for: controller) else { return }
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

    /// Spyfy's own screens: anything shown in a Spyfy window.
    static func isSpyfy(_ controller: UIViewController) -> Bool {
        controller.viewIfLoaded?.window is SpyfyWindow
            || controller.presentingViewController?.viewIfLoaded?.window is SpyfyWindow
    }

    // MARK: - Private

    private func noteTab(of screen: String, in tabBar: UITabBarController) {
        // Read the bar's own buttons: SwiftUI's TabView doesn't list its tabs in `viewControllers`.
        let buttons = tabBar.tabBar.items ?? []
        let items = buttons.map { TabItem(title: $0.title ?? "", image: $0.image) }
        if items != tabs { tabs = items }
        let selected = buttons.firstIndex { $0 === tabBar.tabBar.selectedItem } ?? tabBar.selectedIndex
        if graph.sections.contains(screen), tabIndex[screen] == nil, selected < items.count {
            tabIndex[screen] = selected
        }
    }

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

        let name: String
        if let content = Self.wrappedContent(of: controller) {
            name = Self.plainName(of: content)
        } else if typeName.contains("HostingController") {
            name = takeTag() ?? Self.swiftUIName(of: controller) ?? ScreenName.unnamed
        } else {
            name = ScreenName.clean(typeName)
        }
        objc_setAssociatedObject(controller, &Self.nameKey, name, .OBJC_ASSOCIATION_COPY_NONATOMIC)
        return name
    }

    /// The app's own SwiftUI view inside a hosting controller. SwiftUI hides sheets and pushed
    /// pages behind `AnyView`, so this looks inside it too.
    static func swiftUIName(of controller: UIViewController) -> String? {
        if let name = ScreenName.appType(in: String(reflecting: type(of: controller))) { return name }
        guard let host = controller as? UIHostingController<AnyView>,
              let storage = Mirror(reflecting: host.rootView).descendant("storage")
        else { return nil }
        return ScreenName.appType(in: String(reflecting: type(of: storage)))
    }

    /// A presented controller that only wraps one other screen, as bottom sheet libraries do.
    /// The screen inside is the one that matters, so it gives the name.
    static func wrappedContent(of controller: UIViewController) -> UIViewController? {
        guard controller.presentingViewController != nil,
              !String(describing: type(of: controller)).contains("HostingController"),
              controller.children.count == 1, let child = controller.children.first, !isContainer(child)
        else { return nil }
        return child
    }

    /// A name for a controller that isn't tracked itself, such as the content of a wrapper.
    private static func plainName(of controller: UIViewController) -> String {
        let typeName = String(describing: type(of: controller))
        if typeName.contains("HostingController") {
            return swiftUIName(of: controller) ?? ScreenName.unnamed
        }
        return ScreenName.clean(typeName)
    }

    /// Containers, wrappers around containers, alerts, and child controllers embedded inside
    /// other screens are not screens.
    static func isScreen(_ controller: UIViewController) -> Bool {
        if isContainer(controller) || controller is UIAlertController || isUIKitInternal(controller) { return false }
        // SwiftUI wraps its TabView and NavigationStack in hosting controllers of its own
        // (the app's root, `TabHostingController`). They hold a container, not a screen.
        if controller.children.contains(where: isContainer) { return false }
        let parent = controller.parent
        return parent == nil || parent is UINavigationController || parent is UITabBarController
    }

    /// UIKit's own controllers, such as the ones it shows with the keyboard. App screens are
    /// never built into UIKit. A plain `UIViewController` still counts, apps use it as a screen.
    static func isUIKitInternal(_ controller: UIViewController) -> Bool {
        let type = type(of: controller)
        return type != UIViewController.self && Bundle(for: type) == Bundle(for: UIViewController.self)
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
