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
    /// Screens still in memory after they left, and how many copies of each.
    @Published private(set) var leaks: [String: Int] = [:]
    var onEvent: ((ScreenEvent) -> Void)?
    var logsToConsole = true

    private let leakCheck: LeakCheck
    private var pendingTag: (name: String, date: Date)?
    private weak var mainTabBar: UITabBarController?
    private var lastTab: ObjectIdentifier?
    /// The screen on top, and the outermost container it was shown in.
    private var top: (name: String, controller: Weak, container: ObjectIdentifier)?
    /// The window the app shows its screens in.
    private weak var window: UIWindow?
    private var printedNamingHint = false
    private static var nameKey: UInt8 = 0
    private static var stateKey: UInt8 = 0

    init(leakCheck: LeakCheck? = nil) {
        let leakCheck = leakCheck ?? LeakCheck()
        self.leakCheck = leakCheck
        leakCheck.onChange = { [weak self] in self?.noteLeak(of: $0, isLeaking: $1) }
    }

    func didAppear(_ controller: UIViewController) {
        guard !Self.isSpyfy(controller) else { return }
        let isNew = storedName(of: controller) == nil
        guard let name = name(for: controller) else { return }
        let state = state(of: controller)
        setState(.shown, of: controller)
        // A back swipe or sheet drag that is let go halfway makes UIKit say the screen appeared
        // again, though it never left.
        if state == .shown, graph.current == name { return }

        let bar = controller.tabBarController
        // The app may present its main tab bar after signing in. That is a new start, not a screen
        // that covers the sign in.
        let outer = Self.lineage(of: controller).last ?? controller
        let isInSheet = outer.presentingViewController != nil && !TransitionClassifier.isFullScreen(outer.modalPresentationStyle)
        let hasMainTabBar = mainTabBar.map(LeakCheck.isInUse) ?? false
        let startsTabs = bar != nil && bar !== mainTabBar && !hasMainTabBar && !isInSheet
        if startsTabs {
            mainTabBar = bar
            lastTab = nil
        }
        // Tabs inside a sheet or full screen are not the app's tab bar.
        let tabBar = bar === mainTabBar ? bar : nil

        let below = (controller.parent as? UINavigationController)?.viewControllers.prefix { $0 !== controller } ?? []
        // A sheet opened again while it was still closing doesn't say that it's being presented.
        let isReopened = state == nil && below.isEmpty && bar == nil && outer.presentingViewController != nil
        let presented = startsTabs ? nil : Self.lineage(of: controller).first { $0.isBeingPresented } ?? (isReopened ? outer : nil)
        let tab = (tabBar?.selectedViewController).map { ObjectIdentifier($0) }
        let isInnerTab = bar != nil && tabBar == nil
        let switchedTab = isInnerTab ? isNew : tab != nil && lastTab != nil && tab != lastTab
        if tab != nil { lastTab = tab }

        let isPushed = !below.isEmpty && (isNew || (controller.isMovingToParent && state != .covered))
        // The first screen recorded here is the one that was presented or got its tab selected.
        var arrived = false
        func arrive(_ screen: UIViewController, _ name: String, isPushed: Bool) {
            let context = AppearContext(
                isFirstScreen: events.isEmpty,
                isNew: isNew && !arrived,
                presentationStyle: arrived ? nil : presented?.modalPresentationStyle,
                switchedTab: switchedTab && !arrived,
                isPushed: isPushed
            )
            arrived = true
            // The page below is where the back button goes, even if something else was on screen.
            if isPushed, let stack = screen.parent as? UINavigationController,
               let below = stack.viewControllers.prefix(while: { $0 !== screen }).last.flatMap(storedName) {
                graph.settle(on: below)
            }
            record(name, TransitionClassifier.appearKind(context))
            if let tabBar { noteTab(of: name, in: tabBar) }
            // For a bottom sheet wrapper, watch the screen inside it.
            let content = Self.isHosting(screen) ? nil : Self.wrappedContent(of: screen)
            leakCheck.appeared(content ?? screen, name: name)
        }

        // UIKit says nothing about a page that gets covered before it finishes appearing, for
        // example when an app selects a tab and pushes right away. Without it, the map would
        // show the pushed screen as the first one of the tab.
        if isPushed {
            for page in below where storedName(of: page) == nil || (switchedTab && page === below.last) {
                guard let name = self.name(for: page, isSkipped: true) else { continue }
                arrive(page, name, isPushed: page !== below.first)
                setState(.covered, of: page)
            }
        }
        arrive(controller, name, isPushed: isPushed)
        window = outer.viewIfLoaded?.window
        top = (name, Weak(value: controller), ObjectIdentifier(outer))
    }

    func didDisappear(_ controller: UIViewController) {
        if controller.isBeingDismissed, !Self.isSpyfy(controller) { containerClosed(ObjectIdentifier(controller)) }
        // Only screens seen appearing can leave. Apps that move their root into another
        // container at launch make UIKit send a disappear before the first appear.
        guard !Self.isSpyfy(controller),
              let name = storedName(of: controller)
        else { return }
        let dismissed = Self.lineage(of: controller).contains { $0.isBeingDismissed }
        // After a back swipe that was let go halfway, UIKit keeps saying the screen is moving
        // away. It only left if its stack no longer has it.
        let stack = controller.parent as? UINavigationController
        let popped = controller.isMovingFromParent && stack?.viewControllers.contains(controller) != true
        let kind = TransitionClassifier.disappearKind(isMovingFromParent: popped, isBeingDismissed: dismissed)
        setState(kind == nil ? .covered : nil, of: controller)
        guard let kind else {
            leakCheck.covered(controller)
            return
        }
        if top?.controller.value === controller { top = nil }
        record(name, kind)
        settleOnVisibleScreen()
        leakCheck.left(controller, dismissed: dismissed)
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

    private struct Weak { weak var value: UIViewController? }

    /// A sheet or full screen closed. When the app also empties its navigation stack in the same
    /// step, UIKit never says that the page on top left, so this looks a moment later.
    private func containerClosed(_ container: ObjectIdentifier) {
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated {
                guard let self, let top = self.top, top.container == container, self.graph.current == top.name else { return }
                self.top = nil
                self.record(top.name, .dismiss)
                self.settleOnVisibleScreen()
                if let controller = top.controller.value {
                    self.setState(nil, of: controller)
                    self.leakCheck.left(controller, dismissed: true)
                }
            }
        }
    }

    /// After a screen left, "you are here" is the one the app really shows now.
    private func settleOnVisibleScreen() {
        guard var shown = window?.rootViewController else { return }
        while let next = shown.presentedViewController, !next.isBeingDismissed { shown = next }
        if let name = visibleName(in: shown) { graph.settle(on: name) }
    }

    private func visibleName(in controller: UIViewController) -> String? {
        if let tabs = controller as? UITabBarController { return tabs.selectedViewController.flatMap(visibleName) }
        if let stack = controller as? UINavigationController { return stack.topViewController.flatMap(visibleName) }
        return storedName(of: controller) ?? controller.children.lazy.reversed().compactMap(visibleName).first
    }

    private func noteLeak(of screen: String, isLeaking: Bool) {
        leaks = leakCheck.counts
        guard logsToConsole else { return }
        print(isLeaking
            ? "🕵️ Spyfy  🔴 leak       \(screen) left the screen but is still in memory. Tap it on the map for what to check."
            : "🕵️ Spyfy  🟢 leak over  \(screen) was released or shown again.")
    }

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

    private func storedName(of controller: UIViewController) -> String? {
        objc_getAssociatedObject(controller, &Self.nameKey) as? String
    }

    /// Where a screen is now. `nil` before it first appears and after it leaves.
    private enum State { case shown, covered }

    private func state(of controller: UIViewController) -> State? {
        objc_getAssociatedObject(controller, &Self.stateKey) as? State
    }

    private func setState(_ state: State?, of controller: UIViewController) {
        objc_setAssociatedObject(controller, &Self.stateKey, state, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }

    /// The screen name, stored on the controller so it stays the same when it leaves.
    /// - Parameter isSkipped: The page never appeared, so a waiting tag isn't its own, and it
    ///   has no name yet if nothing else tells.
    private func name(for controller: UIViewController, isSkipped: Bool = false) -> String? {
        if let stored = storedName(of: controller) { return stored }
        guard Self.isScreen(controller) else { return nil }
        let typeName = String(describing: type(of: controller))
        guard !ScreenName.isSystem(typeName) else { return nil }

        let name: String
        if Self.isHosting(controller) {
            let found = (isSkipped ? nil : takeTag()) ?? Self.swiftUIName(of: controller) ?? Self.stackOwnerName(of: controller)
                ?? Self.ownHostName(typeName) ?? Self.appleContent(of: controller).map(Self.plainName)
            if found == nil, isSkipped { return nil }
            name = found ?? ScreenName.unnamed
        } else if let content = Self.wrappedContent(of: controller) {
            name = Self.plainName(of: content)
        } else {
            name = ScreenName.clean(typeName)
        }
        objc_setAssociatedObject(controller, &Self.nameKey, name, .OBJC_ASSOCIATION_COPY_NONATOMIC)
        return name
    }

    /// The app's own SwiftUI view inside a hosting controller. SwiftUI hides sheets and pushed
    /// pages behind `AnyView`, and apps add their own, so this looks inside them too.
    static func swiftUIName(of controller: UIViewController) -> String? {
        let name = ScreenName.appType(inController: String(reflecting: type(of: controller)))
        guard let root = rootView(of: controller) else { return name }
        return contentName(inside: root) ?? name ?? viewName(inside: root) ?? slotName(inside: root)
    }

    /// The view inside an app's own shared container, such as `BottomSheet<FiltersView>`. Named
    /// after the container, every sheet of the app would be the same screen. Follows Swift's
    /// habit of calling that property `content`.
    static func contentName(inside value: Any, depth: Int = 0) -> String? {
        let typeName = String(reflecting: type(of: value))
        let children = Mirror(reflecting: value).children
        if ScreenName.ownType(in: typeName) != nil {
            guard typeName.contains("<"), let content = children.first(where: { $0.label == "content" }) else { return nil }
            return ScreenName.contentType(String(reflecting: type(of: content.value)), in: typeName)
        }
        guard depth < 16, ScreenName.isWrapper(typeName) else { return nil }
        for child in children where child.label != "modifier" {
            if let name = contentName(inside: child.value, depth: depth + 1) { return name }
        }
        return nil
    }

    /// Last resort for shared sheet layouts: a header, then the real content behind `AnyView`.
    /// The app's view in that type-erased slot names the screen. Views with a fixed type, like
    /// the shared header, are layout. Never looks inside the app's own views.
    static func slotName(inside value: Any, inSlot: Bool = false, depth: Int = 0) -> String? {
        let typeName = String(reflecting: type(of: value))
        if let own = ScreenName.ownType(in: typeName) { return inSlot ? own : nil }
        let isAnyView = typeName == "SwiftUI.AnyView"
        guard depth < 40,
              value is any View || typeName.hasPrefix("(") || typeName.hasPrefix("Swift.Optional<")
                || typeName.contains("AnyViewStorage<") || typeName.contains("_ConditionalContent<")
        else { return nil }
        // The outermost AnyView is the one SwiftUI or the app wraps the whole screen in.
        let slot = inSlot || (isAnyView && depth > 0)
        for child in Mirror(reflecting: value).children where child.label != "modifier" {
            if let name = slotName(inside: child.value, inSlot: slot, depth: depth + 1) { return name }
        }
        return nil
    }

    /// SwiftUI's hosting controllers and the app's own subclasses of them.
    static func isHosting(_ controller: UIViewController) -> Bool {
        sequence(first: type(of: controller) as AnyClass, next: { class_getSuperclass($0) })
            .contains { NSStringFromClass($0).contains("HostingController") }
    }

    /// The view a hosting controller shows, whatever its type. Hosting controllers keep it
    /// in their hosting view.
    static func rootView(of controller: UIViewController) -> Any? {
        if let host = controller as? UIHostingController<AnyView> { return host.rootView }
        var mirrors = [Mirror(reflecting: controller)]
        for _ in 0..<8 {
            var next: [Mirror] = []
            for mirror in mirrors {
                for child in mirror.children {
                    if child.label == "rootView" || child.label == "_rootView" { return child.value }
                    if child.label == "host" || child.label == "_host" { next.append(Mirror(reflecting: child.value)) }
                }
                if let parent = mirror.superclassMirror { next.append(parent) }
            }
            mirrors = next
        }
        return nil
    }

    /// An app's own hosting controller that isn't generic, such as `ProfileHost`, is named
    /// after itself. Generic ones, like a bottom sheet wrapper, say nothing about the screen.
    private static func ownHostName(_ typeName: String) -> String? {
        typeName.contains("<") || typeName.contains("HostingController") ? nil : ScreenName.clean(typeName)
    }

    /// Unwraps `AnyView`, modifiers and sheet content until it reaches the app's own view.
    /// It never looks inside stacks, lists or other layout, where it would find a part of the
    /// screen instead of the screen.
    static func viewName(inside value: Any, depth: Int = 0) -> String? {
        let typeName = String(reflecting: type(of: value))
        if let name = ScreenName.appType(in: typeName) { return name }
        guard depth < 16, ScreenName.isWrapper(typeName) else { return nil }
        for child in Mirror(reflecting: value).children where child.label != "modifier" {
            if let name = viewName(inside: child.value, depth: depth + 1) { return name }
        }
        return nil
    }

    /// The first screen of a SwiftUI `NavigationStack` or `NavigationSplitView`. SwiftUI shows
    /// it in a hosting controller that hides the app's view, but the controller holding the
    /// stack still names it.
    static func stackOwnerName(of controller: UIViewController) -> String? {
        guard let stack = controller.parent as? UINavigationController,
              stack.viewControllers.first === controller,
              let owner = lineage(of: stack).dropFirst().first(where: { !($0 is UINavigationController || $0 is UISplitViewController) }),
              isHosting(owner)
        else { return nil }
        return swiftUIName(of: owner)
    }

    /// The controller and the containers it sits in, from the inside out. A screen inside a
    /// navigation stack is presented and dismissed together with the stack around it.
    static func lineage(of controller: UIViewController) -> [UIViewController] {
        Array(sequence(first: controller, next: \.parent))
    }

    /// A presented controller that only wraps one other screen, as bottom sheet libraries do.
    /// The screen inside is the one that matters, so it gives the name.
    static func wrappedContent(of controller: UIViewController) -> UIViewController? {
        guard controller.presentingViewController != nil,
              controller.children.count == 1, let child = controller.children.first, !isContainer(child),
              !(controller is UIPageViewController || child is UIPageViewController)
        else { return nil }
        return child
    }

    /// Apple's own controller shown by a SwiftUI cover, as `.quickLookPreview` shows
    /// `QLPreviewController`. The cover holds no app view to name it, so this one does.
    static func appleContent(of controller: UIViewController) -> UIViewController? {
        guard let content = wrappedContent(of: controller) else { return nil }
        return isFromAppleFramework(type(of: content)) || isUIKitInternal(content) ? content : nil
    }

    /// A name for a controller that isn't tracked itself, such as the content of a wrapper.
    private static func plainName(of controller: UIViewController) -> String {
        let typeName = String(describing: type(of: controller))
        if isHosting(controller) {
            return swiftUIName(of: controller) ?? ownHostName(typeName) ?? ScreenName.unnamed
        }
        return ScreenName.clean(typeName)
    }

    /// Containers, wrappers around containers, alerts, and child controllers embedded inside
    /// other screens are not screens.
    static func isScreen(_ controller: UIViewController) -> Bool {
        if isContainer(controller) || controller is UIAlertController || isUIKitInternal(controller) { return false }
        // SwiftUI wraps its TabView and NavigationStack in hosting controllers of its own
        // (the app's root, `TabHostingController`). They hold a container, not a screen. A
        // page of a navigation stack is still a screen when it has tabs or pages inside it, and
        // so is an Apple screen with its own stack inside, such as `QLPreviewController`.
        if controller.children.contains(where: isContainer), !(controller.parent is UINavigationController),
           !isFromAppleFramework(type(of: controller)) {
            return false
        }
        // Tabs or pages inside a screen are parts of that screen, and so is everything Apple's
        // own screens build inside them, such as the views of a QuickLook preview.
        if lineage(of: controller).dropFirst().contains(where: {
            (!isContainer($0) && $0.parent is UINavigationController) || isFromAppleFramework(type(of: $0))
        }) {
            return false
        }
        if let window = controller.viewIfLoaded?.window, isSystemWindow(type(of: window)) { return false }
        let parent = controller.parent
        if parent == nil {
            // A controller whose view was added to the window by hand, such as a floating debug
            // button, is not a screen. Screens are a window's root or presented.
            guard let window = controller.viewIfLoaded?.window else { return true }
            return window.rootViewController === controller || controller.presentingViewController != nil
        }
        return parent is UINavigationController || parent is UITabBarController
    }

    /// UIKit's own controllers, such as the ones it shows with the keyboard. App screens are
    /// never built into UIKit. A plain `UIViewController` still counts, apps use it as a screen.
    static func isUIKitInternal(_ controller: UIViewController) -> Bool {
        let type = type(of: controller)
        return type != UIViewController.self && Bundle(for: type) == Bundle(for: UIViewController.self)
    }

    /// Controllers from Apple's frameworks other than UIKit and SwiftUI, such as
    /// `QLPreviewController`. UIKit and SwiftUI controllers hold the app's own screens.
    static func isFromAppleFramework(_ type: AnyClass) -> Bool {
        let bundle = Bundle(for: type)
        return bundle != Bundle(for: UIViewController.self)
            && bundle != Bundle(for: UIHostingController<EmptyView>.self)
            && bundle.bundlePath.contains("/System/Library/")
    }

    /// UIKit's own windows, such as the one it puts up while the keyboard animates. Apps use
    /// `UIWindow` or their own subclasses of it.
    static func isSystemWindow(_ type: UIWindow.Type) -> Bool {
        type != UIWindow.self && Bundle(for: type) == Bundle(for: UIWindow.self)
    }

    private static func isContainer(_ controller: UIViewController) -> Bool {
        controller is UINavigationController || controller is UITabBarController
            || controller is UISplitViewController
    }

    private func takeTag() -> String? {
        defer { pendingTag = nil }
        guard let tag = pendingTag, Date().timeIntervalSince(tag.date) < 1 else { return nil }
        return tag.name
    }
}
